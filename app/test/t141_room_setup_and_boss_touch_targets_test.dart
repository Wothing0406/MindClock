import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_cafe_npc_gateway.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/cafe_palette.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_in_game_overlays.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_playable_canvas.dart';

void main() {
  testWidgets(
    'T141: Màn hình Tạo phòng học không tràn/cắt chữ ở 320px, bỏ chọn Item Đồng hồ trùng lặp và giữ đúng 3 trường gọn',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: CafePlayableStageCard(
                cafeSettings: CafeGraphicsSettings(reduceMotion: true),
                npcGateway: DebugFixtureCafeNpcGateway(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('cafe-map-tab-solo-study-room')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-map-tab-solo-study-room')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('cafe-room-setup-sheet')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Không còn mục chọn Item Đồng hồ đặt trên bàn hay quick chat rườm rà
      expect(find.textContaining('Chọn Item Đồng hồ'), findsNothing);
      expect(find.byKey(const ValueKey<String>('cafe-clock-choice-pomodoro_rose')), findsNothing);
      expect(find.byKey(const ValueKey<String>('cafe-room-setup-chat-input')), findsNothing);

      // Đủ 3 trường gọn gàng, nhãn bên trái nằm trong margin an toàn (>= 16dp) không bị cắt chữ
      final Finder f1 = find.text('1. Chế độ phòng & Môn học');
      final Finder f2 = find.text('2. Thời lượng (25p / 45p / 60p)');
      final Finder f3 = find.text('3. Mục tiêu buổi học');
      expect(f1, findsOneWidget);
      expect(f2, findsOneWidget);
      expect(f3, findsOneWidget);

      expect(tester.getTopLeft(f1).dx, greaterThanOrEqualTo(18.0));
      expect(tester.getTopLeft(f2).dx, greaterThanOrEqualTo(18.0));
      expect(tester.getTopLeft(f3).dx, greaterThanOrEqualTo(18.0));
      expect(tester.getTopRight(f2).dx, lessThanOrEqualTo(320.0));

      // Các nút chọn thời lượng & nút Bắt đầu đạt tối thiểu 48dp
      for (final int m in const <int>[25, 45, 60]) {
        final Finder durBtn = find.byKey(ValueKey<String>('cafe-room-dur-$m'));
        await tester.ensureVisible(durBtn);
        expect(tester.getSize(durBtn).height, greaterThanOrEqualTo(48.0));
      }
      final Finder startBtn = find.byKey(const ValueKey<String>('cafe-room-setup-start'));
      await tester.ensureVisible(startBtn);
      expect(tester.getSize(startBtn).height, greaterThanOrEqualTo(48.0));
    },
  );

  testWidgets(
    'T141: Sân Đấu Boss trên Canvas có Hào quang + Chuyển động theo từng môn và nút đáp án >= 48dp cách >= 10dp',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: CafePlayableStageCard(
                cafeSettings: CafeGraphicsSettings(reduceMotion: true),
                npcGateway: DebugFixtureCafeNpcGateway(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('cafe-map-tab-boss-arena')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-map-tab-boss-arena')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('stage-boss-aura-TOAN')), findsOneWidget);

      // Kiểm tra 4 nút đáp án A/B/C/D >= 48dp và khoảng cách dọc >= 10dp
      for (int i = 0; i < 4; i++) {
        final Finder opt = find.byKey(ValueKey<String>('cafe-boss-opt-$i'));
        await tester.ensureVisible(opt);
        expect(tester.getSize(opt).height, greaterThanOrEqualTo(48.0));
        if (i > 0) {
          final Rect prevRect = tester.getRect(find.byKey(ValueKey<String>('cafe-boss-opt-${i - 1}')));
          final Rect curRect = tester.getRect(opt);
          expect(curRect.top - prevRect.bottom, greaterThanOrEqualTo(10.0 - 0.1));
        }
      }

      // Đổi môn sang Vật lí -> hào quang Boss đổi sang VAT_LY đặc trưng môn
      final Finder physChip = find.widgetWithText(ChoiceChip, 'Vật lí');
      await tester.ensureVisible(physChip);
      await tester.tap(physChip);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('stage-boss-aura-VAT_LY')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'T141: Hộp thoại Đấu Boss 16-Bit & Đấu Nhóm dùng tone Cafe Gỗ Ấm đồng bộ và nút đáp án >= 48dp cách >= 10dp trên mobile',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const Scaffold(
            body: CafeRpgBattleAndTeamPvpDialog(
              initialSubjectCode: 'HOA_HOC',
              bossLevel: 2,
              fastCritOverride: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Dialog dlg = tester.widget<Dialog>(find.byType(Dialog));
      expect(dlg.backgroundColor, CafeStudyPalette.backdropNight);

      Future<void> scrollTap(Key k) async {
        final Finder f = find.byKey(k);
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      final Finder readyBtn = find.byKey(const ValueKey<String>('raid-ready-toggle-btn'));
      expect(tester.getSize(readyBtn).height, greaterThanOrEqualTo(48.0));
      await scrollTap(const ValueKey<String>('raid-ready-toggle-btn'));
      final Finder startBtn = find.byKey(const ValueKey<String>('raid-start-battle-btn'));
      expect(tester.getSize(startBtn).height, greaterThanOrEqualTo(48.0));
      await scrollTap(const ValueKey<String>('raid-start-battle-btn'));

      expect(find.byKey(const ValueKey<String>('raid-titan-boss-sprite')), findsOneWidget);
      for (int i = 0; i < 4; i++) {
        final Finder opt = find.byKey(ValueKey<String>('raid-answer-option-$i'));
        await tester.ensureVisible(opt);
        expect(tester.getSize(opt).height, greaterThanOrEqualTo(48.0));
        if (i > 0) {
          final Rect prevRect = tester.getRect(find.byKey(ValueKey<String>('raid-answer-option-${i - 1}')));
          final Rect curRect = tester.getRect(opt);
          expect(curRect.top - prevRect.bottom, greaterThanOrEqualTo(10.0 - 0.1));
        }
      }

      await scrollTap(const ValueKey<String>('rpg-tab-team-pvp'));
      await scrollTap(const ValueKey<String>('team-pvp-start-btn'));
      for (int i = 0; i < 4; i++) {
        final Finder opt = find.byKey(ValueKey<String>('team-pvp-option-$i'));
        await tester.ensureVisible(opt);
        expect(tester.getSize(opt).height, greaterThanOrEqualTo(48.0));
        if (i > 0) {
          final Rect prevRect = tester.getRect(find.byKey(ValueKey<String>('team-pvp-option-${i - 1}')));
          final Rect curRect = tester.getRect(opt);
          expect(curRect.top - prevRect.bottom, greaterThanOrEqualTo(10.0 - 0.1));
        }
      }
      expect(tester.takeException(), isNull);
    },
  );
}
