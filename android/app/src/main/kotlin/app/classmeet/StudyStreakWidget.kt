package app.classmeet

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews

/**
 * The "Study streak" home-screen widget (13.7, AP5 5567:6142): "4 day
 * streak", this week Monday to Sunday (a bolt for a studied day, else its
 * letter) and "I reviewed today". A tap opens the Study Streak page.
 *
 * The app sends what to show over the `app.classmeet/home_widgets` channel
 * (see [MainActivity]); [save] keeps it in its own preferences, so a widget
 * placed later, or redrawn after a restart, shows the last streak. Before
 * the app has run, the widget says "Open ClassMeet to start".
 */
class StudyStreakWidget : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        appWidgetManager.updateAppWidget(appWidgetIds, views(context))
    }

    companion object {
        private const val PREFS = "study_streak_widget"
        private const val KEY_TITLE = "title"
        private const val KEY_TODAY = "today"
        private const val KEY_LETTERS = "letters"
        private const val KEY_STUDIED = "studied"

        /** The app route the widget opens (Routes.streak). */
        private const val STREAK_ROUTE = "/home/streak"

        private val DEFAULT_LETTERS = listOf("M", "T", "W", "T", "F", "S", "S")

        private val DONE_IDS = intArrayOf(
            R.id.day0_done, R.id.day1_done, R.id.day2_done, R.id.day3_done,
            R.id.day4_done, R.id.day5_done, R.id.day6_done,
        )
        private val LETTER_IDS = intArrayOf(
            R.id.day0_letter, R.id.day1_letter, R.id.day2_letter,
            R.id.day3_letter, R.id.day4_letter, R.id.day5_letter,
            R.id.day6_letter,
        )

        /** Keeps the streak to show and redraws every placed widget. */
        fun save(
            context: Context,
            title: String,
            today: String,
            letters: List<String>,
            studied: List<Boolean>,
        ) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString(KEY_TITLE, title)
                .putString(KEY_TODAY, today)
                .putString(KEY_LETTERS, letters.joinToString(","))
                .putString(KEY_STUDIED, studied.joinToString("") { if (it) "1" else "0" })
                .apply()
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, StudyStreakWidget::class.java),
            )
            if (ids.isNotEmpty()) manager.updateAppWidget(ids, views(context))
        }

        private fun views(context: Context): RemoteViews {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val title = prefs.getString(KEY_TITLE, null)
                ?: context.getString(R.string.widget_streak_title_empty)
            val today = prefs.getString(KEY_TODAY, null)
                ?: context.getString(R.string.widget_streak_today_empty)
            val letters = prefs.getString(KEY_LETTERS, null)?.split(",")
                ?: DEFAULT_LETTERS
            val studied = prefs.getString(KEY_STUDIED, null) ?: ""

            val views = RemoteViews(context.packageName, R.layout.study_streak_widget)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_today, today)
            for (i in DONE_IDS.indices) {
                val done = studied.getOrNull(i) == '1'
                views.setViewVisibility(DONE_IDS[i], if (done) View.VISIBLE else View.GONE)
                views.setViewVisibility(LETTER_IDS[i], if (done) View.GONE else View.VISIBLE)
                views.setTextViewText(LETTER_IDS[i], letters.getOrElse(i) { "" })
            }
            views.setContentDescription(R.id.widget_root, "$title. $today")

            // Flutter takes the intent's path as the first route (deep
            // linking is on in the manifest), or pushes it when running.
            val open = Intent(context, MainActivity::class.java).apply {
                action = Intent.ACTION_VIEW
                data = Uri.parse("classmeet://app$STREAK_ROUTE")
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            views.setOnClickPendingIntent(
                R.id.widget_root,
                PendingIntent.getActivity(
                    context,
                    0,
                    open,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
            return views
        }
    }
}
