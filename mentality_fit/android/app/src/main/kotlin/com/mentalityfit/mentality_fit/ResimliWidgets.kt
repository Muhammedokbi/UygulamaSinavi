package com.mentalityfit.mentality_fit

import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.view.View
import android.widget.RemoteViews
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import kotlin.math.cos
import kotlin.math.sin
import org.json.JSONArray
import org.json.JSONObject

/** Koçun haftalık listesinden bir gün. */
class PlanDay(val focus: String?, val moves: List<Triple<String, String, Boolean>>)

/** Uygulamanın bıraktığı listenin [day] günü; o gün listede yoksa null. */
fun planDay(p: SharedPreferences, day: Long): PlanDay? = try {
    JSONObject(p.getString("plan", null) ?: "{}").optJSONObject("$day")?.let { g ->
        val h = g.getJSONArray("h")
        // Yapıldı işaretleri yalnızca kaydedildikleri gün geçerlidir.
        val sameDay = WidgetData.isToday(p) && day == WidgetData.today()
        PlanDay(
            if (g.isNull("o")) null else g.getString("o"),
            (0 until h.length()).map { i ->
                h.getJSONArray(i).let { Triple(it.getString(0), it.getString(1), sameDay && it.getBoolean(2)) }
            }
        )
    }
} catch (_: org.json.JSONException) {
    null
}

/** Günün set listesi; yapılanlar işaretlenir. */
class PlanWidget : MfWidget() {
    private val rows = listOf(R.id.mf_plan_1, R.id.mf_plan_2, R.id.mf_plan_3, R.id.mf_plan_4, R.id.mf_plan_5)

    override fun build(c: Context): RemoteViews {
        val p = WidgetData.prefs(c)
        val today = WidgetData.today()
        val day = planDay(p, today)
        val v = RemoteViews(c.packageName, R.layout.mf_plan)
        WidgetData.paint(c, v, R.id.mf_plan_root, rows + R.id.mf_plan_title, listOf(R.id.mf_plan_note))
        val done = day?.moves?.count { it.third } ?: 0
        val total = day?.moves?.size ?: 0
        v.setTextViewText(R.id.mf_plan_title, if (day?.focus != null) "Bugün: ${day.focus}" else "Bugünün listesi")
        v.setTextViewText(R.id.mf_plan_note, if (total > 0) "$done / $total" else "")
        val lines = when {
            !p.getBoolean("signedIn", false) || p.getString("plan", null).let { it == null || it == "{}" } && !WidgetData.isToday(p) ->
                listOf("Uygulamayı aç, liste hazırlansın.")
            day == null -> listOf("Yeni haftanın listesi için uygulamayı aç.")
            day.focus == null -> {
                val next = (today + 1..today + 7).firstOrNull { planDay(p, it)?.focus != null }
                listOf(
                    "Dinlenme günü. Hafif bir yürüyüş yeter.",
                    if (next == null) "" else "Sıradaki: ${dayName(next)}, ${planDay(p, next)!!.focus}"
                )
            }
            else -> day.moves.map { (name, dose, ok) -> "${if (ok) "✓" else "•"} $name, $dose" }
        }
        rows.forEachIndexed { i, id ->
            val text = lines.getOrNull(i).orEmpty()
            v.setTextViewText(id, text)
            v.setViewVisibility(id, if (text.isEmpty()) View.GONE else View.VISIBLE)
        }
        v.setOnClickPendingIntent(R.id.mf_plan_root, WidgetData.openApp(c))
        return v
    }

    private fun dayName(day: Long): String =
        SimpleDateFormat("EEEE", Locale("tr")).apply { timeZone = TimeZone.getTimeZone("UTC") }
            .format(Date(day * 86_400_000L))
}

/** Başlık, çizilmiş resim ve alt satırdan oluşan widget'lar. */
abstract class ImageWidget : MfWidget() {
    abstract fun title(p: SharedPreferences): String
    abstract fun note(p: SharedPreferences): String

    /** Ekran okuyucunun okuyacağı metin. */
    abstract fun describe(p: SharedPreferences): String
    abstract fun draw(c: Context, p: SharedPreferences): Bitmap

