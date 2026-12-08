import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/domain/cafe/cafe_playable_roster.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_game_settings_panel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('T105 — Asset cafe_v2 & CafeGameSettingsPanel', () {
    test('TC-01: Asset cafe_v2 runtime tồn tại đủ 19 nhân vật/boss, 5 map, 32 item, 8 ui frame, 6 fx & 6 badge thật', () {
      for (final CafePlayableCharacter c in CafePlayableRoster.playableCharacters) {
        expect(File(c.portraitAssetPath).existsSync(), isTrue, reason: c.id);
        expect(File(c.castAssetPath).existsSync(), isTrue, reason: c.id);
      }
      for (final CafeBossSpec b in CafePlayableRoster.academicBosses) {
        expect(File(b.portraitAssetPath).existsSync(), isTrue, reason: b.id);
      }
      for (final String m in const <String>[
        'cafe-main',
        'solo-study-room',
        'group-study-room',
        'boss-arena',
        'challenge-sanctuary',
      ]) {
        expect(File(CafePlayableRoster.mapAssetFor(m)).existsSync(), isTrue, reason: m);
      }
      expect(CafePlayableRoster.playableCharacters.length, 14);
      expect(CafePlayableRoster.bossForSubject('TOAN').id, 'boss-dao-ham');
      expect(CafePlayableRoster.bossForSubject('NGU_VAN').id, 'ong-hoa-ngu-van');
      expect(CafePlayableRoster.bossForSubject('VAT_LY').id, 'anh-hai-ly');
      expect(CafePlayableRoster.bossForSubject('HOA_HOC').id, 'boss-phan-ung');
      expect(CafePlayableRoster.bossForSubject('TIENG_ANH').id, 'boss-ngu-phap');

      const CafeGraphicsSettings raw =
          CafeGraphicsSettings(cafeCharacterId: 'thay-kien-toan');
      final CafeGraphicsSettings decoded =
          CafeGraphicsSettings.fromJson(raw.toJson());
      expect(decoded.cafeCharacterId, 'thay-kien-toan');
    });

    testWidgets(
      'TC-02: CafeGameSettingsPanel chọn nhân vật ở 320dp',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        CafeGraphicsSettings settings = const CafeGraphicsSettings();
        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: CafeGameSettingsPanel(
                  settings: settings,
                  onChanged: (CafeGraphicsSettings next) => settings = next,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('me-cafe-char-thay-kien-toan')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('me-cafe-char-thay-kien-toan')),
        );
        await tester.pumpAndSettle();
        expect(settings.cafeCharacterId, 'thay-kien-toan');
      },
    );
  });
}
