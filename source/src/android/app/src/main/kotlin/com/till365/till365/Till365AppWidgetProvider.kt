package com.till365.till365

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class Till365AppWidgetProvider : HomeWidgetProvider() {

  override fun onUpdate(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetIds: IntArray,
      widgetData: SharedPreferences,
  ) {
    appWidgetIds.forEach { widgetId ->
      val views =
          RemoteViews(context.packageName, R.layout.widget_till365).apply {
            val has = widgetData.getBoolean("has_event", false)
            val title = widgetData.getString("title", "") ?: ""
            val day = widgetData.getString("day_label", "") ?: ""
            val stale = widgetData.getBoolean("stale", false)

            setTextViewText(R.id.widget_title, title)
            setTextViewText(R.id.widget_day, if (has) day else "")
            setViewVisibility(
                R.id.widget_stale,
                if (stale) View.VISIBLE else View.GONE,
            )
            if (stale) {
              setTextViewText(R.id.widget_stale, context.getString(R.string.widget_stale_hint))
            }

            val launchUri =
                if (has) {
                  val id = widgetData.getString("event_id", "") ?: ""
                  if (id.isNotEmpty()) Uri.parse("till365://event?id=$id")
                  else Uri.parse("till365://today")
                } else {
                  Uri.parse("till365://today")
                }
            val pendingIntent =
                HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    launchUri,
                )
            setOnClickPendingIntent(R.id.widget_container, pendingIntent)
          }
      appWidgetManager.updateAppWidget(widgetId, views)
    }
  }
}
