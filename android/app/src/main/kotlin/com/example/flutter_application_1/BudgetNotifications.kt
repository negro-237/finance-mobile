package com.example.flutter_application_1

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings

internal class BudgetNotifications(private val context: Context) {
    companion object {
        const val OPEN = "com.example.flutter_application_1.OPEN_BUDGET_NOTIFICATION"
        private const val CHANNEL = "budget_alerts"
        private const val TAG_PREFIX = "finance_budget:"
        private const val PUSH_TAG_PREFIX = "budget-alert-"
        private const val OWNER = "owner"
    }

    private val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    private val prefs = context.getSharedPreferences("finance_budget_notifications", Context.MODE_PRIVATE)
    private val owner: Long?
        get() = prefs.getLong(OWNER, 0L).takeIf { it > 0 }

    fun setOwner(userId: Long?) {
        if (owner != userId) cancelAlerts()
        prefs.edit().putLong(OWNER, userId ?: 0L).apply()
    }

    fun needsPermission(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED

    fun setEnabled(userId: Long, enabled: Boolean): Boolean {
        if (owner != userId) return false
        prefs.edit().putBoolean("enabled_$userId", enabled).apply()
        if (enabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, "Alertes de budget", NotificationManager.IMPORTANCE_DEFAULT),
            )
        } else if (!enabled) {
            cancelAlerts()
        }
        return this.enabled(userId)
    }

    fun enabled(userId: Long): Boolean {
        if (owner != userId || !prefs.getBoolean("enabled_$userId", false) ||
            needsPermission() || !manager.areNotificationsEnabled()
        ) return false
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            manager.getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE
    }

    fun openSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null))
        }
        context.startActivity(intent)
    }

    fun publish(userId: Long, alerts: List<Map<String, Any>>): List<Long> {
        if (!enabled(userId)) return emptyList()
        val published = mutableListOf<Long>()
        for (alert in alerts) {
            val budgetId = (alert["budgetId"] as Number).toLong()
            val month = (alert["month"] as Number).toInt()
            val year = (alert["year"] as Number).toInt()
            val threshold = (alert["threshold"] as Number).toInt()
            if (threshold != 80 && threshold != 100) continue
            val alertId = alert["alertId"] as? String ?: continue

            val open = Intent(context, MainActivity::class.java).apply {
                action = OPEN
                addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                putExtra(OWNER, userId)
                putExtra("budgetId", budgetId)
                putExtra("month", month)
                putExtra("year", year)
            }
            val contentIntent = PendingIntent.getActivity(
                context, budgetId.toInt(), open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            @Suppress("DEPRECATION")
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, CHANNEL)
            } else {
                Notification.Builder(context).setDefaults(Notification.DEFAULT_SOUND)
            }
            val message = alert["message"] as String
            val notification = builder
                .setSmallIcon(R.drawable.ic_budget_alert)
                .setContentTitle(alert["title"] as String)
                .setContentText(message)
                .setStyle(Notification.BigTextStyle().bigText(message))
                .setVisibility(Notification.VISIBILITY_PRIVATE)
                .setAutoCancel(true)
                .setContentIntent(contentIntent)
                .build()

            manager.notify("$PUSH_TAG_PREFIX$alertId", 0, notification)
            published.add(budgetId)
        }
        return published
    }

    fun openTarget(intent: Intent): Map<String, Any>? {
        val userId = intent.getLongExtra(OWNER, 0)
        if (intent.action != OPEN || owner != userId) return null
        val budgetId = intent.getLongExtra("budgetId", 0)
        if (budgetId <= 0) return null
        return mapOf(
            "budgetId" to budgetId,
            "month" to intent.getIntExtra("month", 0),
            "year" to intent.getIntExtra("year", 0),
        )
    }

    private fun cancelAlerts() {
        manager.activeNotifications
            .filter { it.tag?.startsWith(TAG_PREFIX) == true || it.tag?.startsWith(PUSH_TAG_PREFIX) == true }
            .forEach { manager.cancel(it.tag, it.id) }
    }
}
