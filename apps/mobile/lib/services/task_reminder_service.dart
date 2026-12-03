import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import '../models/tugas.dart';
import 'app_log.dart';

class TaskReminderService {
  TaskReminderService._();

  static final instance = TaskReminderService._();
  static const _channelId = 'task_deadline_reminders';
  static const _channelName = 'Pengingat deadline tugas';

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (kIsWeb || !Platform.isAndroid || _initialized) return;
    timezone_data.initializeTimeZones();
    await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _initialized = true;
  }

  Future<void> scheduleTask(
    Tugas task, {
    bool requestPermission = false,
  }) async {
    if (kIsWeb || !Platform.isAndroid || task.id == null) return;
    try {
      await initialize();
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return;
      final id = notificationId(task.id!);
      await _notifications.cancel(id: id);
      if (requestPermission) {
        await android.requestNotificationsPermission();
      }
      if (await android.areNotificationsEnabled() != true) return;

      final now = DateTime.now();
      final reminderAt = reminderTime(
        task.deadline,
        now,
        notifyImmediatelyIfDueSoon: requestPermission,
      );
      if (reminderAt == null || task.status == StatusTugas.selesai) {
        await cancelTask(task);
        return;
      }
      final dueSoon = task.deadline.difference(now) <= const Duration(hours: 1);
      await _notifications.zonedSchedule(
        id: id,
        title: 'Pengingat deadline',
        body: dueSoon
            ? 'Tugas "${task.nama}" akan segera jatuh tempo.'
            : 'Tugas "${task.nama}" deadline 1 jam lagi.',
        scheduledDate: timezone.TZDateTime.from(
          reminderAt.toUtc(),
          timezone.UTC,
        ),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'Pengingat satu jam sebelum deadline tugas.',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: task.id,
      );
    } catch (error, stackTrace) {
      logAppError(
        'Failed to schedule task deadline reminder',
        error,
        stackTrace,
      );
    }
  }

  Future<void> cancelTask(Tugas task) async {
    if (kIsWeb || !Platform.isAndroid || task.id == null) return;
    try {
      await initialize();
      await _notifications.cancel(id: notificationId(task.id!));
    } catch (error, stackTrace) {
      logAppError('Failed to cancel task deadline reminder', error, stackTrace);
    }
  }

  static DateTime? reminderTime(
    DateTime deadline,
    DateTime now, {
    bool notifyImmediatelyIfDueSoon = false,
  }) {
    if (!deadline.isAfter(now)) return null;
    final reminderAt = deadline.subtract(const Duration(hours: 1));
    if (reminderAt.isAfter(now)) return reminderAt;
    if (!notifyImmediatelyIfDueSoon) return null;
    return now.add(const Duration(seconds: 5));
  }

  static int notificationId(String taskId) {
    var hash = 0x811c9dc5;
    for (final codeUnit in taskId.codeUnits) {
      hash = ((hash ^ codeUnit) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}
