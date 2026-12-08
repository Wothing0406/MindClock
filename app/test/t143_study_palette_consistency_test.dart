import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/cafe_palette.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_landscape_game_screen.dart';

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

  testWidgets(
    'T143: CafeLandscapeGameScreen đồng bộ Midnight Indigo và không còn màu nâu cũ',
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
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final Scaffold landscapeScaffold =
          tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(landscapeScaffold.backgroundColor, CafeStudyPalette.backdropNight);
      for (final Container c
          in tester.widgetList<Container>(find.byType(Container))) {
        if (c.color != null) {
          expect(legacyMismatchedColors.contains(c.color), isFalse);
        }
        final Decoration? dec = c.decoration;
        if (dec is BoxDecoration && dec.color != null) {
          expect(legacyMismatchedColors.contains(dec.color), isFalse);
        }
      }
    },
  );
}
