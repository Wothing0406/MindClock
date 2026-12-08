import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_hub_screen.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/me_guest_screen.dart';

void main() {
  Future<GuestWorkspaceViewModel> createVm() async {
    final InMemoryKeyValueStore store = InMemoryKeyValueStore();
    final GuestWorkspaceViewModel vm = GuestWorkspaceViewModel(
      repository: GuestWorkspaceRepository(store: store),
      alarmScheduler: const UnboundAlarmSchedulerService(),
    );
    await vm.initialize();
    return vm;
  }

  group('T102 — Phân tách Setting App (Báo thức) và Setting Game (Quán Cafe)', () {
    testWidgets('TC-01: MeGuestScreen chia rõ 2 khu App vs Game và lọc độc lập ở 320dp', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final GuestWorkspaceViewModel vm = await createVm();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: MeGuestScreen(
              viewModel: vm,
              onEditProfileAndTimetable: () {},
              onResetGuestData: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tab Tôi không còn nhồi nhét Cài đặt trực tiếp mà có nút mở Menu Cài đặt riêng
      expect(find.byKey(const ValueKey<String>('me-app-settings-section')),
          findsNothing);
      await tester.tap(find.byKey(const ValueKey<String>('me-open-settings-btn')));
      await tester.pumpAndSettle();

      // Trong Menu Cài đặt riêng mặc định hiện cả 2 khu tách biệt
      expect(find.byKey(const ValueKey<String>('me-app-settings-section')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('me-game-settings-section')),
          findsOneWidget);

      // Lọc chỉ xem Setting App & Báo thức -> ẩn phần Game
      await tester.ensureVisible(
          find.byKey(const ValueKey<String>('me-settings-filter-app')));
      await tester.tap(
          find.byKey(const ValueKey<String>('me-settings-filter-app')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('me-app-settings-section')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('me-game-settings-section')),
          findsNothing);

      // Lọc chỉ xem Setting Game Cafe -> ẩn phần App & Báo thức
      await tester.ensureVisible(
          find.byKey(const ValueKey<String>('me-settings-filter-game')));
      await tester.tap(
          find.byKey(const ValueKey<String>('me-settings-filter-game')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('me-app-settings-section')),
          findsNothing);
      expect(find.byKey(const ValueKey<String>('me-game-settings-section')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('me-bgm-volume-slider')),
          findsOneWidget);

      // Quay về Tất cả -> hiện lại đủ cả 2 khu
      await tester.ensureVisible(
          find.byKey(const ValueKey<String>('me-settings-filter-all')));
      await tester.tap(
          find.byKey(const ValueKey<String>('me-settings-filter-all')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('me-app-settings-section')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('me-game-settings-section')),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TC-02 & TC-03: CafeHubScreen mở Sheet Cài đặt riêng Game chỉnh FPS & Mute trực tiếp ở 320dp', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final GuestWorkspaceViewModel vm = await createVm();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: ListenableBuilder(
              listenable: vm,
              builder: (_, __) => CafeHubScreen(
                cafeSettings: vm.cafeSettings,
                workspaceViewModel: vm,
                onUpdateCafeSettings: vm.saveCafeSettings,
                onOpenSettingsTab: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder openGameSheetBtn =
          find.byKey(const ValueKey<String>('cafe-open-game-settings-sheet'));
      await tester.ensureVisible(openGameSheetBtn);
      await tester.tap(openGameSheetBtn);
      await tester.pumpAndSettle();

      // Sheet Setting Game mở ngay tại Quán Cafe, không có phần Setting App/Xóa tài khoản
      expect(find.byKey(const ValueKey<String>('cafe-game-settings-sheet')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('me-app-settings-section')),
          findsNothing);
      expect(find.byKey(const ValueKey<String>('me-bgm-volume-slider')),
          findsOneWidget);

      // Đổi 30 FPS & chọn nhân vật Gia Huy ngay trong sheet Quán Cafe
      await tester.ensureVisible(find.byKey(const ValueKey<String>('me-fps-30')));
      await tester.tap(find.byKey(const ValueKey<String>('me-fps-30')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
          find.byKey(const ValueKey<String>('me-cafe-char-gia-huy')));
      await tester.tap(
          find.byKey(const ValueKey<String>('me-cafe-char-gia-huy')));
      await tester.pumpAndSettle();

      expect(vm.cafeSettings.targetFps, 30);
      expect(vm.cafeSettings.cafeCharacterId, 'gia-huy');

      // Đóng sheet -> badge trên CafeHubScreen phản ánh ngay chế độ Tiết kiệm (30fps nội bộ, không lộ thuật ngữ kỹ thuật FPS)
      await tester.tap(
          find.byKey(const ValueKey<String>('cafe-game-settings-close')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Cài đặt · Tiết kiệm'), findsWidgets);
      expect(find.textContaining('FPS'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TC-04: T126 Giao diện mặc định Sáng ấm (darkThemeEnabled=false) & CafeHubScreen mở Game Ngang Toàn Màn Hình', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final GuestWorkspaceViewModel vm = await createVm();
      expect(vm.cafeSettings.darkThemeEnabled, isFalse);
      await vm.saveCafeSettings(vm.cafeSettings.copyWith(reduceMotion: true));

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: ListenableBuilder(
              listenable: vm,
              builder: (_, __) => CafeHubScreen(
                cafeSettings: vm.cafeSettings,
                workspaceViewModel: vm,
                onUpdateCafeSettings: vm.saveCafeSettings,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('cafe-launch-landscape-btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('cafe-landscape-game-screen')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('cafe-landscape-stage')),
          findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('cafe-exit-landscape-btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('cafe-hub-screen')), findsOneWidget);
    });
  });
}
