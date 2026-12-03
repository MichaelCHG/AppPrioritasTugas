import 'package:flutter_test/flutter_test.dart';
import 'package:prioritas_tugas/services/task_reminder_service.dart';

void main() {
  group('TaskReminderService.reminderTime', () {
    final now = DateTime(2026, 12, 3, 10);

    test('schedules a reminder one hour before a future deadline', () {
      final deadline = now.add(const Duration(hours: 3));

      expect(
        TaskReminderService.reminderTime(deadline, now),
        now.add(const Duration(hours: 2)),
      );
    });

    test('does not backdate reminders unless explicitly requested', () {
      final deadline = now.add(const Duration(minutes: 30));

      expect(TaskReminderService.reminderTime(deadline, now), isNull);
      expect(
        TaskReminderService.reminderTime(
          deadline,
          now,
          notifyImmediatelyIfDueSoon: true,
        ),
        now.add(const Duration(seconds: 5)),
      );
    });

    test('does not schedule reminders for deadlines that have passed', () {
      expect(
        TaskReminderService.reminderTime(
          now.subtract(const Duration(seconds: 1)),
          now,
          notifyImmediatelyIfDueSoon: true,
        ),
        isNull,
      );
    });
  });
}
