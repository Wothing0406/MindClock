import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_cafe_npc_gateway.dart';
import 'package:mindclock_app/domain/cafe/cafe_map_spec.dart';
import 'package:mindclock_app/domain/cafe/cafe_movement_engine.dart';
import 'package:mindclock_app/domain/models/cafe_npc_models.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/domain/services/cafe_npc_gateway.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_hub_screen.dart';

class _RecordingCafeNpcGateway implements CafeNpcGateway {
  final List<Map<String, dynamic>> calls = <Map<String, dynamic>>[];

  @override
  Future<List<CafeNpcProfile>> listNpcs() async =>
      DebugFixtureCafeNpcGateway.catalog;

  @override
  Future<CafeNpcAskResult> askNpc({
    required String npcId,
    required String questionText,
    String? gradeLevel,
    List<CafeNpcTurn> recentTurns = const <CafeNpcTurn>[],
    String? imageBase64,
  }) async {
    calls.add(<String, dynamic>{
      'npcId': npcId,
      'questionText': questionText,
      'gradeLevel': gradeLevel,
      'recentTurnsCount': recentTurns.length,
    });
    return CafeNpcAskResult(
      npcId: npcId,
      npcName: 'Anh Khoa IT',
      subjectCode: 'TIN_HOC',
      replyTextVi:
          'Anh check thấy mảng đã sắp xếp làm Quicksort bị O(n^2) đấy, thử đổi pivot ngẫu nhiên nhé.',
      vietsubLines: const <String>[
        'Mảng đã sort khiến Quicksort rơi về O(n^2).',
        'Thử chọn pivot ngẫu nhiên hoặc median-of-3.',
      ],
      followUpHintVi: 'Bạn muốn test thử kích thước mảng N=10^5 không?',
      expression: 'alert',
      gesture: 'type_fast',
      modelVersion: 'gemini-2.5-flash',
      isFallback: false,
    );
  }
}

