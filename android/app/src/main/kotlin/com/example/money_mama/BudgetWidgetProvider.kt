package com.example.money_mama

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Home screen widget: this month's spending against the budget, and a "+"
 * button that opens the add form.
 *
 * The app saves ready-made text for this month and next month (keys m0_* and
 * m1_*, see lib/home_widget_sync.dart). Android redraws the widget about
 * hourly, and each redraw picks the month matching today's date, so the
 * widget moves on to the new month on the 1st without the app being opened.
 */
class BudgetWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, buildViews(context, widgetData))
        }
    }

    private fun buildViews(context: Context, data: SharedPreferences): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.budget_widget)

        views.setOnClickPendingIntent(
            R.id.widget_root,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("moneymama://open")),
        )
        views.setOnClickPendingIntent(
            R.id.add_button,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("moneymama://add")),
        )

        val thisMonth = SimpleDateFormat("yyyy-MM", Locale.US).format(Date())
        val prefix = listOf("m0", "m1").firstOrNull { data.getString("${it}_key", null) == thisMonth }

        // Start with everything below the title hidden; show what applies.
        for (v in listOf(R.id.spent_text, R.id.progress, R.id.progress_over, R.id.remaining_text, R.id.over_text, R.id.hint_text)) {
            views.setViewVisibility(v, View.GONE)
        }

        if (prefix == null) {
            // No numbers for this month yet (app not opened since it began).
            views.setTextViewText(R.id.month_label, context.getString(R.string.widget_this_month))
            show(views, R.id.hint_text, context.getString(R.string.widget_open_app))
            return views
        }

        fun text(key: String) = data.getString("${prefix}_$key", "") ?: ""
        val hide = data.getBoolean("hide_amounts", false)
        val hasBudget = data.getBoolean("${prefix}_has_budget", false)
        val over = data.getBoolean("${prefix}_over", false)
        val percent = data.getInt("${prefix}_percent", 0)

        views.setTextViewText(R.id.month_label, text("label"))

        if (!hasBudget) {
            if (!hide) show(views, R.id.spent_text, context.getString(R.string.widget_spent, text("spent")))
            show(views, R.id.hint_text, context.getString(R.string.widget_no_budget))
            return views
        }

        val bar = if (over) R.id.progress_over else R.id.progress
        views.setProgressBar(bar, 100, if (over) 100 else percent, false)
        views.setViewVisibility(bar, View.VISIBLE)

        if (hide) {
            show(views, R.id.spent_text, context.getString(R.string.widget_percent_used, percent))
            if (over) show(views, R.id.over_text, context.getString(R.string.widget_over_hidden))
        } else {
            show(views, R.id.spent_text, context.getString(R.string.widget_spent_of, text("spent"), text("planned")))
            if (over) {
                show(views, R.id.over_text, context.getString(R.string.widget_over, text("remaining")))
            } else {
                show(views, R.id.remaining_text, context.getString(R.string.widget_left, text("remaining")))
            }
        }
        return views
    }

    private fun show(views: RemoteViews, id: Int, value: CharSequence) {
        views.setTextViewText(id, value)
        views.setViewVisibility(id, View.VISIBLE)
    }
}
