import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_cafe_npc_gateway.dart';
import 'package:mindclock_app/domain/cafe/cafe_map_spec.dart';
import 'package:mindclock_app/domain/cafe/cafe_movement_engine.dart';
import 'package:mindclock_app/domain/models/cafe_npc_models.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/domain/services/media_picker_gateway.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_npc_dialogue_sheet.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_playable_canvas.dart';

class _FakeMediaPickerGateway implements MediaPickerGateway {
  @override
  Future<MediaPickResult> pickAvatarImage() async {
    return const MediaPickResult(
      picked: true,
      localPath: '/tmp/de_bai_toan_11.jpg',
      displayName: 'de_bai_toan_11.jpg',
    );
  }

  @override
  Future<MediaPickResult> pickAlarmAudio() async =>
      const MediaPickResult.cancelled();

  @override
  Future<bool> previewAudio({
    required String soundOption,
    String? customSoundPath,
    bool loop = false,
  }) async =>
      false;

  @override
  Future<void> stopAudioPreview() async {}
}

void main() {
  group('T101 — Logic di chuyển Tap-to-Walk/Talk, Hỏi ảnh & Tính cách 14 NPC', () {
    test('TC-01a: CafeMovementEngine.findNpcNearPoint & stepTowards di chuyển tới NPC có chống cấn', () {
      const CafeMovementEngine engine = CafeMovementEngine();
      const CafeMapSpec map = CafeMapsCatalog.cafeMain;

      // Chạm trúng Minh Barista (176, 238) với sai số +-10px
      final CafeNpcActor? hit = engine.findNpcNearPoint(180, 240, map);
      expect(hit, isNotNull);
      expect(hit!.npcId, 'minh-barista');

      // Spawn ở (112, 300) bước dần hướng về (176, 238) bằng stepTowards
      CafeActorState actor = const CafeActorState(x: 112, y: 300);
      CafeMoveOutcome lastOutcome = CafeMoveOutcome(nextState: actor);
      for (int i = 0; i < 18; i++) {
        lastOutcome = engine.stepTowards(
          current: actor,
          targetX: hit.x,
          targetY: hit.y,
          dtSeconds: 0.08,
          map: map,
        );
        actor = lastOutcome.nextState;
        if (lastOutcome.nearbyNpc?.npcId == hit.npcId) break;
      }

      expect(lastOutcome.nearbyNpc?.npcId, 'minh-barista');
      expect(lastOutcome.nearbyInteraction?.id, 'barista-counter-1.order');
    });

    testWidgets('TC-01b & TC-02: Tap trực tiếp vào NPC trên bản đồ tự bước tới & mở thoại + hiện nút tương tác vùng', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      CafeInteractionZone? triggeredZone;
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CafePlayableStageCard(
                cafeSettings: const CafeGraphicsSettings(),
                npcGateway: const DebugFixtureCafeNpcGateway(),
                mediaPickerGateway: _FakeMediaPickerGateway(),
                gradeLevel: 'Lớp 11',
                onInteractZone: (CafeInteractionZone z) => triggeredZone = z,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Quy đổi tọa độ canvas của Minh Barista (176 / 640, 238 / 368)
      final Finder stageFinder =
          find.byKey(const ValueKey<String>('cafe-stage-gesture'));
      final Rect rect = tester.getRect(stageFinder);
      final Offset tapPos = Offset(
        rect.left + rect.width * (176 / 640),
        rect.top + rect.height * (238 / 368),
      );

      await tester.tapAt(tapPos);
      // Bơm một số tick để Auto-walk bước tới Minh Barista và tự mở thoại
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 70));
      }
      await tester.pumpAndSettle();

      expect(find.byType(CafeNpcDialogueDialog), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('cafe-npc-persona-card')),
          findsOneWidget);

      // Đóng dialog và kiểm tra nút tương tác khu vực Quầy Barista
      await tester.tap(find.byKey(const ValueKey<String>('cafe-npc-close')));
      await tester.pumpAndSettle();

      final Finder zoneBtn =
          find.byKey(const ValueKey<String>('cafe-interact-zone-button'));
      expect(zoneBtn, findsOneWidget);
      await tester.ensureVisible(zoneBtn);
      await tester.tap(zoneBtn);
      await tester.pumpAndSettle();
      expect(triggeredZone?.id, 'barista-counter-1.order');
    });

    testWidgets('TC-03: CafeNpcDialogueDialog hiển thị Tính cách Ms. Vy (chị – em) & đính kèm ảnh đề ở 320dp', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final CafeNpcProfile msVy =
          DebugFixtureCafeNpcGateway.findById('ms-vy-anh');

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: CafeNpcDialogueDialog(
              npc: msVy,
              gateway: const DebugFixtureCafeNpcGateway(),
              mediaPickerGateway: _FakeMediaPickerGateway(),
              gradeLevel: 'Lớp 12',
              isAuthenticated: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('chị – em'), findsWidgets);

      // Đính kèm ảnh đề
      await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-npc-attach-photo')));
      await tester.tap(
          find.byKey(const ValueKey<String>('cafe-npc-attach-photo')));
      await tester.pumpAndSettle();
      expect(find.textContaining('de_bai_toan_11.jpg'), findsOneWidget);

      // Gửi câu hỏi không cần gõ lại (lấy từ ảnh đính kèm)
      await tester.tap(find.byKey(const ValueKey<String>('cafe-npc-send-button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Step by step nha em'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    test('TC-04: Toàn bộ 14/14 NPC offline fallback có phản hồi khác biệt rõ & chuẩn xưng hô', () async {
      const DebugFixtureCafeNpcGateway gw = DebugFixtureCafeNpcGateway();
      final List<CafeNpcProfile> npcs = await gw.listNpcs();
      expect(npcs.length, 14);

      final Set<String> replies = <String>{};
      for (final CafeNpcProfile npc in npcs) {
        final CafeNpcAskResult res = await gw.askNpc(
          npcId: npc.npcId,
          questionText: 'Kiểm tra bước làm câu này giúp em với',
          gradeLevel: 'Lớp 11',
        );
        expect(res.replyTextVi.trim(), isNotEmpty);
        expect(res.followUpHintVi.trim(), isNotEmpty);
        for (final String line in res.vietsubLines) {
          expect(line.length, lessThanOrEqualTo(46));
        }
        replies.add(res.replyTextVi);
      }
      // Mọi NPC phải có lời thoại riêng, không 2 NPC nào rơi chung 1 câu mẫu giống hệt
      expect(replies.length, 14);

      // Xác minh xưng hô Ms. Vy đã thống nhất "chị – em" & từng chuyên gia đúng đặc trưng
      final CafeNpcAskResult vyCheck = await gw.askNpc(
        npcId: 'ms-vy-anh',
        questionText: 'Kiểm tra thì câu này đúng chưa?',
        gradeLevel: 'Lớp 12',
      );
      expect(vyCheck.replyTextVi.toLowerCase(), contains('chị'));

      final CafeNpcAskResult trangFormula = await gw.askNpc(
        npcId: 'chi-trang-hoa',
        questionText: 'Mẹo giải nhanh bài este này?',
        gradeLevel: 'Lớp 12',
      );
      expect(trangFormula.replyTextVi.toLowerCase(), contains('bảo toàn'));

      final CafeNpcAskResult haiSi = await gw.askNpc(
        npcId: 'anh-hai-ly',
        questionText: 'Kiểm tra kết quả con lắc lò xo đúng chưa?',
        gradeLevel: 'Lớp 11',
      );
      expect(haiSi.replyTextVi, contains('SI'));
    });
  });
}
