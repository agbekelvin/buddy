package com.example.pocket_buddy

import android.content.ContentValues
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Intent
import android.os.Environment
import java.io.File
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream
import android.content.pm.PackageManager
import android.media.AudioManager
import android.provider.AlarmClock
import android.provider.MediaStore
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    private fun saveDownload(source: File): String = try {
        val file = source.canonicalFile
        val root = File(filesDir, "projects").canonicalPath
        if (!file.exists() || !(file.path == root || file.path.startsWith("$root/"))) "Not found in projects."
        else {
            val name = if (file.isDirectory) "${file.name}.zip" else file.name
            val out = if (Build.VERSION.SDK_INT >= 29) {
                val values = ContentValues().apply { put(MediaStore.MediaColumns.DISPLAY_NAME, name) }
                contentResolver.openOutputStream(contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)!!)!!
            } else File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), name).outputStream()
            out.use { stream ->
                if (file.isDirectory) ZipOutputStream(stream).use { zip ->
                    file.walkTopDown().filter { it.isFile }.forEach {
                        zip.putNextEntry(ZipEntry(it.relativeTo(file).path))
                        it.inputStream().use { input -> input.copyTo(zip) }
                        zip.closeEntry()
                    }
                } else file.inputStream().use { it.copyTo(stream) }
            }
            "Saved $name to Downloads"
        }
    } catch (e: Exception) { "Could not save: ${e.message}" }

    private var picking: MethodChannel.Result? = null

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 9) return
        val text = try {
            data?.data?.let { uri ->
                contentResolver.openInputStream(uri)?.bufferedReader()?.use { reader ->
                    val buffer = CharArray(20000)
                    var size = 0
                    while (size < buffer.size) {
                        val n = reader.read(buffer, size, buffer.size - size)
                        if (n < 0) break
                        size += n
                    }
                    "```file\n" + String(buffer, 0, size) + "\n```"
                }
            }
        } catch (e: Exception) { null }
        picking?.success(text)
        picking = null
    }

    private fun prefs() = getSharedPreferences("overlay", MODE_PRIVATE)

    // Hide the bubble inside the app, float it when the user leaves.
    override fun onStart() {
        super.onStart()
        stopService(Intent(this, OverlayService::class.java))
    }

    override fun onStop() {
        super.onStop()
        if (!isChangingConfigurations && prefs().getBoolean("on", true) && Settings.canDrawOverlays(this)) {
            val service = Intent(this, OverlayService::class.java)
            try {
                if (Build.VERSION.SDK_INT >= 26) startForegroundService(service) else startService(service)
            } catch (e: Exception) { }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "buddy/overlay").setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    prefs().edit().putBoolean("on", true).apply()
                    val allowed = Settings.canDrawOverlays(this)
                    if (!allowed) startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")))
                    result.success(allowed)
                }
                "stop" -> {
                    prefs().edit().putBoolean("on", false).apply()
                    result.success(true)
                }
                "set_alarm" -> result.success(open(Intent(AlarmClock.ACTION_SET_ALARM)
                    .putExtra(AlarmClock.EXTRA_HOUR, call.argument<Int>("hour"))
                    .putExtra(AlarmClock.EXTRA_MINUTES, call.argument<Int>("minute"))
                    .putExtra(AlarmClock.EXTRA_MESSAGE, call.argument<String>("label")),
                    "Alarm request sent to the clock app."))
                "whatsapp_draft" -> result.success(open(Intent(Intent.ACTION_SEND).setType("text/plain")
                    .setPackage("com.whatsapp").putExtra(Intent.EXTRA_TEXT, call.argument<String>("text")),
                    "WhatsApp opened with the draft. The user picks the chat and presses send."))
                "read_screen" -> {
                    result.success(ScreenReader.snapshot.ifEmpty { "No screen captured. Turn on screen reading in the menu, then tap the floating bubble over the screen." })
                    ScreenReader.snapshot = ""
                }
                "music_status" -> {
                    val (kind, what) = MediaWatcher.now(this)
                    result.success(if (kind == "none") "Nothing is playing." else "Playing $kind: $what")
                }
                "media" -> MediaWatcher.now(this).let { result.success(listOf(it.first, it.second)) }
                "take_ask" -> {
                    result.success(intent.getStringExtra("ask"))
                    intent.removeExtra("ask")
                }
                "all_files" -> if (Build.VERSION.SDK_INT >= 30) result.success(open(
                    Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, Uri.parse("package:$packageName")), "Opened"))
                else {
                    requestPermissions(arrayOf("android.permission.WRITE_EXTERNAL_STORAGE"), 8)
                    result.success("Asked")
                }
                "save_download" -> result.success(saveDownload(File(call.argument<String>("path") ?: "")))
                "set_reminder" -> {
                    if (Build.VERSION.SDK_INT >= 33) requestPermissions(arrayOf("android.permission.POST_NOTIFICATIONS"), 6)
                    val minutes = (call.argument<Number>("minutes") ?: 1).toLong().coerceAtLeast(1)
                    val id = System.currentTimeMillis().toInt()
                    val alert = PendingIntent.getBroadcast(this, id,
                        Intent(this, Reminder::class.java).putExtra("text", call.argument<String>("text")), PendingIntent.FLAG_IMMUTABLE)
                    getSystemService(AlarmManager::class.java).setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + minutes * 60000, alert)
                    result.success("Reminder set for about $minutes minutes from now.")
                }
                "files_dir" -> result.success(filesDir.absolutePath)
                "pick_file" -> {
                    picking?.success(null)
                    picking = result
                    startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"), 9)
                }
                "media_settings" -> result.success(open(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS), "Opened"))
                "list_songs" -> result.success(songs())
                "screen_settings" -> result.success(open(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS), "Opened"))
                "storage" -> {
                    requestPermissions(arrayOf(audioPermission()), 7)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun open(intent: Intent, done: String): String = try {
        startActivity(intent); done
    } catch (e: Exception) { "Could not do that: no suitable app." }

    private fun audioPermission() =
        if (Build.VERSION.SDK_INT >= 33) "android.permission.READ_MEDIA_AUDIO"
        else "android.permission.READ_EXTERNAL_STORAGE"

    private fun songs(): String {
        if (checkSelfPermission(audioPermission()) != PackageManager.PERMISSION_GRANTED)
            return "No permission. Ask the user to tap Allow music files in the menu."
        val titles = mutableListOf<String>()
        contentResolver.query(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            arrayOf(MediaStore.Audio.Media.TITLE), null, null, null)?.use {
            while (it.moveToNext() && titles.size < 100) titles.add(it.getString(0) ?: "")
        }
        return titles.joinToString("\n").ifEmpty { "No songs found." }
    }
}
