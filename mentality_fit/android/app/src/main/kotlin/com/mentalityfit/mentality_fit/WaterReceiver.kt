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

/** Su hatırlatıcısı ve "+1 bardak" düğmeleri. */
class WaterReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            DRINK -> {
                WidgetData.addWater(context)
                manager(context).cancel(ID)
            }
            REMIND -> remind(context)
            // Telefon yeniden başlayınca ya da uygulama güncellenince alarmlar silinir.
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED ->
                if (WidgetData.prefs(context).getBoolean(ON, false)) schedule(context)
        }
    }

    private fun remind(c: Context) {
        val p = WidgetData.prefs(c)
        val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
        val n = WidgetData.water(p)
        val goal = p.getInt("waterGoal", 8)
        if (!p.getBoolean("signedIn", false) || hour !in 9..21 || n >= goal) return
        val b = if (Build.VERSION.SDK_INT >= 26) {
            manager(c).createNotificationChannel(
                NotificationChannel(CHANNEL, "Su hatırlatıcısı", NotificationManager.IMPORTANCE_DEFAULT)
            )
            Notification.Builder(c, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(c)
        }
        b.setSmallIcon(R.drawable.mf_drop)
            .setColor(0xFFFF5B14.toInt())
            .setContentTitle("Su zamanı")
            .setContentText("Bugün $n / $goal bardak. Bir bardak daha iyi gelir.")
            .setContentIntent(WidgetData.openApp(c))
            .setAutoCancel(true)
            .addAction(
                Notification.Action.Builder(null, "1 bardak içtim", WidgetData.drinkIntent(c)).build()
            )
        try {
            manager(c).notify(ID, b.build())
        } catch (_: SecurityException) {
            // Bildirim izni geri alınmış.
        }
    }

    companion object {
        const val DRINK = "com.mentalityfit.DRINK"
        private const val REMIND = "com.mentalityfit.REMIND"
        private const val CHANNEL = "su"
        private const val ID = 41
        private const val ON = "reminderOn"
        private const val EVERY = 2 * AlarmManager.INTERVAL_HOUR

        private fun manager(c: Context) =
            c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        private fun alarm(c: Context) = PendingIntent.getBroadcast(
            c, 2, Intent(c, WaterReceiver::class.java).setAction(REMIND),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        private fun schedule(c: Context) {
            (c.getSystemService(Context.ALARM_SERVICE) as AlarmManager).setInexactRepeating(
                AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + EVERY, EVERY, alarm(c)
            )
        }

        fun allowed(c: Context) = Build.VERSION.SDK_INT < 24 || manager(c).areNotificationsEnabled()

        fun set(c: Context, on: Boolean) {
            WidgetData.prefs(c).edit().putBoolean(ON, on).apply()
            if (on) {
                schedule(c)
            } else {
                (c.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(alarm(c))
                manager(c).cancel(ID)
            }
        }
    }
}
