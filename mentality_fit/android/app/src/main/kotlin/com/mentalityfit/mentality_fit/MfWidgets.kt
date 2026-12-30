package com.mentalityfit.mentality_fit

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import java.util.Locale
import java.util.TimeZone

/** Uygulamanın widget'lar için bıraktığı son değerler. */
object WidgetData {
    private const val PENDING = "pendingWater."

    fun prefs(c: Context): SharedPreferences =
        c.getSharedPreferences("mentality_fit_widget", Context.MODE_PRIVATE)

    fun today(): Long {
        val now = System.currentTimeMillis()
        return (now + TimeZone.getDefault().getOffset(now)) / 86_400_000L
    }

    fun isToday(p: SharedPreferences) = p.getLong("savedDay", 0) == today()

    private fun dayKey(): String =
        java.text.SimpleDateFormat("yyyy-MM-dd", Locale.US).format(java.util.Date())

    /** Bugünkü bardak: uygulamanın kaydı ve henüz aktarılmamış dokunuşlar. */
    fun water(p: SharedPreferences): Int =
        (if (isToday(p)) p.getInt("water", 0) else 0) + p.getInt(PENDING + dayKey(), 0)

    fun addWater(c: Context) {
        val p = prefs(c)
        if (!p.getBoolean("signedIn", false)) return
        val k = PENDING + dayKey()
        p.edit().putInt(k, p.getInt(k, 0) + 1).apply()
        refresh(c, WaterWidget::class.java)
        refresh(c, DayWidget::class.java)
    }

    /** Biriken bardakları gün başına verir ve sıfırlar. */
    fun takeWater(c: Context): Map<String, Int> {
        val p = prefs(c)
        val out = p.all.filter { it.key.startsWith(PENDING) }
            .map { it.key.removePrefix(PENDING) to (it.value as Int) }.toMap()
        if (out.isNotEmpty()) {
            val e = p.edit()
            out.keys.forEach { e.remove(PENDING + it) }
            e.apply()
        }
        return out
    }

    fun save(c: Context, d: Map<*, *>) {
        val e = prefs(c).edit()
        fun int(k: String) = e.putInt(k, (d[k] as Number).toInt())
        listOf("water", "waterGoal", "weekDays", "kcal", "kcalGoal", "protein", "proteinGoal")
            .forEach { int(it) }
        e.putBoolean("dark", d["dark"] as Boolean)
        e.putBoolean("signedIn", d["signedIn"] as Boolean)
        e.putLong("weekStart", (d["weekStart"] as Number).toLong())
        listOf("days", "plan", "pet", "petNote", "petStats").forEach { e.putString(it, d[it] as? String) }
        e.putFloat("kg", (d["kg"] as Number).toFloat())
        e.putFloat("kgChange", (d["kgChange"] as Number).toFloat())
        e.apply()
        // Seri widget'ı ortak "savedDay" değerini de yazar.
        StreakWidgetProvider.save(c, d)
        listOf(
            WaterWidget::class.java, WeekWidget::class.java, WeightWidget::class.java, MealWidget::class.java,
            ProteinWidget::class.java, PlanWidget::class.java, PetWidget::class.java,
            CalendarWidget::class.java, DayWidget::class.java
        ).forEach { refresh(c, it) }
    }

    fun <T : MfWidget> refresh(c: Context, type: Class<T>) {
        val m = AppWidgetManager.getInstance(c)
        val ids = m.getAppWidgetIds(ComponentName(c, type))
        if (ids.isEmpty()) return
        val views = type.getDeclaredConstructor().newInstance().build(c)
        ids.forEach { m.updateAppWidget(it, views) }
    }

    /** Uygulamada seçili temayı widget'a uygular. */
    fun paint(c: Context, v: RemoteViews, root: Int, strong: List<Int>, soft: List<Int>) {
        val dark = prefs(c).getBoolean("dark", false)
        v.setInt(root, "setBackgroundResource", if (dark) R.drawable.mf_widget_bg_koyu else R.drawable.mf_widget_bg)
        val text = if (dark) 0xFFFFFFFF.toInt() else 0xFF000000.toInt()
        val quiet = if (dark) 0xFFC4C4C4.toInt() else 0xFF383838.toInt()
        strong.forEach { v.setTextColor(it, text) }
        soft.forEach { v.setTextColor(it, quiet) }
    }

