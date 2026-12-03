package com.example.flutter_application_1

import android.Manifest
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    companion object {
        private const val BUDGET_NOTIFICATION_PERMISSION = 1930
    }

    private var widgetChannel: MethodChannel? = null
    private var notificationChannel: MethodChannel? = null
    private val budgetNotifications by lazy { BudgetNotifications(this) }
    private var permissionRequest: Pair<Long, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val widgets = BudgetWidgets(this)
        widgetChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "finance/budget_widget").apply {
            setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "setOwner" -> {
                            val owner = (call.arguments as? Number)?.toLong()
                            widgets.setOwner(owner)
                            budgetNotifications.setOwner(owner)
                            result.success(null)
                        }
                        "pin" -> {
                            val owner = call.argument<Number>("owner")!!.toLong()
                            val snapshot = JSONObject(call.argument<Map<String, Any>>("snapshot")!!)
                            result.success(widgets.pin(owner, snapshot))
                        }
                        "targets" -> result.success(widgets.targets((call.arguments as Number).toLong()))
                        "update" -> {
                            val owner = call.argument<Number>("owner")!!.toLong()
                            val snapshots = call.argument<List<Map<String, Any>>>("snapshots")!!.map(::JSONObject)
                            widgets.update(owner, snapshots)
                            result.success(null)
                        }
                        "takeOpenedBudget" -> {
                            val id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
                            val target = when (intent.action) {
                                BudgetWidgets.OPEN -> widgets.target(id)
                                BudgetNotifications.OPEN -> budgetNotifications.openTarget(intent)
                                else -> null
                            }
                            if (intent.action == BudgetWidgets.OPEN || intent.action == BudgetNotifications.OPEN) {
                                intent.action = null
                            }
                            result.success(target)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("BUDGET_WIDGET_ERROR", "Impossible de configurer le widget.", null)
                }
            }
        }
        notificationChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, "finance/budget_notifications",
        ).apply {
            setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "enabled" -> result.success(budgetNotifications.enabled((call.arguments as Number).toLong()))
                        "setEnabled" -> {
                            val owner = call.argument<Number>("owner")!!.toLong()
                            val enabled = call.argument<Boolean>("enabled")!!
                            if (permissionRequest != null) {
                                result.error("NOTIFICATION_PERMISSION_PENDING", "Autorisation en cours.", null)
                                return@setMethodCallHandler
                            }
                            val active = budgetNotifications.setEnabled(owner, enabled)
                            if (enabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                                budgetNotifications.needsPermission()
                            ) {
                                permissionRequest = owner to result
                                try {
                                    requestPermissions(
                                        arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                        BUDGET_NOTIFICATION_PERMISSION,
                                    )
                                } catch (error: Exception) {
                                    permissionRequest = null
                                    throw error
                                }
                            } else {
                                result.success(active)
                            }
                        }
                        "openSettings" -> {
                            budgetNotifications.openSettings()
                            result.success(null)
                        }
                        "publish" -> {
                            val owner = call.argument<Number>("owner")!!.toLong()
                            val alerts = call.argument<List<Map<String, Any>>>("alerts")!!
                            result.success(budgetNotifications.publish(owner, alerts))
                        }
                        else -> result.notImplemented()
                    }
                } catch (_: Exception) {
                    result.error("BUDGET_NOTIFICATION_ERROR", "Impossible de gérer les alertes de budget.", null)
                }
            }
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != BUDGET_NOTIFICATION_PERMISSION) return
        val (owner, result) = permissionRequest ?: return
        permissionRequest = null
        result.success(budgetNotifications.enabled(owner))
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        widgetChannel?.setMethodCallHandler(null)
        widgetChannel = null
        notificationChannel?.setMethodCallHandler(null)
        notificationChannel = null
        permissionRequest?.second?.success(false)
        permissionRequest = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == BudgetWidgets.OPEN || intent.action == BudgetNotifications.OPEN) {
            widgetChannel?.invokeMethod("budgetOpened", null)
        }
    }
}
