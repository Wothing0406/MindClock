import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/models/daily_todo_task.dart';
import '../../domain/services/schedule_widget_bridge.dart';

class MethodChannelScheduleWidgetBridge extends ScheduleWidgetBridge {
  const MethodChannelScheduleWidgetBridge({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'mindclock/schedule_widget';
  final MethodChannel _channel;

  @override
  bool get isPlatformConnected => true;

  Future<void> _invokeBestEffort(String method, Object arguments) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  @override
  Future<void> syncWidgetSnapshot(ScheduleWidgetSnapshot snapshot) =>
      _invokeBestEffort('syncWidgetSnapshot', <String, dynamic>{
        'snapshotJson': jsonEncode(snapshot.toJson()),
      });

  @override
  Future<void> scheduleTaskReminder(DailyTodoTask task) =>
      _invokeBestEffort('scheduleTaskReminder', task.toJson());

  @override
  Future<void> cancelTaskReminder(String taskId) =>
      _invokeBestEffort('cancelTaskReminder', <String, dynamic>{
        'taskId': taskId,
      });
}
