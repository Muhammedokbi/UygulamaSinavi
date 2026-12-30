package com.mentalityfit.mentality_fit

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.Calendar

/** "Hadi antrenmana" bildirimi: her gün seçilen saatte, o gün set girilmediyse. */
class WorkoutReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            REMIND -> {
                remind(context)
                schedule(context)
            }
            // Telefon yeniden başlayınca, uygulama güncellenince ya da saat değişince yeniden kurulur.
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> schedule(context)
        }
    }

    private fun remind(c: Context) {
        val p = WidgetData.prefs(c)
        if (!p.getBoolean("signedIn", false)) return
        val (sets, streak) = StreakWidgetProvider.today(c)
        if (sets > 0) return
        val name = p.getString("name", "").orEmpty()
        val title = if (name.isEmpty()) "Hadi antrenmana!" else "Hadi antrenmana, $name!"
        val texts = listOf(
            "Ejderhan bugün seni bekliyor. Bir set bile onu güçlendirir.",
            "On dakika yeter. Bir hareket seç ve başla.",
            "Bugün henüz set yok. İlk seti şimdi yap.",
            "Kasların dinlendi, sıra sende.",
        )
        val text = if (streak > 0) "$streak günlük serin sürüyor. Bugünü de ekle."
        else texts[Calendar.getInstance().get(Calendar.DAY_OF_YEAR) % texts.size]
        val b = if (Build.VERSION.SDK_INT >= 26) {
            manager(c).createNotificationChannel(
                NotificationChannel(CHANNEL, "Antrenman hatırlatıcısı", NotificationManager.IMPORTANCE_DEFAULT)
            )
            Notification.Builder(c, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(c)
        }
        b.setSmallIcon(R.drawable.mf_bildirim)
            .setColor(0xFFD30000.toInt())
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(Notification.BigTextStyle().bigText(text))
            .setContentIntent(WidgetData.openApp(c))
            .setAutoCancel(true)
        try {
            manager(c).notify(ID, b.build())
        } catch (_: SecurityException) {
            // Bildirim izni geri alınmış.
        }
    }

    companion object {
        private const val REMIND = "com.mentalityfit.WORKOUT"
        private const val CHANNEL = "antrenman"
        private const val ID = 42

        /** Gün içindeki dakika; kapalıyken -1. */
        private const val AT = "workoutReminder"

        private fun manager(c: Context) =
            c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        private fun alarm(c: Context) = PendingIntent.getBroadcast(
            c, 3, Intent(c, WorkoutReceiver::class.java).setAction(REMIND),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        /** Sıradaki günü kurar; telefon uykudayken de çalar, birkaç dakika kayabilir. */
        private fun schedule(c: Context) {
            val at = WidgetData.prefs(c).getInt(AT, -1)
            if (at < 0) return
            val next = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, at / 60)
                set(Calendar.MINUTE, at % 60)
                set(Calendar.SECOND, 0)
                if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
            }
            (c.getSystemService(Context.ALARM_SERVICE) as AlarmManager)
                .setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.timeInMillis, alarm(c))
        }

        fun set(c: Context, at: Int) {
            WidgetData.prefs(c).edit().putInt(AT, at).apply()
            if (at >= 0) {
                schedule(c)
            } else {
                (c.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(alarm(c))
                manager(c).cancel(ID)
            }
        }
    }
}
