package com.example.pocket_buddy

import android.content.ComponentName
import android.content.Context
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.service.notification.NotificationListenerService

/** Needs "Notification access" so Android will share media sessions. Notifications are not read. */
class MediaWatcher : NotificationListenerService() {
    companion object {
        private val videoApps = Regex("youtube$|netflix|vlc|mxtech|video|primevideo|showmax|disney|tiktok|musically|movie")

        /** Returns kind ("music", "video" or "none") and a description. */
        fun now(context: Context): Pair<String, String> {
            try {
                val manager = context.getSystemService(MediaSessionManager::class.java)
                val playing = manager.getActiveSessions(ComponentName(context, MediaWatcher::class.java))
                    .firstOrNull { it.playbackState?.state == PlaybackState.STATE_PLAYING }
                if (playing != null) {
                    val data = playing.metadata
                    val title = data?.getString(MediaMetadata.METADATA_KEY_TITLE) ?: ""
                    val artist = data?.getString(MediaMetadata.METADATA_KEY_ARTIST) ?: ""
                    val kind = if (videoApps.containsMatchIn(playing.packageName)) "video" else "music"
                    return kind to listOf(title, artist).filter { it.isNotEmpty() }.joinToString(" · ")
                }
            } catch (e: SecurityException) { }
            val active = context.getSystemService(AudioManager::class.java).isMusicActive
            return (if (active) "music" else "none") to ""
        }
    }
}
