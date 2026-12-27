package com.vilanir.vilanance

import android.app.Activity
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class BankNotificationChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private val context = activity.applicationContext
    private val component = ComponentName(context, BankNotificationListener::class.java)
    private val channel = MethodChannel(messenger, CHANNEL).apply {
        setMethodCallHandler(::handle)
    }
    private val onArrival: () -> Unit = { channel.invokeMethod("arrived", null) }

    init {
        BankNotificationQueue.addArrivalListener(onArrival)
    }

    fun detach() {
        BankNotificationQueue.removeArrivalListener(onArrival)
        channel.setMethodCallHandler(null)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> status(result)
            "setEnabled" -> setEnabled(call, result)
            "openSettings" -> openSettings(result)
            "openAppInfo" -> open(result, appInfoIntent())
            "peek" -> queued(result, ::peek)
            "ack" -> ack(call, result)
            else -> result.notImplemented()
        }
    }

    private fun status(result: MethodChannel.Result) {
        val manager = context.getSystemService(NotificationManager::class.java)
        result.success(
            mapOf(
                "enabled" to BankNotificationQueue.isEnabled(context),
                "granted" to manager.isNotificationListenerAccessGranted(component),
            ),
        )
    }

    private fun setEnabled(call: MethodCall, result: MethodChannel.Result) {
        val isEnabled = call.argument<Any>("enabled") as? Boolean
        if (isEnabled == null) {
            result.error("invalid", "Opção inválida", null)
            return
        }
        queued(result) {
            BankNotificationQueue.setEnabled(context, isEnabled)
            null
        }
    }

    private fun peek(): List<Map<String, Any>> =
        BankNotificationQueue.peek(context).map {
            mapOf(
                "id" to it.id,
                "key" to it.key,
                "package" to it.packageName,
                "title" to it.title,
                "text" to it.text,
                "postedAt" to it.postedAt,
            )
        }

    private fun ack(call: MethodCall, result: MethodChannel.Result) {
        val ids = call.argument<Any>("ids") as? List<*>
        if (ids == null) {
            result.error("invalid", "Lista de avisos inválida", null)
            return
        }
        queued(result) {
            BankNotificationQueue.ack(context, ids.filterIsInstance<String>().toSet())
            null
        }
    }

    private fun <T> queued(result: MethodChannel.Result, task: () -> T) {
        BankNotificationQueue.submit(task) { outcome ->
            outcome.fold(
                onSuccess = { result.success(it) },
                onFailure = { result.error("storage", "Falha ao acessar a fila de avisos", null) },
            )
        }
    }

    private fun openSettings(result: MethodChannel.Result) {
        val general = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            open(result, general)
            return
        }
        val own = Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS)
            .putExtra(Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME, component.flattenToString())
        open(result, own, general)
    }

    private fun appInfoIntent(): Intent =
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null))

    private fun open(result: MethodChannel.Result, vararg intents: Intent) {
        if (intents.any(::start)) {
            result.success(null)
        } else {
            result.error("unavailable", "Tela do sistema indisponível", null)
        }
    }

    private fun start(intent: Intent): Boolean =
        try {
            activity.startActivity(intent)
            true
        } catch (e: ActivityNotFoundException) {
            false
        } catch (e: SecurityException) {
            false
        }

    private companion object {
        const val CHANNEL = "vilanance/bank_notifications"
    }
}
