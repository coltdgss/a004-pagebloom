// © 2026 G-SS CO.,LTD
package com.gsslabs.pagebloom

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.time.LocalDate
import java.time.ZoneId
import java.time.temporal.ChronoUnit

/**
 * SCR-22 home-screen widget (FN-11, BAT-04): the streak label on the left and
 * a + button on the right. It only shows labels the app stored (the streak
 * number in fixed copy), never entry text, mood or tags (RULE-07).
 *
 * The app stores labels for today and the next two days, so at midnight the
 * widget picks the right one without opening the encrypted database.
 */
class PagebloomWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val label = currentLabel(widgetData)
        val newPage = widgetData.getString(KEY_NEW_PAGE, null)
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.pagebloom_widget).apply {
                if (label != null) setTextViewText(R.id.widget_streak, label)
                if (newPage != null) setContentDescription(R.id.widget_new_page, newPage)
                // EVT-SCR22-01: open the app on a new page; the lock asks first.
                setOnClickPendingIntent(
                    R.id.widget_new_page,
                    HomeWidgetLaunchIntent.getActivity(
                        context,
                        MainActivity::class.java,
                        Uri.parse("pagebloom://new"),
                    ),
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
        scheduleMidnight(context)
    }

    private fun currentLabel(data: SharedPreferences): String? {
        val start = data.getString(KEY_START, null)
        val stored = data.getString(KEY_DATE, null) ?: return start
        val days = try {
            ChronoUnit.DAYS.between(LocalDate.parse(stored), LocalDate.now())
        } catch (e: Exception) {
            return start
        }
        return if (days in 0..2) data.getString("pb_label_$days", start) else start
    }

    /** One inexact refresh just after the next local midnight (no exact-alarm permission). */
    private fun scheduleMidnight(context: Context) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        val next = LocalDate.now().plusDays(1).atStartOfDay(ZoneId.systemDefault())
            .plusMinutes(1).toInstant().toEpochMilli()
        val ids = AppWidgetManager.getInstance(context)
            .getAppWidgetIds(ComponentName(context, PagebloomWidgetProvider::class.java))
        val intent = Intent(context, PagebloomWidgetProvider::class.java).apply {
            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        }
        val pending = PendingIntent.getBroadcast(
            context,
            REQUEST_MIDNIGHT,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        alarms.setAndAllowWhileIdle(AlarmManager.RTC, next, pending)
    }

    companion object {
        private const val KEY_DATE = "pb_date"
        private const val KEY_START = "pb_start"
        private const val KEY_NEW_PAGE = "pb_new_page"
        private const val REQUEST_MIDNIGHT = 4022
    }
}
