package com.example.pocket_buddy

import android.content.Context
import android.graphics.*
import android.os.SystemClock
import android.view.View
import kotlin.math.PI
import kotlin.math.sin

/** The floating robot: bobs, blinks, shows moods and wears headphones while audio plays. */
class BuddyView(context: Context) : View(context) {
    var mood = "happy"
    private val p = Paint(Paint.ANTI_ALIAS_FLAG)
    private var media = "none"
    private var checked = 0L
    private val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
    private val colors = mapOf("happy" to 0xFF7C7CF0, "excited" to 0xFFFFC04D, "love" to 0xFFFF7FB0,
        "sad" to 0xFF7FB4F5, "angry" to 0xFFFF6B5E, "thinking" to 0xFF4FC3B0, "sleepy" to 0xFFA7AACB, "surprised" to 0xFFB388FF, "shy" to 0xFFFFA8A8, "proud" to 0xFF5ED18A, "confused" to 0xFFC9B458, "laughing" to 0xFFFF9F45, "bored" to 0xFF9AA5B1, "scared" to 0xFF6C8CFF)
    private val glow = 0xFF6FF5FF.toInt()

    private fun fill(color: Int) = p.apply { shader = null; style = Paint.Style.FILL; this.color = color }
    private fun line(color: Int, w: Float) = p.apply {
        shader = null; style = Paint.Style.STROKE; strokeWidth = w; strokeCap = Paint.Cap.ROUND; this.color = color
    }

    override fun onDraw(c: Canvas) {
        val now = SystemClock.uptimeMillis()
        if (now - checked > 2000) { media = MediaWatcher.now(context).first; checked = now }
        val music = media == "music"
        val beat = sin(now / (if (music) 90.0 else 500.0) * PI / 2).toFloat()
        // The window is larger than the buddy so the notes have room.
        c.translate(width * .15f, height * .28f)
        c.scale(width * .7f / 66f, width * .7f / 66f)
        val dance = if (music) (now / 2400 % 3).toInt() else -1
        val step = sin(now / 160.0).toFloat()
        c.translate(5f, 11f + if (dance == 2) -kotlin.math.abs(step) * 6 else beat * 1.5f)
        if (dance == 1) { c.translate(step * 4, 0f); c.rotate(step * 8, 28f, 55f) }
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

        c.save()
        if (dance == 0) c.translate(0f, kotlin.math.abs(step) * 6)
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
        val curve = when (mood) { "sad", "angry", "scared" -> 33f; "excited", "laughing", "proud" -> 46f; "thinking", "bored", "confused" -> 37f; else -> 42f }
        if (mood == "surprised") c.drawCircle(28f, 38f, 4f, line(glow, 2.6f))
        else c.drawPath(Path().apply { moveTo(22f, 37f); quadTo(28f, curve, 34f, 37f) }, line(glow, 2.6f))
        if (media == "video") {
            c.drawRoundRect(12f, 18f, 27f, 31f, 4f, 4f, fill(0xAAFF4D4D.toInt()))
            c.drawRoundRect(29f, 18f, 44f, 31f, 4f, 4f, fill(0xAA3DA5FF.toInt()))
        }
        for (x in floatArrayOf(14f, 42f)) c.drawOval(x - 3.5f, 32f, x + 3.5f, 36f, fill(0x88FF7FB0.toInt()))
        c.restore()
        if (music) {
            for (i in 0 until 4) {
                val life = ((now % 1600) / 1600f + i * .25f) % 1f
                val side = if (i % 2 == 0) -1 else 1
                val note = fill(glow)
                note.alpha = ((1 - life) * 255).toInt()
                note.textSize = 12f
                c.drawText(if (i < 2) "♪" else "♫", 24f + side * (26 + life * 12), 26f - life * 30, note)
                note.alpha = 255
            }
            c.drawArc(1f, -2f, 55f, 50f, 180f, 180f, false, line(0xFF2B2E55.toInt(), 5f))
            for (x in floatArrayOf(-3f, 49f)) c.drawRoundRect(x, 22f, x + 10, 40f, 5f, 5f, fill(0xFFFF5FA2.toInt()))
        }
        postInvalidateDelayed(50)
    }
}
