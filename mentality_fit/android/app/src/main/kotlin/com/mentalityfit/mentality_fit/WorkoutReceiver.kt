package com.mentalityfit.mentality_fit

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.RingtoneManager
import android.os.Build
import java.util.Calendar
import java.util.Locale

/** "Hadi antrenmana" bildirimi: her gün seçilen saatte, o gün set girilmediyse. */
class WorkoutReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            REMIND -> {
                remind(context)
                schedule(context)
            }
            // Bildirimdeki "1 saat sonra".
            SNOOZE -> {
                manager(context).cancel(ID)
                fire(context, System.currentTimeMillis() + AlarmManager.INTERVAL_HOUR, alarm(context, AGAIN))
            }
            AGAIN -> remind(context)
            // Telefon yeniden başlayınca, uygulama güncellenince ya da saat değişince yeniden kurulur.
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> schedule(context)
        }
    }

    companion object {
        private const val REMIND = "com.mentalityfit.WORKOUT"
        private const val SNOOZE = "com.mentalityfit.WORKOUT_SNOOZE"
        private const val AGAIN = "com.mentalityfit.WORKOUT_AGAIN"

        /** Kanalın önemi sonradan yükseltilemediği için eski "antrenman" kanalının yerine geçti. */
        private const val CHANNEL = "antrenman2"
        private const val ID = 42
        private val VIBRATION = longArrayOf(0, 250, 150, 250)

        /** Gün içindeki dakika; kapalıyken -1. */
        private const val AT = "workoutReminder"

        private fun manager(c: Context) =
            c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        private fun alarm(c: Context, action: String = REMIND) = PendingIntent.getBroadcast(
            c, 3, Intent(c, WorkoutReceiver::class.java).setAction(action),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        /** [deneme] ise o gün set girilmiş olsa da gelir. */
        private fun remind(c: Context, deneme: Boolean = false) {
            val p = WidgetData.prefs(c)
            if (!p.getBoolean("signedIn", false) && !deneme) return
            val (sets, streak) = StreakWidgetProvider.today(c)
            if (sets > 0 && !deneme) return
            val name = p.getString("name", "").orEmpty()
            val texts = listOf(
                "Ejderhan bugün seni bekliyor. Bir set bile onu güçlendirir.",
                "On dakika yeter. Bir hareket seç ve başla.",
                "Bugün henüz set yok. İlk seti şimdi yap.",
                "Kasların dinlendi, sıra sende.",
            )
            val plan = planDay(p, WidgetData.today())
            val rest = plan != null && plan.focus == null
            val title = (if (rest) "Bugün dinlenme günü" else "Hadi antrenmana") + if (name.isEmpty()) "!" else ", $name!"
            val text = when {
                plan?.focus != null -> "Bugün ${plan.focus.lowercase(Locale("tr"))} günü: " +
                    plan.moves.joinToString(", ") { it.first } + "."
                plan != null -> "Kısa bir yürüyüş ya da esneme yeter."
                else -> texts[Calendar.getInstance().get(Calendar.DAY_OF_YEAR) % texts.size]
            } + if (streak > 0) " $streak günlük serin sürüyor." else ""
            val sound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            val b = if (Build.VERSION.SDK_INT >= 26) {
                manager(c).deleteNotificationChannel("antrenman")
                manager(c).createNotificationChannel(
                    NotificationChannel(CHANNEL, "Hadi antrenmana", NotificationManager.IMPORTANCE_HIGH).apply {
                        description = "Her gün seçilen saatte gelen antrenman hatırlatıcısı"
                        enableVibration(true)
                        vibrationPattern = VIBRATION
                        lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    }
                )
                Notification.Builder(c, CHANNEL)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(c).setPriority(Notification.PRIORITY_HIGH).setSound(sound).setVibrate(VIBRATION)
            }
            b.setSmallIcon(R.drawable.mf_bildirim)
                .setLargeIcon(PetWidget.image(c, p, 192))
                .setColor(0xFFD30000.toInt())
                .setContentTitle(title)
                .setContentText(text)
                .setStyle(Notification.BigTextStyle().bigText(text))
                .setCategory(Notification.CATEGORY_REMINDER)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setShowWhen(true)
                .setContentIntent(WidgetData.openApp(c))
                .setAutoCancel(true)
                .addAction(Notification.Action.Builder(null, "Başla", WidgetData.openApp(c)).build())
                .addAction(Notification.Action.Builder(null, "1 saat sonra", alarm(c, SNOOZE)).build())
            try {
                manager(c).notify(ID, b.build())
            } catch (_: SecurityException) {
                // Bildirim izni geri alınmış.
            }
        }

        /** Tam dakikasında çalar; telefon izin vermiyorsa birkaç dakika kayabilir. */
        private fun fire(c: Context, at: Long, what: PendingIntent) {
            val m = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            try {
                if (Build.VERSION.SDK_INT < 31 || m.canScheduleExactAlarms()) {
                    m.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, what)
                    return
                }
            } catch (_: SecurityException) {
                // İzin arada geri alınmış.
            }
            m.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, what)
        }

        /** Sıradaki günü kurar. Uygulama her açıldığında da çağrılır. */
        fun schedule(c: Context) {
            val at = WidgetData.prefs(c).getInt(AT, -1)
            if (at < 0) return
            val next = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, at / 60)
                set(Calendar.MINUTE, at % 60)
                set(Calendar.SECOND, 0)
                if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
            }
            fire(c, next.timeInMillis, alarm(c))
        }

        /** "Şimdi dene": bildirimi hemen gösterir. */
        fun test(c: Context) = remind(c, deneme = true)

        fun set(c: Context, at: Int) {
            WidgetData.prefs(c).edit().putInt(AT, at).apply()
            if (at >= 0) {
                schedule(c)
            } else {
                (c.getSystemService(Context.ALARM_SERVICE) as AlarmManager).let {
                    it.cancel(alarm(c))
                    it.cancel(alarm(c, AGAIN))
                }
                manager(c).cancel(ID)
            }
        }
    }
}
