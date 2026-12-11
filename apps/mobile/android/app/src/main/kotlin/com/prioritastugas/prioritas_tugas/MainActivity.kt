package com.prioritastugas.prioritas_tugas

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "focus_alarm"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "schedule" -> {
                    val endsAtMillis = call.argument<Long>("endsAtMillis")
                    val alarmPath = call.argument<String>("alarmPath")
                    val scheduleExact =
                        call.argument<Boolean>("scheduleExact") ?: false
                    if (endsAtMillis == null) {
                        result.error(
                            "invalid_time",
                            "Waktu selesai sesi fokus tidak tersedia.",
                            null
                        )
                    } else {
                        FocusAlarmScheduler.schedule(
                            applicationContext,
                            endsAtMillis,
                            alarmPath,
                            scheduleExact
                        )
                        result.success(true)
                    }
                }
                "cancel" -> {
                    FocusAlarmScheduler.cancelAll(applicationContext)
                    result.success(true)
                }
                "reset" -> {
                    FocusAlarmScheduler.cancelAll(applicationContext)
                    result.success(true)
                }
                "triggerNow" -> {
                    val alarmPath = call.argument<String>("alarmPath")
                    FocusAlarmScheduler.cancel(applicationContext)
                    FocusAlarmService.triggerNow(
                        applicationContext,
                        alarmPath
                    )
                    result.success(true)
                }
                "getScheduledState" -> {
                    result.success(
                        FocusAlarmScheduler.scheduledState(applicationContext)
                    )
                }
                "isPlaying" -> {
                    result.success(FocusAlarmService.isAlarmActive)
                }
                "consumeStopRequest" -> {
                    result.success(
                        FocusAlarmScheduler.consumeStopRequest(applicationContext)
                    )
                }
                "stop" -> {
                    FocusAlarmService.stopAlarm(applicationContext)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
