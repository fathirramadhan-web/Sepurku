package id.sepurku.sepurku

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "id.sepurku.sepurku/core"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Catatan: Rust core dimuat via Dart FFI (DynamicLibrary.open), bukan
        // System.loadLibrary di sini. Kalau kita load di static init, aplikasi
        // crash saat libsepurku_core.so belum ada di jniLibs.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCacheDir" -> result.success(applicationContext.cacheDir.absolutePath)
                    "getAppVersion" -> result.success("0.1.0")
                    "updateWidget" -> {
                        val widgetId = call.argument<String>("widgetId") ?: "next_departure"
                        val title = call.argument<String>("title") ?: ""
                        val subtitle = call.argument<String>("subtitle") ?: ""
                        updateWidget(widgetId, title, subtitle)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Tulis data widget ke SharedPreferences lalu perbarui tampilan widget. */
    private fun updateWidget(widgetId: String, title: String, subtitle: String) {
        val prefs = getSharedPreferences("tk_widget", Context.MODE_PRIVATE)
        prefs.edit()
            .putString("widget_${widgetId}_title", title)
            .putString("widget_${widgetId}_subtitle", subtitle)
            .apply()
        // Bangun RemoteViews langsung dari data terbaru lalu perbarui tiap instance
        // widget milik provider terkait. notifyAppWidgetViewDataChanged butuh
        // IntArray (bukan ComponentName) dan butuh RemoteViewsService, jadi kita
        // pakai updateAppWidget per id.
        val manager = AppWidgetManager.getInstance(this)
        val cls = when (widgetId) {
            "active_trip" -> ActiveTripWidgetProvider::class.java
            "daily_route" -> DailyRouteWidgetProvider::class.java
            "service_status" -> ServiceStatusWidgetProvider::class.java
            else -> NextDepartureWidgetProvider::class.java
        }
        val ids = manager.getAppWidgetIds(ComponentName(this, cls))
        val views = RemoteViews(packageName, R.layout.widget_tk_simple)
        views.setTextViewText(R.id.widget_title, title)
        views.setTextViewText(R.id.widget_subtitle, subtitle)
        for (appWidgetId in ids) {
            manager.updateAppWidget(appWidgetId, views)
        }
        android.util.Log.d("WidgetBridge", "updateWidget $widgetId ids=${ids.contentToString()}")
    }
}
