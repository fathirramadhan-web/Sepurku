package id.sepurku.sepurku

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "id.sepurku.sepurku/core"
        private const val LOCATION_CHANNEL = "id.sepurku.sepurku/location"
        private const val ACTIVITY_CHANNEL = "id.sepurku.sepurku/activity"
        private var locationSink: EventChannel.EventSink? = null
        private var activitySink: EventChannel.EventSink? = null

        /** Dipanggil ActiveTripLocationService tiap ada fix lokasi baru. */
        fun emitLocation(lat: Double, lon: Double, accuracy: Float, speed: Float) {
            locationSink?.success(
                mapOf(
                    "lat" to lat, "lon" to lon,
                    "accuracy" to accuracy.toDouble(), "speed" to speed.toDouble()
                )
            )
        }

        /** Dipanggil ActivityTransitionReceiver saat naik/turun kendaraan. */
        fun emitActivity(type: Int, isEnter: Boolean, confidence: Float = 100f) {
            activitySink?.success(
                mapOf("type" to type, "enter" to isEnter, "confidence" to confidence.toDouble())
            )
        }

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
                    "startTripTracking" -> {
                        ActiveTripLocationService.start(this)
                        ActivityTransitionReceiver.register(this)
                        result.success(true)
                    }
                    "stopTripTracking" -> {
                        ActiveTripLocationService.stop(this)
                        ActivityTransitionReceiver.unregister(this)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        // Stream posisi kereta saat perjalanan aktif.
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, LOCATION_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    locationSink = events
                }

                override fun onCancel(arguments: Any?) {
                    locationSink = null
                }
            })
        // Stream transisi aktivitas (naik/turun kendaraan).
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, ACTIVITY_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    activitySink = events
                }

                override fun onCancel(arguments: Any?) {
                    activitySink = null
                }
            })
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

    override fun onDestroy() {
        locationSink = null
        activitySink = null
        super.onDestroy()
    }
}
