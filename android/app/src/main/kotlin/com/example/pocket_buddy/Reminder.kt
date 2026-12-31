package com.example.pocket_buddy

import android.app.*
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

/** Shows a reminder even when the app is closed. */
class Reminder : BroadcastReceiver() {
    @Suppress("DEPRECATION")
    override fun onReceive(context: Context, intent: Intent) {
        val manager = context.getSystemService(NotificationManager::class.java)
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(NotificationChannel("remind", "Reminders", NotificationManager.IMPORTANCE_HIGH))
            Notification.Builder(context, "remind")
        } else Notification.Builder(context)
        val open = PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        manager.notify(System.currentTimeMillis().toInt(), builder.setContentTitle("Buddy reminder")
            .setContentText(intent.getStringExtra("text"))
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentIntent(open).setAutoCancel(true).build())
    }
}