    fun openApp(c: Context): PendingIntent = PendingIntent.getActivity(
        c, 0,
        Intent(c, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )

    fun drinkIntent(c: Context): PendingIntent = PendingIntent.getBroadcast(
        c, 1,
        Intent(c, WaterReceiver::class.java).setAction(WaterReceiver.DRINK),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )
}

/** Bütün widget'ların ortak kısmı: görünüm çizilir, hepsine uygulanır. */
abstract class MfWidget : AppWidgetProvider() {
    abstract fun build(c: Context): RemoteViews

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val views = build(context)
        ids.forEach { manager.updateAppWidget(it, views) }
    }
}

/** Küçük widget'ların ortak görünümü: başlık, büyük değer, alt satır, çubuk. */
abstract class SmallWidget : MfWidget() {
    class Content(
        val title: String,
        val value: String,
        val note: String,
        val now: Int = 0,
        val goal: Int = 0,
        val addWater: Boolean = false
    )

    abstract fun content(p: SharedPreferences): Content

    override fun build(c: Context): RemoteViews {
        val x = content(WidgetData.prefs(c))
        val v = RemoteViews(c.packageName, R.layout.mf_small)
        WidgetData.paint(
            c, v, R.id.mf_small_root,
            listOf(R.id.mf_small_title, R.id.mf_small_value), listOf(R.id.mf_small_note)
        )
        v.setTextViewText(R.id.mf_small_title, x.title)
        v.setTextViewText(R.id.mf_small_value, x.value)
        v.setTextViewText(R.id.mf_small_note, x.note)
        v.setViewVisibility(R.id.mf_small_progress, if (x.goal > 0) View.VISIBLE else View.GONE)
        if (x.goal > 0) v.setProgressBar(R.id.mf_small_progress, x.goal, minOf(x.now, x.goal), false)
        v.setViewVisibility(R.id.mf_small_add, if (x.addWater) View.VISIBLE else View.GONE)
        if (x.addWater) v.setOnClickPendingIntent(R.id.mf_small_add, WidgetData.drinkIntent(c))
        v.setOnClickPendingIntent(R.id.mf_small_root, WidgetData.openApp(c))
        return v
    }
}

class WaterWidget : SmallWidget() {
    override fun content(p: SharedPreferences): Content {
        val n = WidgetData.water(p)
        val goal = p.getInt("waterGoal", 8)
        return Content(
            "Su", "$n / $goal",
            if (n >= goal) "Hedef tamam!" else "${goal - n} bardak kaldı",
            n, goal, p.getBoolean("signedIn", false)
        )
    }
}

class WeekWidget : SmallWidget() {
    override fun content(p: SharedPreferences): Content {
        // Pazartesi gelince uygulama açılmasa da sıfırlanır.
        val n = if (WidgetData.today() - p.getLong("weekStart", 0) < 7) p.getInt("weekDays", 0) else 0
        return Content(
            "Bu hafta", "$n", if (n == 0) "İlk antrenman bekliyor" else "gün antrenman yapıldı", n, 7
        )
    }
}

class WeightWidget : SmallWidget() {
    override fun content(p: SharedPreferences): Content {
        val tr = Locale("tr")
        val kg = p.getFloat("kg", 0f)
        val d = p.getFloat("kgChange", 0f)
        return Content(
            "Kilo",
            if (kg == 0f) "–" else String.format(tr, "%.1f kg", kg),
            when {
                kg == 0f -> "Kilonu uygulamada gir"
                d < 0 -> String.format(tr, "%.1f kg verildi", -d)
                d > 0 -> String.format(tr, "%.1f kg alındı", d)
                else -> "Başlangıç kilosu"
            }
        )
    }
}

class MealWidget : SmallWidget() {
    override fun content(p: SharedPreferences): Content {
        val today = WidgetData.isToday(p)
        val kcal = if (today) p.getInt("kcal", 0) else 0
        val protein = if (today) p.getInt("protein", 0) else 0
        val goal = p.getInt("kcalGoal", 0)
        val pg = p.getInt("proteinGoal", 0)
        return Content(
            "Yemek", "$kcal kcal",
            if (goal > 0) "Hedef $goal kcal, protein $protein / $pg g" else "Protein $protein g",
            kcal, goal
        )
    }
}

class ProteinWidget : SmallWidget() {
    override fun content(p: SharedPreferences): Content {
        val n = if (WidgetData.isToday(p)) p.getInt("protein", 0) else 0
        val goal = p.getInt("proteinGoal", 0)
        return Content(
            "Protein", if (goal > 0) "$n / $goal g" else "$n g",
            when {
                goal == 0 -> "Boy ve kilo girilince hedef çıkar"
                n >= goal -> "Hedef tamam!"
                else -> "${goal - n} g kaldı"
            },
            n, goal
        )
    }
}
