package com.deepseekmonitor.deepseek_monitor

import android.content.Context
import android.content.SharedPreferences
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.deepseekmonitor/widget"
    private val PREFS_NAME = "widget_data"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "updateWidget") {
                    val balance = call.argument<String>("balance") ?: "--"
                    val monthCost = call.argument<String>("monthCost") ?: "--"
                    val totalTokens = call.argument<String>("totalTokens") ?: "--"

                    val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    prefs.edit()
                        .putString("balance", balance)
                        .putString("monthCost", monthCost)
                        .putString("totalTokens", totalTokens)
                        .apply()

                    val appWidgetManager = AppWidgetManager.getInstance(this)
                    val component = ComponentName(this, DeepSeekWidgetProvider::class.java)
                    val ids = appWidgetManager.getAppWidgetIds(component)
                    if (ids.isNotEmpty()) {
                        for (id in ids) {
                            DeepSeekWidgetProvider.updateAppWidget(
                                this, PREFS_NAME, appWidgetManager, id
                            )
                        }
                    }
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }
}
