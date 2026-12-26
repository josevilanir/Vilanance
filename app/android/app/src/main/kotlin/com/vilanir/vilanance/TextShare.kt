package com.vilanir.vilanance

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class TextShare(private val activity: Activity) {
    fun attach(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "share" -> share(call.argument<String>("text"), result)
                else -> result.notImplemented()
            }
        }
    }

    private fun share(text: String?, result: MethodChannel.Result) {
        if (text.isNullOrBlank()) {
            result.error("unavailable", UNAVAILABLE, null)
            return
        }
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, text)
        }
        val chooser = Intent.createChooser(send, null).apply {
            addFlags(Intent.FLAG_ACTIVITY_NO_HISTORY)
            putExtra(Intent.EXTRA_EXCLUDE_COMPONENTS, arrayOf(ComponentName(activity, activity.javaClass)))
        }
        try {
            activity.startActivity(chooser)
            result.success(null)
        } catch (e: ActivityNotFoundException) {
            result.error("unavailable", UNAVAILABLE, null)
        }
    }

    private companion object {
        const val CHANNEL = "vilanance/text_share"
        const val UNAVAILABLE = "Não foi possível abrir o compartilhar"
    }
}
