import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/me_guest_screen.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_hub_screen.dart';

void main() {
  group('T099 — Cài đặt âm lượng Quán Cafe 3 bus & Gain logarit', () {
    test('TC-01: CafeGraphicsSettings JSON & effectiveGainFor sử dụng slider^2 và 0 khi mute', () {
      const CafeGraphicsSettings defaults = CafeGraphicsSettings();
      expect(defaults.bgmVolume, 0.65);
      expect(defaults.sfxVolume, 0.80);
      expect(defaults.voiceVolume, 0.85);
      expect(defaults.audioMuted, isFalse);
      expect(defaults.effectiveGainFor('bgm'), closeTo(0.65 * 0.65, 1e-6));
      expect(defaults.effectiveGainFor('sfx'), closeTo(0.80 * 0.80, 1e-6));
      expect(defaults.effectiveGainFor('voice'), closeTo(0.85 * 0.85, 1e-6));

      final CafeGraphicsSettings muted = defaults.copyWith(audioMuted: true);
      expect(muted.effectiveGainFor('bgm'), 0.0);
      expect(muted.effectiveGainFor('sfx'), 0.0);
      expect(muted.effectiveGainFor('voice'), 0.0);

      final CafeGraphicsSettings parsed = CafeGraphicsSettings.fromJson(<String, dynamic>{
        'graphicsQuality': 'high',
        'targetFps': 30,
        'bgmVolume': 0.5,
        'sfxVolume': 0.9,
        'voiceVolume': 0.4,
        'audioMuted': true,
      });
      expect(parsed.bgmVolume, 0.5);
      expect(parsed.sfxVolume, 0.9);
      expect(parsed.voiceVolume, 0.4);
      expect(parsed.audioMuted, isTrue);

      // Tương thích ngược JSON cũ chưa có khóa audio
      final CafeGraphicsSettings legacy = CafeGraphicsSettings.fromJson(<String, dynamic>{
        'graphicsQuality': 'low',
        'targetFps': 60,
      });
      expect(legacy.bgmVolume, 0.65);
      expect(legacy.audioMuted, isFalse);
    });

    testWidgets('TC-02: MeGuestScreen chỉnh preset/slider/mute âm lượng bền vững ở 320dp', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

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
            body: ListenableBuilder(
              listenable: vm,
              builder: (_, __) => MeGuestScreen(
                viewModel: vm,
                onEditProfileAndTimetable: () {},
                onResetGuestData: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // T128+: Cài đặt nằm trong màn Cài đặt mở từ nút me-open-settings-btn
      await tester.tap(find.byKey(const ValueKey<String>('me-open-settings-btn')));
      await tester.pumpAndSettle();
      final Finder gameTabChip = find.byKey(const ValueKey<String>('me-settings-filter-game'));
      if (gameTabChip.evaluate().isNotEmpty) {
        await tester.tap(gameTabChip);
        await tester.pumpAndSettle();
      }

      expect(find.byKey(const ValueKey<String>('me-audio-settings-section')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('me-bgm-volume-slider')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('me-sfx-volume-slider')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('me-voice-volume-slider')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey<String>('me-audio-preset-soft')));
      await tester.tap(find.byKey(const ValueKey<String>('me-audio-preset-soft')));
      await tester.pumpAndSettle();

      expect(vm.cafeSettings.bgmVolume, closeTo(0.45, 0.01));
      expect(vm.cafeSettings.sfxVolume, closeTo(0.55, 0.01));
      expect(vm.cafeSettings.voiceVolume, closeTo(0.70, 0.01));
      expect(vm.cafeSettings.audioMuted, isFalse);

      await tester.ensureVisible(find.byKey(const ValueKey<String>('me-audio-mute-toggle')));
      await tester.tap(find.byKey(const ValueKey<String>('me-audio-mute-toggle')));
      await tester.pumpAndSettle();

      expect(vm.cafeSettings.audioMuted, isTrue);

      // Tải lại VM mới từ store để xác nhận lưu bền vững
      final GuestWorkspaceViewModel reloaded = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await reloaded.initialize();
      expect(reloaded.cafeSettings.audioMuted, isTrue);
      expect(reloaded.cafeSettings.bgmVolume, closeTo(0.45, 0.01));
      expect(tester.takeException(), isNull);
    });

    testWidgets('TC-03: CafeHubScreen bật/tắt nhanh âm Cafe (cafe-quick-mute-toggle) đồng bộ với settings', (WidgetTester tester) async {
      final GuestWorkspaceViewModel vm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: InMemoryKeyValueStore()),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await vm.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: ListenableBuilder(
              listenable: vm,
              builder: (_, __) => CafeHubScreen(
                cafeSettings: vm.cafeSettings,
                onUpdateCafeSettings: vm.saveCafeSettings,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Âm thanh'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('cafe-quick-mute-toggle')));
      await tester.pumpAndSettle();

      expect(vm.cafeSettings.audioMuted, isTrue);
      expect(find.text('Tắt tiếng'), findsOneWidget);
    });
  });
}