    protected fun ink(p: SharedPreferences) = if (p.getBoolean("dark", false)) 0xFFFFFFFF.toInt() else 0xFF000000.toInt()

    override fun build(c: Context): RemoteViews {
        val p = WidgetData.prefs(c)
        val v = RemoteViews(c.packageName, R.layout.mf_image)
        WidgetData.paint(c, v, R.id.mf_image_root, listOf(R.id.mf_image_title), listOf(R.id.mf_image_note))
        v.setTextViewText(R.id.mf_image_title, title(p))
        val note = note(p)
        v.setTextViewText(R.id.mf_image_note, note)
        v.setViewVisibility(R.id.mf_image_note, if (note.isEmpty()) View.GONE else View.VISIBLE)
        v.setImageViewBitmap(R.id.mf_image_view, draw(c, p))
        v.setContentDescription(R.id.mf_image_view, describe(p))
        v.setOnClickPendingIntent(R.id.mf_image_root, WidgetData.openApp(c))
        return v
    }

    companion object {
        const val RED = 0xFFD30000.toInt()
        const val EMPTY = 0x33808080
    }
}

/** Ejderha, üstündeki eşyalarla. */
class PetWidget : ImageWidget() {
    override fun title(p: SharedPreferences) = "Ejderhan"
    override fun note(p: SharedPreferences) = p.getString("petNote", null) ?: "Uygulamayı aç, gelsin"
    override fun describe(p: SharedPreferences) = "Ejderhan. ${p.getString("petStats", null).orEmpty()}"
    override fun draw(c: Context, p: SharedPreferences) = image(c, p, 256)

    companion object {
        /** Katmanları alttan üste çizer; bildirimdeki resim de budur. */
        fun image(c: Context, p: SharedPreferences, size: Int): Bitmap {
            val out = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(out)
            val layers = try {
                JSONArray(p.getString("pet", null) ?: "[[\"ice_base\",0]]")
            } catch (_: org.json.JSONException) {
                JSONArray()
            }
            for (i in 0 until layers.length()) {
                try {
                    val a = layers.getJSONArray(i)
                    // Flutter motoru açılmadan da okunur (bildirim, ana ekran).
                    val key = "flutter_assets/assets/oyun/${a.getString(0)}.png"
                    val opts = BitmapFactory.Options().apply { inSampleSize = 2 }
                    val b = c.assets.open(key).use { BitmapFactory.decodeStream(it, null, opts) } ?: continue
                    val paint = Paint(Paint.FILTER_BITMAP_FLAG).apply {
                        val hue = a.getDouble(1)
                        if (hue != 0.0) colorFilter = ColorMatrixColorFilter(hueMatrix(hue))
                    }
                    canvas.drawBitmap(b, null, Rect(0, 0, size, size), paint)
                    b.recycle()
                } catch (_: Exception) {
                    // Eşyanın resmi yoksa o katman atlanır.
                }
            }
            return out
        }

        /** Uygulamadaki ton kaydırmanın aynısı (SVG hue-rotate). */
        private fun hueMatrix(degrees: Double): ColorMatrix {
            val a = Math.toRadians(degrees)
            val k = cos(a).toFloat()
            val s = sin(a).toFloat()
            return ColorMatrix(
                floatArrayOf(
                    .213f + k * .787f - s * .213f, .715f - k * .715f - s * .715f, .072f - k * .072f + s * .928f, 0f, 0f,
                    .213f - k * .213f + s * .143f, .715f + k * .285f + s * .140f, .072f - k * .072f - s * .283f, 0f, 0f,
                    .213f - k * .213f - s * .787f, .715f - k * .715f + s * .715f, .072f + k * .928f + s * .072f, 0f, 0f,
                    0f, 0f, 0f, 1f, 0f
                )
            )
        }
    }
}

/** Son beş haftanın antrenman günleri; satırlar pazartesiden başlar. */
class CalendarWidget : ImageWidget() {
    private fun days(p: SharedPreferences) =
        p.getString("days", null).orEmpty().split(",").mapNotNull { it.toLongOrNull() }.toSet()

