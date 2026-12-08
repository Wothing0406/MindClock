import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/today_screen.dart';

void main() {
  testWidgets(
      'T161: Lịch hẹn giờ học hiển thị rõ ràng và tự lập lịch chuông báo thức thật (isExtraChallenge) cả khi đặt nhanh lẫn khi thêm từ Lịch tuần',
      (WidgetTester tester) async {
    final GuestWorkspaceViewModel gvm = GuestWorkspaceViewModel(
      repository: GuestWorkspaceRepository(store: InMemoryKeyValueStore()),
      alarmScheduler: const UnboundAlarmSchedulerService(),
    );
    await gvm.initialize();
    await gvm.completeOnboardingAsLater(alarmOnly: false);
    await gvm.saveAlarm(
      const AlarmConfig(
        id: 'primary_morning',
        hour: 5,
        minute: 45,
        repeatWeekdays: <int>[1, 2, 3, 4, 5, 6],
        enabled: true,
        mode: AlarmMode.challenge,
        isExtraChallenge: false,
        label: 'Báo thức Sáng Chính',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: MindClockTheme.buildThemeData(),
        home: Scaffold(
          body: TodayScreen(
            viewModel: gvm,
            onCreateAlarm: () {},
            onEditAlarm: (_) {},
            onOpenTimetableAndProfile: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    // 1. Thấy rõ thẻ "Lịch hẹn giờ học" và nút "+ Đặt hẹn học"
    expect(find.text('Lịch hẹn giờ học'), findsOneWidget);
    expect(find.text('+ Đặt hẹn học'), findsOneWidget);

    // 2. Gõ nhanh "19:30 Học thêm Lý" vào Lịch tuần -> tự động tạo báo thức thật reo đúng 19:30 môn Vật lí
    final Finder quickInput =
        find.byKey(const ValueKey<String>('schedule-quick-input'));
    await tester.ensureVisible(quickInput);
    await tester.enterText(quickInput, '19:30 Học thêm Lý');
    await tester.tap(find.byKey(const ValueKey<String>('schedule-quick-add-btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final List<AlarmConfig> extraAlarms = gvm.alarms
        .where((AlarmConfig a) => a.id.startsWith('sched_ring_'))
        .toList();
    expect(extraAlarms.length, 1);
    expect(extraAlarms.first.hour, 19);
    expect(extraAlarms.first.minute, 30);
    expect(extraAlarms.first.enabled, isTrue);
    expect(extraAlarms.first.mode, AlarmMode.challenge);
    expect(extraAlarms.first.isExtraChallenge, isTrue);
    expect(extraAlarms.first.subjectCode, 'VAT_LY');
    expect(find.text('Đang bật chuông'), findsWidgets);

    // Không ghi đè Báo thức Sáng Chính 05:45
    final AlarmConfig? primary = gvm.alarmById('primary_morning');
    expect(primary, isNotNull);
    expect(primary!.hour, 5);
    expect(primary.minute, 45);
    expect(primary.isExtraChallenge, isFalse);

    // 3. Chạm nút chuông trên dòng Lịch tuần để tắt chuông
    final Finder bellBtn = find.byKey(
      ValueKey<String>(
        'timeline-bell-${extraAlarms.first.id.replaceFirst("sched_ring_", "")}',
      ),
    );
    await tester.ensureVisible(bellBtn);
    await tester.tap(bellBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(gvm.alarmById(extraAlarms.first.id)!.enabled, isFalse);
  });
}
