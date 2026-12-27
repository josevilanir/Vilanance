package com.vilanir.vilanance

import android.content.Context
import android.content.SharedPreferences
import android.os.Handler
import android.os.Looper
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import java.security.GeneralSecurityException
import java.security.InvalidKeyException
import java.security.KeyStore
import java.security.ProviderException
import java.security.UnrecoverableKeyException
import java.util.UUID
import java.util.concurrent.CopyOnWriteArraySet
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

data class BankNotice(
    val key: String,
    val packageName: String,
    val title: String,
    val text: String,
    val postedAt: Long,
    val id: String = UUID.randomUUID().toString(),
)

private class UnreadableQueueException : Exception()

object BankNotificationQueue {
    private const val PREFERENCES = "bank_notifications"
    private const val ENABLED = "enabled"
    private const val ENABLED_AT = "enabledAt"
    private const val FILE = "bank_notifications.bin"
    private const val KEY_STORE = "AndroidKeyStore"
    private const val KEY_ALIAS = "vilanance.bank_notifications"
    private const val TRANSFORMATION = "AES/GCM/NoPadding"
    private const val KEY_BITS = 256
    private const val IV_BYTES = 12
    private const val TAG_BITS = 128
    private const val MAX_NOTICES = 200
    private val MAX_AGE_MILLIS = TimeUnit.DAYS.toMillis(30)

    private val executor = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val arrivals = CopyOnWriteArraySet<() -> Unit>()

    fun addArrivalListener(listener: () -> Unit) {
        arrivals.add(listener)
    }

    fun removeArrivalListener(listener: () -> Unit) {
        arrivals.remove(listener)
    }

    fun isEnabled(context: Context): Boolean = preferences(context).getBoolean(ENABLED, false)

    fun add(context: Context, notice: BankNotice) {
        if (!accepts(context, notice)) return
        executor.execute {
            val isStored = try {
                store(context, notice)
            } catch (e: Exception) {
                false
            }
            if (isStored) main.post { arrivals.forEach { it() } }
        }
    }

    fun <T> submit(task: () -> T, onDone: (Result<T>) -> Unit) {
        executor.execute {
            val outcome = runCatching(task)
            main.post { onDone(outcome) }
        }
    }

    fun setEnabled(context: Context, isEnabled: Boolean) {
        if (isEnabled) {
            val stored = preferences(context)
            val now = System.currentTimeMillis()
            val since = if (isEnabled(context)) stored.getLong(ENABLED_AT, now) else now
            commit(stored.edit().putBoolean(ENABLED, true).putLong(ENABLED_AT, since))
        } else {
            commit(preferences(context).edit().clear())
            delete(context)
        }
    }

    fun peek(context: Context): List<BankNotice> {
        if (!isEnabled(context)) {
            delete(context)
            return emptyList()
        }
        val stored = load(context)
        val kept = retained(stored)
        if (kept.size != stored.size) save(context, kept)
        return kept
    }

    fun ack(context: Context, ids: Set<String>) {
        val stored = load(context)
        val kept = retained(stored.filterNot { it.id in ids })
        if (kept.size != stored.size) save(context, kept)
    }

    private fun accepts(context: Context, notice: BankNotice): Boolean =
        isEnabled(context) && notice.postedAt > preferences(context).getLong(ENABLED_AT, Long.MAX_VALUE)

    private fun store(context: Context, notice: BankNotice): Boolean {
        if (!accepts(context, notice)) return false
        val stored = load(context)
        if (stored.any { it.key == notice.key }) return false
        val kept = retained(stored + notice)
        save(context, kept)
        return notice in kept
    }

    private fun retained(notices: List<BankNotice>): List<BankNotice> {
        val oldest = System.currentTimeMillis() - MAX_AGE_MILLIS
        return notices.filter { it.postedAt >= oldest }.takeLast(MAX_NOTICES)
    }

    private fun preferences(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)

    private fun commit(editor: SharedPreferences.Editor) {
        if (!editor.commit()) throw IOException()
    }

    private fun file(context: Context) = File(context.noBackupFilesDir, FILE)

    private fun delete(context: Context) {
        val file = file(context)
        AtomicFile(file).delete()
        if (file.exists()) throw IOException()
    }

    private fun load(context: Context): List<BankNotice> =
        try {
            decode(decrypt(AtomicFile(file(context)).readFully()))
        } catch (e: FileNotFoundException) {
            emptyList()
        } catch (e: Exception) {
            if (!isPermanent(e)) throw e
            delete(context)
            deleteKey()
            emptyList()
        }

    private fun isPermanent(error: Exception): Boolean =
        error is UnreadableQueueException ||
            error is AEADBadTagException ||
            error is UnrecoverableKeyException ||
            error is InvalidKeyException ||
            error is JSONException

    private fun save(context: Context, notices: List<BankNotice>) {
        val sealed = try {
            encrypt(encode(notices))
        } catch (e: GeneralSecurityException) {
            deleteKey()
            encrypt(encode(notices))
        } catch (e: ProviderException) {
            deleteKey()
            encrypt(encode(notices))
        }
        val file = AtomicFile(file(context))
        val stream = file.startWrite()
        try {
            stream.write(sealed)
        } catch (e: IOException) {
            file.failWrite(stream)
            throw e
        }
        file.finishWrite(stream)
    }

    private fun encrypt(plain: ByteArray): ByteArray {
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, existingKey() ?: newKey())
        return cipher.iv + cipher.doFinal(plain)
    }

    private fun decrypt(sealed: ByteArray): ByteArray {
        val key = existingKey() ?: throw UnreadableQueueException()
        if (sealed.size <= IV_BYTES) throw UnreadableQueueException()
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(TAG_BITS, sealed, 0, IV_BYTES))
        return cipher.doFinal(sealed, IV_BYTES, sealed.size - IV_BYTES)
    }

    private fun keyStore(): KeyStore = KeyStore.getInstance(KEY_STORE).apply { load(null) }

    private fun existingKey(): SecretKey? = keyStore().getKey(KEY_ALIAS, null) as SecretKey?

    private fun deleteKey() {
        keyStore().deleteEntry(KEY_ALIAS)
    }

    private fun newKey(): SecretKey {
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEY_STORE)
        generator.init(
            KeyGenParameterSpec.Builder(
                KEY_ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(KEY_BITS)
                .build(),
        )
        return generator.generateKey()
    }

    private fun encode(notices: List<BankNotice>): ByteArray {
        val array = JSONArray()
        notices.forEach {
            array.put(
                JSONObject()
                    .put("id", it.id)
                    .put("key", it.key)
                    .put("package", it.packageName)
                    .put("title", it.title)
                    .put("text", it.text)
                    .put("postedAt", it.postedAt),
            )
        }
        return array.toString().toByteArray(Charsets.UTF_8)
    }

    private fun decode(bytes: ByteArray): List<BankNotice> {
        val array = JSONArray(String(bytes, Charsets.UTF_8))
        return List(array.length()) { index ->
            val item = array.getJSONObject(index)
            BankNotice(
                id = item.getString("id"),
                key = item.getString("key"),
                packageName = item.getString("package"),
                title = item.getString("title"),
                text = item.getString("text"),
                postedAt = item.getLong("postedAt"),
            )
        }
    }
}
