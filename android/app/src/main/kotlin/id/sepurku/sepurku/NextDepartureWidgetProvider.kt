package id.sepurku.sepurku

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews

/**
 * Widget "keberangkatan berikutnya" — menampilkan info statis yang diisi
 * Dart lewat SharedPreferences (kunci: widget_next_departure).
 *
 * Sama seperti APK asli (NextDepartureWidgetProvider), tapi data di sini
 * diisi oleh UI Flutter, bukan service latar sendiri.
 */
class NextDepartureWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val title = prefs.getString(KEY_TITLE, "Belum ada jadwal") ?: "Belum ada jadwal"
        val subtitle = prefs.getString(KEY_SUBTITLE, "Buka aplikasi untuk memuat") ?: ""

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_tk_simple)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_subtitle, subtitle)
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    companion object {
        const val PREFS = "tk_widget"
        const val KEY_TITLE = "widget_next_departure_title"
        const val KEY_SUBTITLE = "widget_next_departure_subtitle"
    }
}
