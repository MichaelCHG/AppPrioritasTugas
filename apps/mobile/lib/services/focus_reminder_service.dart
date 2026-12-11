import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'app_log.dart';

class FocusReminderService {
  FocusReminderService._();

  static final instance = FocusReminderService._();
  static const _channel = MethodChannel('focus_alarm');

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _exactPermissionRequested = false;

  Future<void> initialize() async {
    if (kIsWeb || !Platform.isAndroid || _initialized) return;
    await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _initialized = true;
  }

  Future<void> scheduleCompletion({
    required DateTime endsAt,
    String? alarmPath,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await initialize();
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null && await android.areNotificationsEnabled() != true) {
        await android.requestNotificationsPermission();
      }

      if (!endsAt.isAfter(DateTime.now())) return;

      await _channel.invokeMethod<void>('schedule', <String, Object?>{
        'endsAtMillis': endsAt.millisecondsSinceEpoch,
        'alarmPath': alarmPath,
        'scheduleExact': false,
      });

      if (android == null) return;
      if (await android.canScheduleExactNotifications() == true) {
        await _channel.invokeMethod<void>('schedule', <String, Object?>{
          'endsAtMillis': endsAt.millisecondsSinceEpoch,
          'alarmPath': alarmPath,
          'scheduleExact': true,
        });
      }

      if (await android.canScheduleExactNotifications() != true &&
          !_exactPermissionRequested) {
        _exactPermissionRequested = true;
        await android.requestExactAlarmsPermission();
      }
      if (await android.canScheduleExactNotifications() == true) {
        await _channel.invokeMethod<void>('schedule', <String, Object?>{
          'endsAtMillis': endsAt.millisecondsSinceEpoch,
          'alarmPath': alarmPath,
          'scheduleExact': true,
        });
      }
    } catch (error, stackTrace) {
      logAppError(
        'Failed to schedule focus completion notification',
        error,
        stackTrace,
      );
    }
  }

  Future<void> cancelCompletion() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await initialize();
      await _channel.invokeMethod<void>('cancel');
    } catch (error, stackTrace) {
      logAppError(
        'Failed to cancel focus completion notification',
        error,
        stackTrace,
      );
    }
  }

  Future<Map<String, Object?>?> getScheduledState() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      await initialize();
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        'getScheduledState',
      );
      if (result == null) return null;
      final endsAtMillis = result['endsAtMillis'];
      if (endsAtMillis is! int) return null;
      return <String, Object?>{
        'endsAtMillis': endsAtMillis,
        'alarmPath': result['alarmPath'],
      };
    } catch (error, stackTrace) {
      logAppError('Failed to read scheduled focus alarm', error, stackTrace);
      return null;
    }
  }

  Future<bool> isAlarmPlaying() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      await initialize();
      return await _channel.invokeMethod<bool>('isPlaying') == true;
    } catch (error, stackTrace) {
      logAppError('Failed to read focus alarm state', error, stackTrace);
      return false;
    }
  }

  Future<bool> consumeStopRequest() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      await initialize();
      return await _channel.invokeMethod<bool>('consumeStopRequest') == true;
    } catch (error, stackTrace) {
      logAppError('Failed to read focus alarm stop request', error, stackTrace);
      return false;
    }
  }

  Future<void> triggerAlarmNow(String? alarmPath) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await initialize();
      await _channel.invokeMethod<void>('triggerNow', <String, Object?>{
        'alarmPath': alarmPath,
      });
    } catch (error, stackTrace) {
      logAppError('Failed to trigger native focus alarm', error, stackTrace);
    }
  }

  Future<void> stopAlarm() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await initialize();
      await _channel.invokeMethod<void>('stop');
    } catch (error, stackTrace) {
      logAppError('Failed to stop native focus alarm', error, stackTrace);
    }
  }

  Future<void> resetAlarm() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await initialize();
      await _channel.invokeMethod<void>('reset');
    } catch (error, stackTrace) {
      logAppError('Failed to reset focus alarm', error, stackTrace);
    }
  }
}
