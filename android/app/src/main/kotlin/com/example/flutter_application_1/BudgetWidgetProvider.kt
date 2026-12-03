package com.example.flutter_application_1

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.util.UUID

class BudgetWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, appWidgetIds: IntArray) {
        val widgets = BudgetWidgets(context)
        appWidgetIds.forEach(widgets::render)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        BudgetWidgets(context).remove(appWidgetIds)
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == BudgetWidgets.PINNED) {
            BudgetWidgets(context).onPinned(intent)
        } else {
            super.onReceive(context, intent)
        }
    }
}

internal class BudgetWidgets(private val context: Context) {
    companion object {
        const val OPEN = "com.example.flutter_application_1.OPEN_BUDGET_WIDGET"
        const val PINNED = "com.example.flutter_application_1.BUDGET_WIDGET_PINNED"
        private const val OWNER = "owner"
        private const val SESSION = "session"
        private const val SNAPSHOT = "snapshot"
    }

    private val prefs = context.getSharedPreferences("finance_budget_widget", Context.MODE_PRIVATE)
    private val manager = AppWidgetManager.getInstance(context)
    private val provider = ComponentName(context, BudgetWidgetProvider::class.java)

    private val owner: Long?
        get() = prefs.getLong(OWNER, 0L).takeIf { it > 0 }

    private fun ids() = manager.getAppWidgetIds(provider)
    private fun key(id: Int) = "widget_$id"
    private fun snapshot(id: Int): JSONObject? =
        prefs.getString(key(id), null)?.let(::JSONObject)

    fun setOwner(userId: Long?) {
        if (owner == userId) return
        prefs.edit().clear().apply {
            if (userId != null) {
                putLong(OWNER, userId)
                putString(SESSION, UUID.randomUUID().toString())
            }
        }.apply()
        ids().forEach(::render)
    }

    fun pin(userId: Long, budget: JSONObject): Boolean {
        if (owner != userId) return false
        val unconfigured = ids().firstOrNull { snapshot(it) == null }
        if (unconfigured != null) {
            save(unconfigured, budget)
            return true
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O || !manager.isRequestPinAppWidgetSupported) {
            return false
        }
        val callback = Intent(context, BudgetWidgetProvider::class.java).apply {
            action = PINNED
            data = Uri.parse("finance-budget-widget://pin/${UUID.randomUUID()}")
            putExtra(SESSION, prefs.getString(SESSION, null))
            putExtra(SNAPSHOT, budget.toString())
        }
        // Android fills in the new widget ID when it sends this explicit callback.
        val pending = PendingIntent.getBroadcast(
            context, 0, callback, PendingIntent.FLAG_ONE_SHOT or PendingIntent.FLAG_MUTABLE,
        )
        return manager.requestPinAppWidget(provider, null, pending)
    }

    fun onPinned(intent: Intent) {
        if (owner == null || intent.getStringExtra(SESSION) != prefs.getString(SESSION, null)) return
        val id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        if (id !in ids()) return
        val budget = intent.getStringExtra(SNAPSHOT)?.let(::JSONObject) ?: return
        save(id, budget)
    }

    fun targets(userId: Long): List<Map<String, Any>> =
        if (owner != userId) emptyList()
        else ids().asSequence().mapNotNull(::target).filter { it.containsKey("budgetId") }.distinct().toList()

    fun target(id: Int): Map<String, Any>? {
        if (id !in ids()) return null
        val budget = snapshot(id) ?: return emptyMap()
        return mapOf(
            "budgetId" to budget.getLong("budgetId"),
            "month" to budget.getInt("month"),
            "year" to budget.getInt("year"),
        )
    }

    fun update(userId: Long, snapshots: List<JSONObject>) {
        if (owner != userId) return
        val budgets = snapshots.associateBy { it.getLong("budgetId") }
        ids().forEach { id ->
            val budget = snapshot(id)?.getLong("budgetId")?.let(budgets::get)
            if (budget != null) save(id, budget)
        }
    }

    private fun save(id: Int, budget: JSONObject) {
        prefs.edit().putString(key(id), budget.toString()).apply()
        render(id)
    }

    fun remove(widgetIds: IntArray) {
        val editor = prefs.edit()
        widgetIds.forEach { editor.remove(key(it)) }
        editor.apply()
    }

    fun render(id: Int) {
        val budget = snapshot(id)
        val views = RemoteViews(context.packageName, R.layout.budget_widget)
        val open = Intent(context, MainActivity::class.java).apply {
            action = OPEN
            addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
        }
        views.setOnClickPendingIntent(
            android.R.id.background,
            PendingIntent.getActivity(context, id, open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT),
        )
        val showAmounts = budget?.has("spent") == true
        val amountsVisibility = if (showAmounts) View.VISIBLE else View.GONE
        views.setTextViewText(R.id.budget_title, budget?.optString("title") ?: context.getString(R.string.budget_widget_name))
        views.setTextViewText(R.id.budget_period, budget?.optString("period").orEmpty())
        views.setViewVisibility(R.id.budget_period, if (budget == null) View.GONE else View.VISIBLE)
        views.setTextViewText(R.id.budget_remaining, budget?.optString("remaining").orEmpty())
        views.setTextViewText(R.id.budget_spent, budget?.optString("spent").orEmpty())
        views.setTextViewText(R.id.budget_percentage, budget?.optString("percentage").orEmpty())
        views.setProgressBar(R.id.budget_progress, 100, budget?.optInt("progress") ?: 0, false)
        views.setViewVisibility(R.id.budget_remaining, amountsVisibility)
        views.setViewVisibility(R.id.budget_spent, amountsVisibility)
        views.setViewVisibility(R.id.budget_progress_row, amountsVisibility)
        views.setViewVisibility(R.id.budget_message, if (showAmounts) View.GONE else View.VISIBLE)
        views.setTextViewText(
            R.id.budget_message,
            budget?.optString("message") ?: context.getString(R.string.budget_widget_choose),
        )
        manager.updateAppWidget(id, views)
    }
}
