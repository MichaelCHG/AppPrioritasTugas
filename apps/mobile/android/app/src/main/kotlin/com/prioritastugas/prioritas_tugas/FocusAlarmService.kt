package com.prioritastugas.prioritas_tugas

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.pm.ServiceInfo
import android.media.AudioManager
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import java.io.File

class FocusAlarmService : Service() {
    companion object {
        const val ACTION_TRIGGER =
            "com.prioritastugas.prioritas_tugas.TRIGGER_FOCUS_ALARM"
        private const val CHANNEL_ID = "focus_session_completion_v2"
        const val NOTIFICATION_ID = 0x464F4355
        private const val STOP_REQUEST_CODE = 0x464F4356

        @Volatile
        var isAlarmActive = false
            private set
        @Volatile
        private var lastHandledTriggerAtMillis = 0L
        @Volatile
        var isScheduledNotificationActive = false
            private set

        fun stopAlarm(context: Context) {
            isAlarmActive = false
            isScheduledNotificationActive = false
            FocusAlarmScheduler.clearScheduledState(context)
            context.getSystemService(NotificationManager::class.java)
                .cancel(NOTIFICATION_ID)
            context.stopService(Intent(context, FocusAlarmService::class.java))
        }

        fun startScheduled(context: Context, endsAtMillis: Long) {
            if (isScheduledNotificationActive) return
            isScheduledNotificationActive = true
            val intent = Intent(context, FocusAlarmService::class.java)
                .setAction(FocusAlarmScheduler.ACTION_SCHEDULED)
                .putExtra(
                    FocusAlarmScheduler.EXTRA_TRIGGER_AT_MILLIS,
                    endsAtMillis
                )
            try {
                ContextCompat.startForegroundService(context, intent)
            } catch (_: Exception) {
                isScheduledNotificationActive = false
            }
        }

        fun triggerNow(context: Context, alarmPath: String?) {
            val intent = Intent(context, FocusAlarmService::class.java)
                .setAction(ACTION_TRIGGER)
                .putExtra(
                    FocusAlarmScheduler.EXTRA_ALARM_PATH,
                    alarmPath
                )
                .putExtra(
                    FocusAlarmScheduler.EXTRA_TRIGGER_AT_MILLIS,
                    System.currentTimeMillis()
                )
            ContextCompat.startForegroundService(context, intent)
        }

        fun showScheduledNotification(
            context: Context,
            endsAtMillis: Long
        ) {
            createNotificationChannel(context)
            val manager =
                context.getSystemService(NotificationManager::class.java)
            manager.notify(
                NOTIFICATION_ID,
                scheduledNotification(context, endsAtMillis)
            )
        }

        private fun createNotificationChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager =
                context.getSystemService(NotificationManager::class.java)
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Sesi fokus",
                NotificationManager.IMPORTANCE_MAX
            ).apply {
                description = "Notifikasi ketika sesi fokus selesai."
                setSound(null, null)
                enableVibration(true)
            }
            manager.createNotificationChannel(channel)
        }

        private fun scheduledNotification(
            context: Context,
            endsAtMillis: Long
        ): Notification {
            val launchIntent =
                context.packageManager.getLaunchIntentForPackage(context.packageName)
                    ?: Intent(context, MainActivity::class.java)
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
            )
            val stopIntent = Intent(
                context,
                FocusAlarmReceiver::class.java
            ).setAction(FocusAlarmScheduler.ACTION_STOP_FOCUS_ALARM)
            val stopPendingIntent = PendingIntent.getBroadcast(
                context,
                STOP_REQUEST_CODE,
                stopIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
            )
            return NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("Alarm fokus")
                .setContentText(
                    "Alarm fokus • ${durationMinutes(endsAtMillis)} menit"
                )
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setContentIntent(pendingIntent)
                .setFullScreenIntent(pendingIntent, true)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .addAction(
                    R.mipmap.ic_launcher,
                    "Matikan alarm",
                    stopPendingIntent
                )
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .build()
        }

        private fun durationMinutes(endsAtMillis: Long): Long {
            val remaining = endsAtMillis - System.currentTimeMillis()
            return (remaining / 60_000L).coerceAtLeast(1L)
        }
    }

    private var mediaPlayer: MediaPlayer? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var audioFocusRequest: AudioFocusRequest? = null
    private var audioFocusListener: AudioManager.OnAudioFocusChangeListener? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int
    ): Int {
        if (intent?.action == FocusAlarmScheduler.ACTION_SCHEDULED) {
            val endsAtMillis = intent.getLongExtra(
                FocusAlarmScheduler.EXTRA_TRIGGER_AT_MILLIS,
                0L
            )
            if (endsAtMillis > 0L) {
                isScheduledNotificationActive = true
                createNotificationChannel(applicationContext)
                startAlarmForeground(
                    scheduledNotification(applicationContext, endsAtMillis)
                )
            }
            return START_NOT_STICKY
        }

        val triggerAtMillis = intent?.getLongExtra(
            FocusAlarmScheduler.EXTRA_TRIGGER_AT_MILLIS,
            0L
        ) ?: 0L
        if (triggerAtMillis != 0L &&
            triggerAtMillis == lastHandledTriggerAtMillis
        ) {
            return START_NOT_STICKY
        }
        if (triggerAtMillis != 0L) {
            lastHandledTriggerAtMillis = triggerAtMillis
        }
        if (isAlarmActive) {
            return START_NOT_STICKY
        }
        val wasScheduledNotificationActive =
            isScheduledNotificationActive
        isAlarmActive = true
        isScheduledNotificationActive = false
        val powerManager =
            getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = powerManager.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "PrioritasTugas:focus_alarm_service"
        ).apply {
            acquire(10 * 60 * 1000L)
        }
        FocusAlarmScheduler.clearScheduledState(applicationContext)
        if (!wasScheduledNotificationActive) {
            createNotificationChannel(applicationContext)
            startAlarmForeground(
                scheduledNotification(applicationContext, triggerAtMillis)
            )
        }
        val alarmPath = intent?.getStringExtra(
            FocusAlarmScheduler.EXTRA_ALARM_PATH
        )
        playAlarm(alarmPath)
        return START_NOT_STICKY
    }

    private fun startAlarmForeground(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun playAlarm(alarmPath: String?) {
        if (!requestAudioFocus()) {
            finishAlarm()
            return
        }
        val player = MediaPlayer()
        mediaPlayer = player
        player.setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
        player.setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                .build()
        )
        player.setOnCompletionListener {
            finishAlarm()
        }
        player.setOnErrorListener { _, _, _ ->
            player.reset()
            playDefaultAlarm(player)
            true
        }

        try {
            if (alarmPath != null && File(alarmPath).isFile) {
                player.setDataSource(alarmPath)
            } else {
                playDefaultAlarm(player)
                return
            }
            player.prepare()
            player.isLooping = true
            player.start()
        } catch (_: Exception) {
            player.reset()
            playDefaultAlarm(player)
        }
    }

    private fun playDefaultAlarm(player: MediaPlayer) {
        try {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            if (uri == null) {
                finishAlarm()
                return
            }
            player.setDataSource(applicationContext, uri)
            player.prepare()
            player.isLooping = true
            player.start()
        } catch (_: Exception) {
            finishAlarm()
        }
    }

    private fun finishAlarm() {
        abandonAudioFocus()
        mediaPlayer?.release()
        mediaPlayer = null
        isAlarmActive = false
        isScheduledNotificationActive = false
        releaseWakeLock()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    override fun onDestroy() {
        abandonAudioFocus()
        mediaPlayer?.release()
        mediaPlayer = null
        isAlarmActive = false
        isScheduledNotificationActive = false
        releaseWakeLock()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        super.onDestroy()
    }

    private fun releaseWakeLock() {
        wakeLock?.let {
            if (it.isHeld) it.release()
        }
        wakeLock = null
    }

    private fun requestAudioFocus(): Boolean {
        val audioManager =
            getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val listener = AudioManager.OnAudioFocusChangeListener { }
        audioFocusListener = listener
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val attributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                .build()
            val request = AudioFocusRequest.Builder(
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT
            )
                .setAudioAttributes(attributes)
                .setOnAudioFocusChangeListener(listener)
                .build()
            audioFocusRequest = request
            audioManager.requestAudioFocus(request) ==
                AudioManager.AUDIOFOCUS_REQUEST_GRANTED
        } else {
            @Suppress("DEPRECATION")
            audioManager.requestAudioFocus(
                listener,
                AudioManager.STREAM_ALARM,
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT
            ) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
        }
    }

    private fun abandonAudioFocus() {
        val audioManager =
            getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audioFocusRequest?.let {
                audioManager.abandonAudioFocusRequest(it)
            }
            audioFocusRequest = null
        } else {
            audioFocusListener?.let {
                @Suppress("DEPRECATION")
                audioManager.abandonAudioFocus(it)
            }
        }
        audioFocusListener = null
    }
}