    /** Beş haftanın ilk pazartesisi (1970'in ilk günü perşembeydi). */
    private fun start(): Long = WidgetData.today().let { it - (it + 3) % 7 - 28 }

    override fun title(p: SharedPreferences) = "Antrenman takvimi"
    override fun note(p: SharedPreferences) = ""
    override fun describe(p: SharedPreferences) =
        "Son beş haftada ${days(p).count { it >= start() }} gün antrenman yapıldı"

    override fun draw(c: Context, p: SharedPreferences): Bitmap {
        val done = days(p)
        val first = start()
        val today = WidgetData.today()
        val cell = 50f
        val gap = 8f
        val out = Bitmap.createBitmap((7 * cell + 6 * gap).toInt(), (5 * cell + 4 * gap + 40).toInt(), Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        paint.textAlign = Paint.Align.CENTER
        paint.textSize = 26f
        paint.isFakeBoldText = true
        paint.color = ink(p)
        "PSÇPCCP".forEachIndexed { i, h -> canvas.drawText("$h", i * (cell + gap) + cell / 2, 26f, paint) }
        for (i in 0 until 35) {
            val day = first + i
            val x = (i % 7) * (cell + gap)
            val y = 40 + (i / 7) * (cell + gap)
            val r = RectF(x, y, x + cell, y + cell)
            if (day <= today) {
                paint.style = Paint.Style.FILL
                paint.color = if (day in done) RED else EMPTY
                canvas.drawRoundRect(r, 14f, 14f, paint)
            }
            if (day == today) {
                paint.style = Paint.Style.STROKE
                paint.strokeWidth = 5f
                paint.color = ink(p)
                r.inset(3f, 3f)
                canvas.drawRoundRect(r, 12f, 12f, paint)
            }
        }
        return out
    }
}

/** Günün özeti: set, su ve kalori halkaları. */
class DayWidget : ImageWidget() {
    private class Ring(val name: String, val now: Int, val goal: Int)

    private fun rings(p: SharedPreferences): List<Ring> {
        val today = WidgetData.isToday(p)
        return listOf(
            Ring("Set", if (today) p.getInt("todaySets", 0) else 0, p.getInt("goal", 5)),
            Ring("Su", WidgetData.water(p), p.getInt("waterGoal", 8)),
            Ring("kcal", if (today) p.getInt("kcal", 0) else 0, p.getInt("kcalGoal", 0))
        )
    }

    override fun title(p: SharedPreferences) = "Bugün"
    override fun note(p: SharedPreferences) = ""
    override fun describe(p: SharedPreferences) =
        rings(p).joinToString(", ") { if (it.goal > 0) "${it.name} ${it.now} / ${it.goal}" else "${it.name} ${it.now}" }

    override fun draw(c: Context, p: SharedPreferences): Bitmap {
        val size = 200f
        val gap = 28f
        val out = Bitmap.createBitmap((3 * size + 2 * gap).toInt(), size.toInt() + 48, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        rings(p).forEachIndexed { i, r ->
            val x = i * (size + gap)
            val box = RectF(x + 12, 12f, x + size - 12, size - 12)
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 22f
            paint.strokeCap = Paint.Cap.ROUND
            paint.color = EMPTY
            canvas.drawArc(box, 0f, 360f, false, paint)
            if (r.goal > 0 && r.now > 0) {
                paint.color = RED
                canvas.drawArc(box, -90f, 360f * minOf(1f, r.now.toFloat() / r.goal), false, paint)
            }
            paint.style = Paint.Style.FILL
            paint.color = ink(p)
            paint.textAlign = Paint.Align.CENTER
            paint.isFakeBoldText = true
            paint.textSize = if (r.now > 999) 50f else 64f
            canvas.drawText("${r.now}", x + size / 2, size / 2 + 22, paint)
            paint.textSize = 32f
            canvas.drawText(if (r.goal > 0) "${r.name} / ${r.goal}" else r.name, x + size / 2, size + 36, paint)
        }
        return out
    }
}
