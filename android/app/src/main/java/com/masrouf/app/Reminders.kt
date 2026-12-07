package com.masrouf.app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import org.json.JSONArray

/** One-shot "week closes" reminders. The page sends the next ~10, recalculated every time data changes. */
object Reminders {
    private const val PREFS = "masrouf_reminders"
    const val CHANNEL = "week_reminders"

    fun schedule(c: Context, items: JSONArray) {
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val p = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        for (i in 0 until p.getInt("count", 0)) am.cancel(pending(c, i, null, null))
        val now = System.currentTimeMillis()
        var n = 0
        for (i in 0 until items.length()) {
            val o = items.getJSONObject(i)
            val at = o.getLong("at")
            if (at <= now) continue
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending(c, n, o.getString("title"), o.getString("body")))
            n++
        }
        p.edit().putInt("count", n).putString("items", items.toString()).apply()
    }

    fun reschedule(c: Context) {
        val s = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("items", null) ?: return
        schedule(c, JSONArray(s))
    }

    private fun pending(c: Context, id: Int, title: String?, body: String?): PendingIntent {
        val i = Intent(c, ReminderReceiver::class.java).setAction("com.masrouf.app.REMIND.$id")
        if (title != null) i.putExtra("title", title).putExtra("body", body)
        return PendingIntent.getBroadcast(c, id, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    fun ensureChannel(c: Context) {
        if (Build.VERSION.SDK_INT >= 26) {
            val nm = c.getSystemService(NotificationManager::class.java)
            if (nm.getNotificationChannel(CHANNEL) == null) {
                nm.createNotificationChannel(NotificationChannel(CHANNEL, "Weekly check-in", NotificationManager.IMPORTANCE_DEFAULT))
            }
        }
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        if (Build.VERSION.SDK_INT >= 33 &&
            c.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
        Reminders.ensureChannel(c)
        val open = PendingIntent.getActivity(
            c, 0,
            Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val n = NotificationCompat.Builder(c, Reminders.CHANNEL)
            .setSmallIcon(android.R.drawable.ic_popup_reminder)
            .setContentTitle(intent.getStringExtra("title") ?: "Masrouf")
            .setContentText(intent.getStringExtra("body") ?: "Your week is about to close.")
            .setStyle(NotificationCompat.BigTextStyle().bigText(intent.getStringExtra("body") ?: ""))
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        try {
            NotificationManagerCompat.from(c).notify((intent.action ?: "").hashCode(), n)
        } catch (_: SecurityException) {}
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) Reminders.reschedule(c)
    }
}
