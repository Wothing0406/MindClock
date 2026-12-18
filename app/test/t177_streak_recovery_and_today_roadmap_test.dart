import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/core/widgets/mindclock_streak_badge.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/today_screen.dart';

void main() {
  testWidgets(
    'T177: TodayScreen shows 3-step roadmap & Light Day toggle, and StreakFlameBanner renders broken recovery UI',
    (WidgetTester tester) async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceViewModel vm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await vm.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: TodayScreen(
              viewModel: vm,
              onCreateAlarm: () {},
              onEditAlarm: (_) {},
              onOpenTimetableAndProfile: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey<String>('today-3step-roadmap-card')),
        findsOneWidget,
      );
      expect(find.text('Việc hôm nay (3 bước)'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('today-light-day-toggle-btn')),
      );
      await tester.pump();
      expect(find.text('Tắt ngày nhẹ'), findsOneWidget);
      expect(
        find.textContaining('Đang bật Ngày nhẹ 2 phút'),
        findsOneWidget,
      );

      bool usedShield = false;
      bool usedQuest = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: MindClockStreakFlameBanner(
              streakDays: 0,
              bestStreakDays: 6,
              lostStreakDays: 6,
              streakShields: 1,
              onRecoverWithShield: () => usedShield = true,
              onRecoverWithQuest: () => usedQuest = true,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('Chuỗi 6 ngày vừa tắt'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('streak-recover-shield-btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('streak-recover-quest-btn')),
      );
      expect(usedShield, isTrue);
      expect(usedQuest, isTrue);
    },
  );
}
