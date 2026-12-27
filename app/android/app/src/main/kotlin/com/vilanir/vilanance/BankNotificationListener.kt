package com.vilanir.vilanance

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class BankNotificationListener : NotificationListenerService() {
    override fun onListenerConnected() {
        activeNotifications?.forEach(::collect)
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        sbn?.let(::collect)
    }

    private fun collect(sbn: StatusBarNotification) {
        if (sbn.packageName !in PACKAGES) return
        val notification = sbn.notification
        if (notification.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        val extras = notification.extras
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
        val text = (
            extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
                ?: extras.getCharSequence(Notification.EXTRA_TEXT)
            )?.toString().orEmpty()
        if (CURRENCY !in title && CURRENCY !in text) return
        val postedAt = if (notification.`when` != 0L) notification.`when` else sbn.postTime
        BankNotificationQueue.add(
            applicationContext,
            BankNotice(
                key = "${sbn.key}|$postedAt",
                packageName = sbn.packageName,
                title = title,
                text = text,
                postedAt = postedAt,
            ),
        )
    }

    private companion object {
        const val CURRENCY = "R$"
        val PACKAGES = setOf("com.nu.production", "br.com.bb.android")
    }
}
