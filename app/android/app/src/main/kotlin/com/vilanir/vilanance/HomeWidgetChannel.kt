package com.vilanir.vilanance

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class HomeWidgetChannel(
    private val context: Context,
    messenger: BinaryMessenger,
    private val takeLaunch: () -> Boolean,
) {
    private val channel = MethodChannel(messenger, CHANNEL).apply {
        setMethodCallHandler { call, result ->
            when (call.method) {
                "publish" -> publish(call, result)
                "clear" -> {
                    HomeWidget.clear(context)
                    result.success(null)
                }
                "takeLaunch" -> result.success(takeLaunch())
                else -> result.notImplemented()
            }
        }
    }

    fun launch() {
        channel.invokeMethod("launch", null)
    }

    private fun publish(call: MethodCall, result: MethodChannel.Result) {
        val summary = summary(call)
        if (summary == null) {
            result.error("invalid", "Resumo do widget inválido", null)
            return
        }
        HomeWidget.publish(context, summary)
        result.success(null)
    }

    private fun summary(call: MethodCall): HomeWidgetSummary? {
        val month = call.argument<Any>("month") as? String ?: return null
        val title = call.argument<Any>("title") as? String ?: return null
        val value = call.argument<Any>("value") as? String ?: return null
        val percent = call.argument<Any>("percent")
        val band = call.argument<Any>("band")
        if (!MONTH_FORMAT.matches(month) || title.isBlank() || value.isBlank()) return null
        if (percent != null && (percent !is Int || percent !in 0..100)) return null
        if (band != null && band !in HomeWidget.BARS.keys) return null
        return HomeWidgetSummary(month, title, value, percent as Int?, band as String?)
    }

    private companion object {
        const val CHANNEL = "vilanance/home_widget"
        val MONTH_FORMAT = Regex("""\d{4}-(0[1-9]|1[0-2])""")
    }
}
