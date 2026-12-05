import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_cafe_npc_gateway.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/cafe_palette.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_in_game_overlays.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_landscape_game_screen.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_playable_canvas.dart';

void main() {
  final Set<Color> legacyMismatchedColors = <Color>{
    const Color(0xFF1D1510),
    const Color(0xFF231B16),
    const Color(0xFF1C1613),
    const Color(0xFF120F16),
    const Color(0xFF2E2219),
    const Color(0xFF2B2018),
    const Color(0xFF362A20),
    const Color(0xFF1F1A17),
  };

  void assertNoLegacyBrownContainers(WidgetTester tester) {
    for (final Container c in tester.widgetList<Container>(find.byType(Container))) {
      final Color? cColor = c.color;
      if (cColor != null) {
        expect(legacyMismatchedColors.contains(cColor), isFalse,
            reason: 'Container còn dùng màu nâu/tím cũ: $cColor');
      }
      final Decoration? dec = c.decoration;
      if (dec is BoxDecoration && dec.color != null) {
        expect(legacyMismatchedColors.contains(dec.color), isFalse,
            reason: 'BoxDecoration còn dùng màu nâu/tím cũ: ${dec.color}');
      }
    }
    for (final ColoredBox box
        in tester.widgetList<ColoredBox>(find.byType(ColoredBox))) {
      expect(legacyMismatchedColors.contains(box.color), isFalse,
          reason: 'ColoredBox còn dùng màu nâu/tím cũ: ${box.color}');
    }
  }

  testWidgets(
    'T143: Setup sheet & Boss dock dùng bảng màu Midnight Indigo + Notebook Paper dịu mắt và không còn màu nâu cũ',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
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

      assertNoLegacyBrownContainers(tester);
      final Container stageCard = tester.widget<Container>(
        find.byKey(const ValueKey<String>('cafe-playable-stage-card')),
      );
      expect(
        (stageCard.decoration! as BoxDecoration).color,
        CafeStudyPalette.hudSurface,
      );

      // Mở bảng Tạo phòng học -> kiểm tra nền trang giấy #F7F7F2 + giữ >= 48dp
      await tester.tap(find.byKey(const ValueKey<String>('cafe-map-tab-solo-study-room')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('cafe-room-setup-sheet')), findsOneWidget);
      final Material sheetMat = tester.widget<Material>(
        find
            .ancestor(
              of: find.byKey(const ValueKey<String>('cafe-room-setup-sheet')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(sheetMat.color, CafeStudyPalette.studyPaper);
      expect(
        tester.getSize(find.byKey(const ValueKey<String>('cafe-room-dur-25'))).height,
        greaterThanOrEqualTo(48.0),
      );
      await tester.tap(find.byKey(const ValueKey<String>('cafe-room-setup-prep')));
      await tester.pumpAndSettle();

      // Vào Sân Boss -> kiểm tra dock ngoài Midnight Indigo + khung đề Notebook Paper + nút đáp án trắng chữ đậm >= 48dp
      final Finder bossTab = find.byKey(const ValueKey<String>('cafe-map-tab-boss-arena'));
      await tester.ensureVisible(bossTab);
      await tester.tap(bossTab);
      await tester.pumpAndSettle();

      // Đóng modal RPG Boss dialog nếu tự bật để kiểm tra dock inline
      if (find.byKey(const ValueKey<String>('cafe-boss-combat-dock')).evaluate().isEmpty) {
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      }
      assertNoLegacyBrownContainers(tester);

      final Finder dockFinder = find.byKey(const ValueKey<String>('cafe-boss-combat-dock'));
      if (dockFinder.evaluate().isNotEmpty) {
        final Container dockBox = tester.widget<Container>(dockFinder);
        expect(
          (dockBox.decoration! as BoxDecoration).color,
          CafeStudyPalette.hudSurfaceTranslucent,
        );
        expect(
          tester.getSize(find.byKey(const ValueKey<String>('cafe-boss-opt-0'))).height,
          greaterThanOrEqualTo(48.0),
        );
      }
    },
  );

  testWidgets(
    'T143: Dialog Đánh Boss RPG & CafeLandscapeGameScreen đồng bộ Midnight Indigo + Notebook Paper',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const CafeLandscapeGameScreen(
            cafeSettings: CafeGraphicsSettings(reduceMotion: true),
            cafeNpcGateway: DebugFixtureCafeNpcGateway(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final Scaffold landscapeScaffold =
          tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(landscapeScaffold.backgroundColor, CafeStudyPalette.backdropNight);
      assertNoLegacyBrownContainers(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const Scaffold(
            body: CafeRpgBattleAndTeamPvpDialog(
              initialSubjectCode: 'TOAN',
              bossLevel: 1,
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

      await scrollTap(const ValueKey<String>('raid-ready-toggle-btn'));
      await scrollTap(const ValueKey<String>('raid-start-battle-btn'));

      final Container qDock = tester.widget<Container>(
        find.byKey(const ValueKey<String>('raid-bottom-question-dock')),
      );
      expect(
        (qDock.decoration! as BoxDecoration).color,
        CafeStudyPalette.studyPaper,
      );
      assertNoLegacyBrownContainers(tester);
    },
  );
}
