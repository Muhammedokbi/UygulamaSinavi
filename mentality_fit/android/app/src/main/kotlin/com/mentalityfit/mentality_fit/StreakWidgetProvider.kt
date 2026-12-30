package com.mentalityfit.mentality_fit

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import java.util.TimeZone

/**
 * Ana ekran widget'ı: seri, günlük hedef ve seviye.
 * Veriyi uygulama [save] ile yazar; gün değişince widget kendisi düzeltir
 * (bugün set yoksa 0 gösterir, seri koptuysa 0 yapar).
 */
class StreakWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, buildViews(context))
    }

    companion object {
        private const val PREFS = "mentality_fit_widget"

        private fun todayEpochDay(): Long {
            val now = System.currentTimeMillis()
            return (now + TimeZone.getDefault().getOffset(now)) / 86_400_000L
        }

        fun save(context: Context, data: Map<*, *>) {
            val p = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            p.putInt("streak", (data["streak"] as Number).toInt())
            p.putLong("lastWorkoutDay", (data["lastWorkoutDay"] as Number).toLong())
            p.putInt("todaySets", (data["todaySets"] as Number).toInt())
            p.putInt("goal", (data["goal"] as Number).toInt())
            p.putInt("level", (data["level"] as Number).toInt())
            p.putInt("xp", (data["xp"] as Number).toInt())
            p.putBoolean("dark", data["dark"] as Boolean)
            p.putString("name", data["name"] as String)
            p.putLong("savedDay", todayEpochDay())
            p.apply()
            refreshAll(context)
        }

        /** Bugünkü set sayısı ve sürmekte olan seri. */
        fun today(context: Context): Pair<Int, Int> {
            val p = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val today = todayEpochDay()
            val sets = if (p.getLong("savedDay", 0) == today) p.getInt("todaySets", 0) else 0
            val streak = if (p.getLong("lastWorkoutDay", Long.MIN_VALUE) >= today - 1) p.getInt("streak", 0) else 0
            return sets to streak
        }

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, StreakWidgetProvider::class.java))
            for (id in ids) manager.updateAppWidget(id, buildViews(context))
        }

        private fun buildViews(context: Context): RemoteViews {
            val p = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val (todaySets, streak) = today(context)
            val goal = p.getInt("goal", 5)
            val level = p.getInt("level", 1)
            val name = p.getString("name", null)

            val v = RemoteViews(context.packageName, R.layout.mf_widget)
            WidgetData.paint(
                context, v, R.id.mf_widget_root,
                listOf(R.id.mf_title, R.id.mf_streak, R.id.mf_streak_label, R.id.mf_goal),
                listOf(R.id.mf_level, R.id.mf_status)
            )
            v.setImageViewResource(
                R.id.mf_logo_view,
                if (p.getBoolean("dark", false)) R.drawable.mf_logo else R.drawable.mf_logo_acik
            )
            v.setTextViewText(R.id.mf_streak, streak.toString())
            v.setTextViewText(R.id.mf_level, "Seviye $level")
            v.setTextViewText(R.id.mf_title, if (name.isNullOrBlank()) "MENTALITY FIT" else "Hadi $name")
            v.setTextViewText(R.id.mf_goal, "Günlük hedef: ${minOf(todaySets, goal)} / $goal set")
            v.setProgressBar(R.id.mf_progress, goal, minOf(todaySets, goal), false)
            v.setTextViewText(
                R.id.mf_status,
                when {
                    todaySets >= goal -> "Hedef tamam!"
                    todaySets > 0 -> "${goal - todaySets} set kaldı"
                    streak > 0 -> "Seriyi bozma!"
                    else -> "Bugün başla!"
                }
            )

            val open = Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            val pi = PendingIntent.getActivity(
                context, 0, open,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            v.setOnClickPendingIntent(R.id.mf_widget_root, pi)
            return v
        }
    }
}
