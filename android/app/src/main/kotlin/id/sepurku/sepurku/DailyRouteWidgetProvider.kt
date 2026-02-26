package id.sepurku.sepurku

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews

/** Widget rute harian. Data diisi Dart lewat SharedPreferences "tk_widget". */
class DailyRouteWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences("tk_widget", Context.MODE_PRIVATE)
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_tk_simple)
            views.setTextViewText(
                R.id.widget_title,
                prefs.getString("widget_daily_route_title", "Rute hari ini")
            )
            views.setTextViewText(
                R.id.widget_subtitle,
                prefs.getString("widget_daily_route_subtitle", "Buka Sepurku untuk detail")
            )
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
