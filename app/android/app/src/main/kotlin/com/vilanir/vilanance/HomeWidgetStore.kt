package com.vilanir.vilanance

import android.content.Context

data class HomeWidgetSummary(
    val month: String,
    val title: String,
    val value: String,
    val percent: Int?,
    val band: String?,
)

class HomeWidgetStore(context: Context) {
    private val preferences = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    fun read(): HomeWidgetSummary? {
        val month = preferences.getString(MONTH, null) ?: return null
        val title = preferences.getString(TITLE, null) ?: return null
        val value = preferences.getString(VALUE, null) ?: return null
        return HomeWidgetSummary(
            month = month,
            title = title,
            value = value,
            percent = if (preferences.contains(PERCENT)) preferences.getInt(PERCENT, 0) else null,
            band = preferences.getString(BAND, null),
        )
    }

    fun write(summary: HomeWidgetSummary) {
        preferences.edit().apply {
            clear()
            putString(MONTH, summary.month)
            putString(TITLE, summary.title)
            putString(VALUE, summary.value)
            summary.percent?.let { putInt(PERCENT, it) }
            summary.band?.let { putString(BAND, it) }
        }.apply()
    }

    fun clear() {
        preferences.edit().clear().apply()
    }

    private companion object {
        const val FILE = "home_widget"
        const val MONTH = "month"
        const val TITLE = "title"
        const val VALUE = "value"
        const val PERCENT = "percent"
        const val BAND = "band"
    }
}
