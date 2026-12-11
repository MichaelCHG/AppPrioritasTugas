package com.prioritastugas.prioritas_tugas

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.PowerManager
import androidx.core.content.ContextCompat
import java.io.File

class FocusAlarmReceiver : BroadcastReceiver() {
    companion object {
        @Volatile
        private var fallbackPlayer: MediaPlayer? = null
        @Volatile
        private var fallbackWakeLock: PowerManager.WakeLock? = null
        @Volatile
        private var fallbackPendingResult: PendingResult? = null
        @Volatile
        private var fallbackAudioFocusRequest: AudioFocusRequest? = null
        @Volatile
        private var lastHandledTriggerAtMillis = 0L

        fun stopFallback(context: Context) {
            fallbackPlayer?.release()
            fallbackPlayer = null
            fallbackWakeLock?.let {
                if (it.isHeld) it.release()
            }
            fallbackWakeLock = null
            fallbackPendingResult?.finish()
            fallbackPendingResult = null
            FocusAlarmScheduler.clearScheduledState(context)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == FocusAlarmScheduler.ACTION_STOP_FOCUS_ALARM) {
            stopFallback(context)
            FocusAlarmScheduler.cancelAll(context)
            FocusAlarmScheduler.markStopped(context)
            return
        }

        val triggerAtMillis = intent.getLongExtra(
            FocusAlarmScheduler.EXTRA_TRIGGER_AT_MILLIS,
            0L
        )
        if (triggerAtMillis == 0L ||
            triggerAtMillis == lastHandledTriggerAtMillis
        ) {
            return
        }
        lastHandledTriggerAtMillis = triggerAtMillis

        val pendingResult = goAsync()
        val powerManager =
            context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val wakeLock = powerManager.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "PrioritasTugas:focus_alarm_receiver"
        ).apply {
            acquire(30_000L)
        }
        val serviceIntent = Intent(context, FocusAlarmService::class.java)
            .setAction(FocusAlarmService.ACTION_TRIGGER)
            .putExtra(
                FocusAlarmScheduler.EXTRA_ALARM_PATH,
                intent.getStringExtra(FocusAlarmScheduler.EXTRA_ALARM_PATH)
            )
            .putExtra(
                FocusAlarmScheduler.EXTRA_TRIGGER_AT_MILLIS,
                triggerAtMillis
            )
        try {
            ContextCompat.startForegroundService(context, serviceIntent)
            if (wakeLock.isHeld) wakeLock.release()
            pendingResult.finish()
        } catch (_: Exception) {
            playFallback(
                context,
                intent.getStringExtra(FocusAlarmScheduler.EXTRA_ALARM_PATH),
                wakeLock,
                pendingResult
            )
        }
    }

    private fun playFallback(
        context: Context,
        alarmPath: String?,
        wakeLock: PowerManager.WakeLock,
        pendingResult: PendingResult
    ) {
        if (!requestFallbackAudioFocus(context)) {
            releaseFallback(context, wakeLock, pendingResult)
            return
        }
        fallbackWakeLock = wakeLock
        fallbackPendingResult = pendingResult
        val player = MediaPlayer()
        fallbackPlayer = player
        player.setWakeMode(context.applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
        player.setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                .build()
        )
        player.setOnCompletionListener {
            releaseFallback(context, wakeLock, pendingResult)
        }
        player.setOnErrorListener { _, _, _ ->
            player.reset()
            playDefaultFallback(context, player, wakeLock, pendingResult)
            true
        }

        try {
            if (alarmPath != null && File(alarmPath).isFile) {
                player.setDataSource(alarmPath)
            } else {
                playDefaultFallback(context, player, wakeLock, pendingResult)
                return
            }
            player.prepare()
            player.isLooping = true
            player.start()
        } catch (_: Exception) {
            player.reset()
            playDefaultFallback(context, player, wakeLock, pendingResult)
        }
    }

    private fun playDefaultFallback(
        context: Context,
        player: MediaPlayer,
        wakeLock: PowerManager.WakeLock,
        pendingResult: PendingResult
    ) {
        try {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            if (uri == null) {
                releaseFallback(context, wakeLock, pendingResult)
                return
            }
            player.setDataSource(context.applicationContext, uri)
            player.prepare()
            player.isLooping = true
            player.start()
        } catch (_: Exception) {
            releaseFallback(context, wakeLock, pendingResult)
        }
    }

    private fun releaseFallback(
        context: Context,
        wakeLock: PowerManager.WakeLock,
        pendingResult: PendingResult
    ) {
        fallbackPlayer?.release()
        fallbackPlayer = null
        fallbackWakeLock = null
        fallbackPendingResult = null
        FocusAlarmScheduler.clearScheduledState(context)
        abandonFallbackAudioFocus(context)
        if (wakeLock.isHeld) wakeLock.release()
        pendingResult.finish()
    }

    private fun requestFallbackAudioFocus(context: Context): Boolean {
        val audioManager =
            context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()
        val request = AudioFocusRequest.Builder(
            AudioManager.AUDIOFOCUS_GAIN_TRANSIENT
        )
            .setAudioAttributes(attributes)
            .setOnAudioFocusChangeListener { }
            .build()
        fallbackAudioFocusRequest = request
        return audioManager.requestAudioFocus(request) ==
            AudioManager.AUDIOFOCUS_REQUEST_GRANTED
    }

    private fun abandonFallbackAudioFocus(context: Context) {
        val request = fallbackAudioFocusRequest ?: return
        val audioManager =
            context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        audioManager.abandonAudioFocusRequest(request)
        fallbackAudioFocusRequest = null
    }
}
