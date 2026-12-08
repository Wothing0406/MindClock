import '../models/daily_todo_task.dart';

abstract class ScheduleWidgetBridge {
  const ScheduleWidgetBridge();

  bool get isPlatformConnected;

  Future<void> syncWidgetSnapshot(ScheduleWidgetSnapshot snapshot);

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
  Future<void> scheduleTaskReminder(DailyTodoTask task) async {}

  @override
  Future<void> cancelTaskReminder(String taskId) async {}
}
