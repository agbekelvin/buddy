package com.example.pocket_buddy

import android.content.Context
import android.graphics.*
import android.media.AudioManager
import android.os.SystemClock
import android.view.View
import kotlin.math.PI
import kotlin.math.sin

/** The floating robot: bobs, blinks, shows moods and wears headphones while audio plays. */
class BuddyView(context: Context) : View(context) {
    var mood = "happy"
    private val p = Paint(Paint.ANTI_ALIAS_FLAG)
    private val audio = context.getSystemService(AudioManager::class.java)
    private val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
    private val colors = mapOf("happy" to 0xFF7C7CF0, "excited" to 0xFFFFC04D, "love" to 0xFFFF7FB0,
        "sad" to 0xFF7FB4F5, "angry" to 0xFFFF6B5E, "thinking" to 0xFF4FC3B0, "sleepy" to 0xFFA7AACB)
    private val glow = 0xFF6FF5FF.toInt()

    private fun fill(color: Int) = p.apply { shader = null; style = Paint.Style.FILL; this.color = color }
    private fun line(color: Int, w: Float) = p.apply {
        shader = null; style = Paint.Style.STROKE; strokeWidth = w; strokeCap = Paint.Cap.ROUND; this.color = color
    }

    override fun onDraw(c: Canvas) {
        val now = SystemClock.uptimeMillis()
        val music = audio.isMusicActive
        val beat = sin(now / (if (music) 90.0 else 500.0) * PI / 2).toFloat()
        c.scale(width / 66f, width / 66f)
        c.translate(5f, 11f + beat * 1.5f)
        if (music) c.rotate(beat * 6, 28f, 28f)
        val tint = prefs.getLong("flutter.tint", 0).toInt()
        val key = if (mood == "happy") colors.keys.elementAtOrElse(tint) { "happy" } else mood
        val body = (colors[key] ?: 0xFF7C7CF0).toInt()

        if (prefs.getBoolean("flutter.cat", false)) {
            for (x in floatArrayOf(8f, 48f)) {
                c.drawPath(Path().apply { moveTo(x - 7, 16f); lineTo(x, -8f); lineTo(x + 9, 10f); close() }, fill(body))
            }
        } else {
            c.drawLine(28f, 3f, 28f, -5f, line(body, 3f))
            c.drawCircle(28f, -6f, 3.5f, fill(glow))
        }
        c.drawCircle(28f, 28f, 27f, fill(body))
        fill(Color.WHITE).shader = RadialGradient(18f, 15f, 42f,
            intArrayOf(0x99FFFFFF.toInt(), 0x00FFFFFF, 0x40000000), floatArrayOf(0f, .6f, 1f), Shader.TileMode.CLAMP)
        c.drawCircle(28f, 28f, 27f, p)
        c.drawRoundRect(8f, 13f, 48f, 44f, 15f, 15f, fill(0xFF12142E.toInt()))

        val blink = now % 3500 < 160
        for (x in floatArrayOf(20f, 36f)) {
            if (blink || mood == "sleepy") c.drawLine(x - 4, 26f, x + 4, 26f, line(glow, 2.6f))
            else if (mood == "love") c.drawPath(Path().apply {
                moveTo(x, 30f); cubicTo(x - 9, 24f, x - 5, 17f, x, 22f); cubicTo(x + 5, 17f, x + 9, 24f, x, 30f)
            }, fill(0xFFFF5F9E.toInt()))
            else {
                val dx = if (mood == "thinking") beat * 2 else 0f
                c.drawOval(x - 4 + dx, 19.5f, x + 4 + dx, 30.5f, fill(glow))
                c.drawCircle(x + 1.4f + dx, 23f, 1.4f, fill(Color.WHITE))
            }
        }
        if (mood == "angry") {
            c.drawLine(15f, 16f, 24f, 20f, line(glow, 2.6f))
            c.drawLine(41f, 16f, 32f, 20f, line(glow, 2.6f))
        }
        val curve = when (mood) { "sad", "angry" -> 33f; "excited" -> 46f; "thinking" -> 37f; else -> 42f }
        c.drawPath(Path().apply { moveTo(22f, 37f); quadTo(28f, curve, 34f, 37f) }, line(glow, 2.6f))
        for (x in floatArrayOf(14f, 42f)) c.drawOval(x - 3.5f, 32f, x + 3.5f, 36f, fill(0x88FF7FB0.toInt()))
        if (music) {
            c.drawArc(1f, -2f, 55f, 50f, 180f, 180f, false, line(0xFF2B2E55.toInt(), 5f))
            for (x in floatArrayOf(-3f, 49f)) c.drawRoundRect(x, 22f, x + 10, 40f, 5f, 5f, fill(0xFFFF5FA2.toInt()))
        }
        postInvalidateDelayed(50)
    }
}
