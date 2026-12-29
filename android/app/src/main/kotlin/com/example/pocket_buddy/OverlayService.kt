package com.example.pocket_buddy

import android.app.*
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.PixelFormat
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.view.*
import android.widget.ImageView
import kotlin.math.abs

class OverlayService : Service() {
    private var bubble: ImageView? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        notifyRunning()
        if (intent?.action == "stop") getSharedPreferences("overlay", MODE_PRIVATE).edit().putBoolean("on", false).apply()
        if (intent?.action == "stop" || !Settings.canDrawOverlays(this)) stopSelf()
        else if (bubble == null) addBubble()
        return START_NOT_STICKY
    }

    @Suppress("DEPRECATION")
    private fun notifyRunning() {
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel("bubble", "Buddy bubble", NotificationManager.IMPORTANCE_LOW))
            Notification.Builder(this, "bubble")
        } else Notification.Builder(this)
        val stop = PendingIntent.getService(this, 0,
            Intent(this, OverlayService::class.java).setAction("stop"), PendingIntent.FLAG_IMMUTABLE)
        val note = builder.setContentTitle("Buddy is floating")
            .setContentText("Tap here to close the bubble")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentIntent(stop).build()
        if (Build.VERSION.SDK_INT >= 34) startForeground(1, note, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        else startForeground(1, note)
    }

    @Suppress("DEPRECATION")
    private fun addBubble() {
        val wm = getSystemService(WindowManager::class.java)
        val size = (60 * resources.displayMetrics.density).toInt()
        val params = WindowManager.LayoutParams(size, size,
            if (Build.VERSION.SDK_INT >= 26) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE, PixelFormat.TRANSLUCENT)
        params.gravity = Gravity.TOP or Gravity.START
        params.y = size * 3
        val view = ImageView(this)
        view.setImageResource(R.drawable.buddy)
        var downX = 0f; var downY = 0f; var startX = 0; var startY = 0; var moved = false
        view.setOnTouchListener { v, e ->
            when (e.action) {
                MotionEvent.ACTION_DOWN -> {
                    downX = e.rawX; downY = e.rawY; startX = params.x; startY = params.y; moved = false
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = e.rawX - downX; val dy = e.rawY - downY
                    if (abs(dx) > 12 || abs(dy) > 12) moved = true
                    if (moved) {
                        params.x = startX + dx.toInt(); params.y = startY + dy.toInt()
                        wm.updateViewLayout(v, params)
                    }
                }
                MotionEvent.ACTION_UP -> if (!moved) {
                    ScreenReader.instance?.capture()
                    startActivity(Intent(this, MainActivity::class.java)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP))
                }
            }
            true
        }
        wm.addView(view, params)
        bubble = view
    }

    override fun onDestroy() {
        bubble?.let { getSystemService(WindowManager::class.java).removeView(it) }
        bubble = null
        super.onDestroy()
    }
}
