import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/models/cafe_pact_quest_models.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/today_screen.dart';

void main() {
  testWidgets(
    'T147: Mua Decor Phòng Solo + Thẻ Bảo Lưu Chuỗi (45 Xu) lưu bền & TodayScreen hiện Ngọn Lửa Chuỗi',
    (WidgetTester tester) async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceViewModel vm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await vm.initialize();

      // Nạp 60 Xu để test mua cả Decor lẫn Khiên Chuỗi (20 + 60 = 80 Xu)
      await vm.recordPactOutcome(
        mode: CafePactMode.deep60,
        rewardCoins: 60,
        reasonVi: 'Thưởng test T147',
        nextEmotion: CafeCharacterEmotion.proud,
      );
      expect(vm.cafeEconomy.cafeCoins, greaterThanOrEqualTo(80));

      // 1. Mua & trang bị Decor Phòng Solo -> lưu bền qua JSON serialization
      final String? decorErr = await vm.buyOrToggleDecorWithCoins(
        decorId: 'den_am_sunset',
        itemNameVi: 'Đèn Hoàng Hôn Ấm',
        cost: 25,
      );
      expect(decorErr, isNull);
      expect(vm.cafeEconomy.ownedDecorIds, contains('den_am_sunset'));
      expect(vm.cafeEconomy.equippedDecorIds, contains('den_am_sunset'));

      final CafeEconomyState roundTrip =
          CafeEconomyState.fromJson(vm.cafeEconomy.toJson());
      expect(roundTrip.ownedDecorIds, contains('den_am_sunset'));
      expect(roundTrip.equippedDecorIds, contains('den_am_sunset'));

      // 2. Mua Thẻ Bảo Lưu Chuỗi (45 Xu)
      final String? shieldErr = await vm.buyStreakShieldWithCoins();
      expect(shieldErr, isNull);
      expect(vm.cafeEconomy.streakShields, 1);

      // 3. TodayScreen hiển thị Banner Ngọn Lửa Chuỗi + Khiên Chuỗi + nút mua Khiên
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
        find.byKey(const ValueKey<String>('today-header-streak-pill')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('today-buy-streak-shield')),
        findsOneWidget,
      );
      expect(find.textContaining('Khiên: 1'), findsOneWidget);
    },
  );
}
