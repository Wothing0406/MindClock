import '../models/daily_todo_task.dart';

abstract class ScheduleWidgetBridge {
  const ScheduleWidgetBridge();

  bool get isPlatformConnected;

  Future<void> syncWidgetSnapshot(ScheduleWidgetSnapshot snapshot);

  /// Sends a pre-built widget snapshot JSON payload (including extended fields
  /// such as `streakDays` and `masteryLabelVi`) to the native home widget.
  Future<void> syncWidgetSnapshotJson(String snapshotJson) async {}

  /// Reads and clears any one-tap action launched from the Android home widget
  /// (`"open_study"` or `"open_alarms"`). Returns `null` if none is pending.
  Future<String?> getInitialWidgetAction() async => null;

  Future<void> scheduleTaskReminder(DailyTodoTask task);

  Future<void> cancelTaskReminder(String taskId);
}

class UnboundScheduleWidgetBridge extends ScheduleWidgetBridge {
  const UnboundScheduleWidgetBridge();

  @override
  bool get isPlatformConnected => false;

  @override
  Future<void> syncWidgetSnapshot(ScheduleWidgetSnapshot snapshot) async {}

  @override
  Future<void> syncWidgetSnapshotJson(String snapshotJson) async {}

  @override
  Future<String?> getInitialWidgetAction() async => null;

  @override
  Future<void> scheduleTaskReminder(DailyTodoTask task) async {}

  @override
  Future<void> cancelTaskReminder(String taskId) async {}
}
