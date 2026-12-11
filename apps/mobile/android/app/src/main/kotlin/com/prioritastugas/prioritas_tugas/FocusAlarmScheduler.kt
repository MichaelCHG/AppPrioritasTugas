package com.prioritastugas.prioritas_tugas

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

object FocusAlarmScheduler {
    const val ACTION_FOCUS_ALARM =
        "com.prioritastugas.prioritas_tugas.FOCUS_ALARM"
    const val ACTION_STOP_FOCUS_ALARM =
        "com.prioritastugas.prioritas_tugas.STOP_FOCUS_ALARM"
    const val ACTION_SCHEDULED =
        "com.prioritastugas.prioritas_tugas.SCHEDULED"
    const val EXTRA_ALARM_PATH = "alarm_path"
    const val EXTRA_TRIGGER_AT_MILLIS = "trigger_at_millis"
    private const val REQUEST_CODE = 0x464F4355
    private const val EXACT_REQUEST_CODE = 0x464F4358
    private const val CLOCK_SHOW_REQUEST_CODE = 0x464F4357
    private const val PREFS_NAME = "focus_alarm_state"
    private const val KEY_END_MILLIS = "end_millis"
    private const val KEY_ALARM_PATH = "alarm_path"
    private const val KEY_ACTIVE = "active"
    private const val KEY_STOP_REQUEST = "stop_request"

    fun schedule(
        context: Context,
        endsAtMillis: Long,
        alarmPath: String?,
        scheduleExact: Boolean
    ) {
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val triggerAtMillis = endsAtMillis.coerceAtLeast(System.currentTimeMillis())
        val operation = alarmOperation(context, alarmPath, triggerAtMillis)
        val exactOperation = exactOperation(
            context,
            alarmPath,
            triggerAtMillis
        )
        val clockShowIntent = clockShowIntent(context)
        saveScheduledState(context, triggerAtMillis, alarmPath)

        try {
            alarmManager.cancel(operation)
            alarmManager.cancel(exactOperation)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                alarmManager.setAlarmClock(
                    AlarmManager.AlarmClockInfo(
                        triggerAtMillis,
                        clockShowIntent
                    ),
                    operation
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    operation
                )
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    operation
                )
            }
            if (!scheduleExact) {
                FocusAlarmService.startScheduled(context, triggerAtMillis)
            }
            if (scheduleExact) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    exactOperation
                )
            }
        } catch (_: SecurityException) {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAtMillis,
                operation
            )
        }
    }

    fun cancel(context: Context) {
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.cancel(alarmOperation(context, null, 0L))
        alarmManager.cancel(exactOperation(context, null, 0L))
        clearScheduledState(context)
    }

    fun cancelAll(context: Context) {
        cancel(context)
        FocusAlarmService.stopAlarm(context)
    }

    fun markStopped(context: Context) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_STOP_REQUEST, true)
            .apply()
    }

    fun consumeStopRequest(context: Context): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val stopRequested = prefs.getBoolean(KEY_STOP_REQUEST, false)
        if (stopRequested) {
            prefs.edit().remove(KEY_STOP_REQUEST).apply()
        }
        return stopRequested
    }

    fun scheduledState(context: Context): Map<String, Any?>? {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(KEY_ACTIVE, false)) return null
        val endsAtMillis = prefs.getLong(KEY_END_MILLIS, 0L)
        if (endsAtMillis <= 0L) return null
        return mapOf(
            "endsAtMillis" to endsAtMillis,
            "alarmPath" to prefs.getString(KEY_ALARM_PATH, null)
        )
    }

    fun clearScheduledState(context: Context) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .clear()
            .apply()
    }

    private fun saveScheduledState(
        context: Context,
        endsAtMillis: Long,
        alarmPath: String?
    ) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_ACTIVE, true)
            .putLong(KEY_END_MILLIS, endsAtMillis)
            .putString(KEY_ALARM_PATH, alarmPath)
            .apply()
    }

    private fun alarmOperation(
        context: Context,
        alarmPath: String?,
        triggerAtMillis: Long
    ): PendingIntent {
        val intent = Intent(context, FocusAlarmReceiver::class.java)
            .setAction(ACTION_FOCUS_ALARM)
            .putExtra(EXTRA_ALARM_PATH, alarmPath)
            .putExtra(EXTRA_TRIGGER_AT_MILLIS, triggerAtMillis)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(
            context,
            REQUEST_CODE,
            intent,
            flags
        )
    }

    private fun exactOperation(
        context: Context,
        alarmPath: String?,
        triggerAtMillis: Long
    ): PendingIntent {
        val intent = Intent(context, FocusAlarmService::class.java)
            .setAction(FocusAlarmService.ACTION_TRIGGER)
            .putExtra(EXTRA_ALARM_PATH, alarmPath)
            .putExtra(EXTRA_TRIGGER_AT_MILLIS, triggerAtMillis)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            PendingIntent.FLAG_IMMUTABLE
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            PendingIntent.getForegroundService(
                context,
                EXACT_REQUEST_CODE,
                intent,
                flags
            )
        } else {
            PendingIntent.getService(
                context,
                EXACT_REQUEST_CODE,
                intent,
                flags
            )
        }
    }

    private fun clockShowIntent(context: Context): PendingIntent {
        val launchIntent =
            context.packageManager.getLaunchIntentForPackage(context.packageName)
                ?: Intent(context, MainActivity::class.java)
        launchIntent.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
        return PendingIntent.getActivity(
            context,
            CLOCK_SHOW_REQUEST_CODE,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}
