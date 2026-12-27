package com.vilanir.vilanance

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import java.time.YearMonth

class HomeWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, appWidgetIds: IntArray) {
        manager.updateAppWidget(appWidgetIds, views(context))
    }

    override fun onDisabled(context: Context) {
        HomeWidgetStore(context).clear()
    }

    companion object {
        const val ACTION_NEW_ENTRY = "com.vilanir.vilanance.NEW_ENTRY"

        val BARS = mapOf(
            "within" to R.id.home_widget_bar_within,
            "attention" to R.id.home_widget_bar_attention,
            "exceeded" to R.id.home_widget_bar_exceeded,
        )

        private const val OPEN_APP_REQUEST = 1
        private const val NEW_ENTRY_REQUEST = 2

        fun publish(context: Context, summary: HomeWidgetSummary) {
            val store = HomeWidgetStore(context)
            if (ids(context).isEmpty()) store.clear() else store.write(summary)
            redraw(context)
        }

        fun clear(context: Context) {
            HomeWidgetStore(context).clear()
            redraw(context)
        }

        private fun ids(context: Context): IntArray =
            AppWidgetManager.getInstance(context)
                .getAppWidgetIds(ComponentName(context, HomeWidget::class.java))

        private fun redraw(context: Context) {
            val ids = ids(context)
            if (ids.isEmpty()) return
            AppWidgetManager.getInstance(context).updateAppWidget(ids, views(context))
        }

        private fun views(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.home_widget)
            val summary = HomeWidgetStore(context).read()
                ?.takeIf { it.month == YearMonth.now().toString() }
            show(context, views, summary)
            views.setOnClickPendingIntent(android.R.id.background, openApp(context))
            views.setOnClickPendingIntent(R.id.home_widget_add, newEntry(context))
            return views
        }

        private fun show(context: Context, views: RemoteViews, summary: HomeWidgetSummary?) {
            val summaryVisibility = if (summary == null) View.GONE else View.VISIBLE
            views.setViewVisibility(
                R.id.home_widget_message,
                if (summary == null) View.VISIBLE else View.GONE,
            )
            views.setViewVisibility(R.id.home_widget_title, summaryVisibility)
            views.setViewVisibility(R.id.home_widget_value, summaryVisibility)
            views.setTextViewText(R.id.home_widget_title, summary?.title.orEmpty())
            views.setTextViewText(R.id.home_widget_value, summary?.value.orEmpty())

            val percent = summary?.percent
            val band = summary?.band?.takeIf { percent != null }
            BARS.forEach { (name, id) ->
                views.setViewVisibility(id, if (name == band) View.VISIBLE else View.GONE)
                if (name == band && percent != null) views.setProgressBar(id, 100, percent, false)
            }

            val description = if (summary == null) {
                context.getString(R.string.home_widget_stale)
            } else {
                listOfNotNull(
                    summary.title,
                    summary.value,
                    percent?.let { barDescription(context, it, band) }.takeIf { band != null },
                ).joinToString(", ")
            }
            views.setContentDescription(android.R.id.background, description)
        }

        private fun barDescription(context: Context, percent: Int, band: String?): String =
            when (band) {
                "exceeded" -> context.getString(R.string.home_widget_exceeded)
                "attention" -> context.getString(R.string.home_widget_attention, percent)
                else -> context.getString(R.string.home_widget_within, percent)
            }

        private fun openApp(context: Context): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                action = Intent.ACTION_MAIN
                addCategory(Intent.CATEGORY_LAUNCHER)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED
            }
            return PendingIntent.getActivity(
                context,
                OPEN_APP_REQUEST,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        private fun newEntry(context: Context): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                action = ACTION_NEW_ENTRY
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            return PendingIntent.getActivity(
                context,
                NEW_ENTRY_REQUEST,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
    }
}