void main() {
  group('T097 TC-03 — Logic va chạm & chống cấn góc Cafe 2D', () {
    const CafeMovementEngine engine = CafeMovementEngine();
    const CafeMapSpec mainMap = CafeMapsCatalog.cafeMain;

    test('chặn quầy Minh Barista & báo đúng blockedByIds/blockedByLabels', () {
      CafeActorState state = const CafeActorState(x: 112, y: 264, facing: 'north');
      CafeMoveOutcome outcome = const CafeMoveOutcome(nextState: CafeActorState(x: 112, y: 264));
      for (int i = 0; i < 4; i++) {
        outcome = engine.step(
          current: state,
          inputX: 0,
          inputY: -1,
          dtSeconds: 0.1,
          map: mainMap,
        );
        state = outcome.nextState;
      }

      expect(outcome.isBlocked, isTrue);
      expect(outcome.blockedByIds, contains('barista-counter-1'));
      expect(outcome.blockedByLabels, contains('Quầy Minh Barista'));
      expect(state.y, greaterThanOrEqualTo(252 + mainMap.actorRadius * mainMap.ySquash));
    });

    test('đi chéo đụng tường Bắc vẫn trượt mượt dọc theo trục X (slidAlongWall)', () {
      const CafeActorState start = CafeActorState(x: 200, y: 46, facing: 'north');
      final CafeMoveOutcome outcome = engine.step(
        current: start,
        inputX: 1,
        inputY: -1,
        dtSeconds: 0.2,
        map: mainMap,
      );

      expect(outcome.blockedY, isTrue);
      expect(outcome.blockedX, isFalse);
      expect(outcome.slidAlongWall, isTrue);
      expect(outcome.nextState.x, greaterThan(start.x));
      expect(outcome.blockedByIds, contains('wall_north'));
    });

    test('chạm nhẹ góc bàn (<= cornerSlideTolerancePx) tự đẩy trượt chống cấn góc', () {
      // barista-counter-1 ở y=224..252, x=60..164. Đặt chân người chơi ở y=222 (feetBottom=225.9, cấn 1.9px)
      const CafeActorState start = CafeActorState(x: 50, y: 222, facing: 'east');
      final CafeMoveOutcome outcome = engine.step(
        current: start,
        inputX: 1,
        inputY: 0,
        dtSeconds: 0.14,
        map: mainMap,
      );

      expect(outcome.cornerNudgeApplied, isTrue);
      expect(outcome.isBlocked, isFalse);
      expect(outcome.nextState.x, greaterThan(60));
      expect(outcome.nextState.y, lessThan(222));
    });

    test('NPC có solid collider riêng và phát hiện nearbyNpc trong vùng talkReach', () {
      // Minh Barista ở (176, 238); quầy kết thúc ở x=164 nên đứng phía Đông (194, 238) đi sang Tây
      CafeActorState state = const CafeActorState(x: 194, y: 238, facing: 'west');
      late CafeMoveOutcome outcome;
      for (int i = 0; i < 4; i++) {
        outcome = engine.step(
          current: state,
          inputX: -1,
          inputY: 0,
          dtSeconds: 0.1,
          map: mainMap,
        );
        state = outcome.nextState;
      }

      expect(outcome.isBlocked, isTrue);
      expect(outcome.blockedByIds, contains('npc:minh-barista'));
      expect(outcome.nearbyNpc?.npcId, equals('minh-barista'));
    });
  });

  group('T097 TC-04 — Sub-step chống xuyên vật cản, Portal có hướng & Spawn hợp lệ', () {
    const CafeMovementEngine engine = CafeMovementEngine();

    test('bước dt lớn không xuyên qua bàn mỏng solo-1 (chống tunneling)', () {
      const CafeMapSpec mainMap = CafeMapsCatalog.cafeMain;
      // solo-1 là bàn mỏng 12px: x=76..116, y=72..84
      const CafeActorState start = CafeActorState(x: 96, y: 92, facing: 'north');
      final CafeMoveOutcome outcome = engine.step(
        current: start,
        inputX: 0,
        inputY: -1,
        dtSeconds: 0.25,
        map: mainMap,
      );

      expect(outcome.isBlocked, isTrue);
      expect(outcome.blockedByIds, contains('solo-1'));
      expect(outcome.nextState.y, greaterThanOrEqualTo(84));
    });

    test('đi vào cổng đúng hướng travelDir mới kích hoạt chuyển cảnh + giữ latch', () {
      const CafeMapSpec mainMap = CafeMapsCatalog.cafeMain;
      const CafeActorState beforePortal =
          CafeActorState(x: 625, y: 264, facing: 'east');
      final CafeMoveOutcome enterPortal = engine.step(
        current: beforePortal,
        inputX: 1,
        inputY: 0,
        dtSeconds: 0.12,
        map: mainMap,
      );

      expect(enterPortal.triggeredPortal, isNotNull);
      expect(enterPortal.triggeredPortal!.toMapId, equals('boss-arena'));

      // Khi vừa dịch chuyển và còn latch cũ trên cùng portal -> không loop vô hạn
      const CafeActorState latched = CafeActorState(
        x: 633,
        y: 264,
        facing: 'east',
        portalLatchId: 'portal-boss-pvp',
      );
      final CafeMoveOutcome stayLatched = engine.step(
        current: latched,
        inputX: 1,
        inputY: 0,
        dtSeconds: 0.05,
        map: mainMap,
      );
      expect(stayLatched.triggeredPortal, isNull);
    });

    test('mọi điểm spawn ở cả 4 map không nằm đè lên vật cản hay NPC', () {
      for (final CafeMapSpec map in CafeMapsCatalog.all.values) {
        final List<CafeRect> solids = engine.allSolidColliders(map);
        for (final CafeSpawn spawn in map.spawns) {
          final List<CafeRect> overlaps = engine.findOverlappingColliders(
            x: spawn.x,
            y: spawn.y,
            map: map,
            solids: solids,
          );
          expect(
            overlaps,
            isEmpty,
            reason:
                'Map ${map.id} spawn ${spawn.id} (${spawn.x},${spawn.y}) đang kẹt vật cản',
          );
        }
      }
    });
  });

  group('T097 TC-05 — UI Quán Cafe 2D, Hitbox Debug & Hỏi NPC Gemini (320dp)', () {
    testWidgets(
      'di chuyển D-pad đụng quầy, bật Hitbox, mở thoại NPC gọi Gemini Gateway không tràn 320dp',
      (WidgetTester tester) async {
        final _RecordingCafeNpcGateway fakeGateway = _RecordingCafeNpcGateway();
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: Scaffold(
              body: CafeHubScreen(
                cafeSettings: const CafeGraphicsSettings(),
                cafeNpcGateway: fakeGateway,
                gradeLevel: 'Lớp 11',
                isAuthenticated: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('cafe-playable-stage-card')), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 1. Bật chế độ soi Hitbox + Phím Đi
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-toggle-hitboxes')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-toggle-hitboxes')),
        );
        await tester.pump();
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-dpad-toggle-btn')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-dpad-toggle-btn')),
        );
        await tester.pump();
        expect(find.text('Hitbox'), findsOneWidget);

        // 2. Đi thẳng lên trên từ spawn (112, 300) đụng Quầy Minh Barista (y=252)
        final Finder upBtn = find.byKey(const ValueKey<String>('cafe-move-up'));
        await tester.ensureVisible(upBtn);
        for (int i = 0; i < 4; i++) {
          await tester.tap(upBtn);
          await tester.pump();
        }
        expect(find.textContaining('Bị chặn bởi: Quầy Minh Barista'), findsOneWidget);

        // 3. Đi sang phải tới gần Minh Barista (176, 238) để hiện nút hỏi NPC gần nhất
        final Finder rightBtn = find.byKey(const ValueKey<String>('cafe-move-right'));
        await tester.ensureVisible(rightBtn);
        for (int i = 0; i < 4; i++) {
          await tester.tap(rightBtn);
          await tester.pump();
        }
        expect(find.byKey(const ValueKey<String>('cafe-ask-nearby-npc')), findsOneWidget);

        // 4. Lùi sang trái rời vùng gần Minh Barista rồi mở bảng chọn Cố Vấn AI hỏi Anh Khoa IT
        final Finder leftBtn = find.byKey(const ValueKey<String>('cafe-move-left'));
        for (int i = 0; i < 5; i++) {
          await tester.tap(leftBtn);
          await tester.pump();
        }
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-open-mentor-btn')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-open-mentor-btn')),
        );
        await tester.pumpAndSettle();

        final Finder itChip =
            find.byKey(const ValueKey<String>('cafe-npc-quick-anh-khoa-it'));
        await tester.ensureVisible(itChip);
        await tester.tap(itChip);
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('cafe-npc-vietsub-box')), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey<String>('cafe-npc-question-input')),
          'Tại sao Quicksort bị TLE với mảng đã sort?',
        );
        await tester.tap(find.byKey(const ValueKey<String>('cafe-npc-send-button')));
        await tester.pumpAndSettle();

        expect(fakeGateway.calls.length, equals(1));
        expect(fakeGateway.calls.first['npcId'], equals('anh-khoa-it'));
        expect(fakeGateway.calls.first['gradeLevel'], equals('Lớp 11'));
        expect(find.text('Mảng đã sort khiến Quicksort rơi về O(n^2).'), findsOneWidget);
        expect(find.text('Hỏi bài'), findsAtLeastNWidgets(1));
        expect(find.byKey(const ValueKey<String>('cafe-npc-subject-HOA_HOC')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
