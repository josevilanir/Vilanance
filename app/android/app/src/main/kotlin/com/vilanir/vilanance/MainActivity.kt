package com.vilanir.vilanance

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.OpenableColumns
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Canal dos arquivos do banco (T05, Etapa 1 e share sheet). Só lê os bytes do
 * `content://` que o usuário escolheu ou compartilhou e entrega ao Dart: nada é
 * gravado em disco e nada sai do aparelho.
 *
 * `FlutterFragmentActivity` porque o `local_auth` (T00, R13.1) exige uma
 * `FragmentActivity` para mostrar o BiometricPrompt.
 */
class MainActivity : FlutterFragmentActivity() {
    private var channel: MethodChannel? = null
    private var pendingPick: MethodChannel.Result? = null
    private var initialShared: Uri? = null
    private var homeWidget: HomeWidgetChannel? = null
    private var pendingLaunch = false
    private var bankNotifications: BankNotificationChannel? = null
    private val io = Executors.newSingleThreadExecutor()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // R13.3: conteúdo oculto em apps recentes e fora de capturas de tela.
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        if (savedInstanceState == null) {
            initialShared = sharedUri(intent)
            pendingLaunch = isNewEntry(intent)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        TextShare(this).attach(flutterEngine.dartExecutor.binaryMessenger)
        homeWidget = HomeWidgetChannel(applicationContext, flutterEngine.dartExecutor.binaryMessenger, ::takeLaunch)
        bankNotifications?.detach()
        bankNotifications = BankNotificationChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "pick" -> pick(result)
                    "takeShared" -> takeShared(result)
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (isNewEntry(intent)) {
            pendingLaunch = true
            homeWidget?.launch()
            return
        }
        val uri = sharedUri(intent) ?: return
        read(
            uri,
            onFile = { file -> channel?.invokeMethod("shared", file) },
            onError = { code, message ->
                channel?.invokeMethod("sharedError", mapOf("code" to code, "message" to message))
            },
        )
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_REQUEST) return
        val result = pendingPick ?: return
        pendingPick = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        read(uri, onFile = result::success, onError = { code, message -> result.error(code, message, null) })
    }

    override fun onDestroy() {
        bankNotifications?.detach()
        io.shutdown()
        super.onDestroy()
    }

    private fun pick(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("busy", "Já há uma escolha de arquivo aberta", null)
            return
        }
        pendingPick = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(Intent.EXTRA_MIME_TYPES, STATEMENT_MIME_TYPES)
        }
        startActivityForResult(intent, PICK_REQUEST)
    }

    private fun takeShared(result: MethodChannel.Result) {
        val uri = initialShared
        initialShared = null
        if (uri == null) {
            result.success(null)
            return
        }
        read(uri, onFile = result::success, onError = { code, message -> result.error(code, message, null) })
    }

    private fun takeLaunch(): Boolean {
        val launch = pendingLaunch
        pendingLaunch = false
        return launch
    }

    private fun isNewEntry(intent: Intent?): Boolean =
        intent?.action == HomeWidget.ACTION_NEW_ENTRY &&
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0

    /** Lê fora da UI thread e responde nela, com limite de tamanho. */
    private fun read(
        uri: Uri,
        onFile: (Map<String, Any>) -> Unit,
        onError: (String, String) -> Unit,
    ) {
        io.execute {
            try {
                val name = displayName(uri)
                val bytes = contentResolver.openInputStream(uri)?.use { input ->
                    val buffer = input.readNBytesCompat(MAX_BYTES + 1)
                    if (buffer.size > MAX_BYTES) null else buffer
                }
                runOnUiThread {
                    if (bytes == null) {
                        onError("too_large", "Arquivo maior que 5 MB")
                    } else {
                        onFile(mapOf("name" to name, "bytes" to bytes))
                    }
                }
            } catch (e: Exception) {
                runOnUiThread { onError("unreadable", e.message ?: e.javaClass.simpleName) }
            }
        }
    }

    private fun displayName(uri: Uri): String =
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { cursor -> if (cursor.moveToFirst()) cursor.getString(0) else null }
            ?: uri.lastPathSegment
            ?: "arquivo"

    private fun sharedUri(intent: Intent?): Uri? = when (intent?.action) {
        Intent.ACTION_VIEW -> intent.data
        Intent.ACTION_SEND ->
            if (Build.VERSION.SDK_INT >= 33) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(Intent.EXTRA_STREAM)
            }
        else -> null
    }

    private companion object {
        const val CHANNEL = "vilanance/statement_files"
        const val PICK_REQUEST = 4207
        const val MAX_BYTES = 5 * 1024 * 1024
        val STATEMENT_MIME_TYPES = arrayOf(
            "text/csv",
            "text/comma-separated-values",
            "text/plain",
            "application/csv",
            "application/x-ofx",
            "application/ofx",
            "application/vnd.intu.qfx",
            "application/octet-stream",
        )
    }
}

/** `InputStream.readNBytes` só existe a partir da API 33. */
private fun java.io.InputStream.readNBytesCompat(limit: Int): ByteArray {
    val out = java.io.ByteArrayOutputStream()
    val chunk = ByteArray(8192)
    while (out.size() < limit) {
        val read = read(chunk, 0, minOf(chunk.size, limit - out.size()))
        if (read < 0) break
        out.write(chunk, 0, read)
    }
    return out.toByteArray()
}
