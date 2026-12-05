import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_cafe_npc_gateway.dart';
import 'package:mindclock_app/domain/models/cafe_npc_models.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_in_game_overlays.dart';

void main() {
  testWidgets(
    'T138: Tổ Đội Săn Boss 16-Bit (Party 3 người -> Sẵn sàng -> Chiến đấu -> Đòn Chí Mạng CRIT & Boss Phản Đòn) + Đấu Nhóm 2v2',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const Scaffold(
            body: CafeRpgBattleAndTeamPvpDialog(
              initialSubjectCode: 'TOAN',
              bossLevel: 2,
              fastCritOverride: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Mặc định Đánh Đơn Solo (1 mình, 0 bot tự chèn); chuyển sang Tổ Đội 3 -> hiện slot trống chờ bạn bè
      expect(find.byKey(const ValueKey<String>('raid-member-card-0')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('raid-member-card-1')), findsNothing);

      Future<void> scrollTap(Key k) async {
        final Finder f = find.byKey(k);
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await scrollTap(const ValueKey<String>('raid-party-size-3'));
      expect(find.byKey(const ValueKey<String>('raid-member-card-2')), findsOneWidget);
      expect(find.textContaining('CHỜ BẠN'), findsAtLeastNWidgets(2));
      final ElevatedButton startBeforeAi = tester.widget<ElevatedButton>(
        find.byKey(const ValueKey<String>('raid-start-battle-btn')),
      );
      expect(startBeforeAi.onPressed, isNull);

      // Chủ động bấm + Ghép AI Đồng hành -> mới thêm Gia Huy [AI] & Linh Bạn Học [AI]
      await scrollTap(const ValueKey<String>('raid-ai-allies-toggle'));
      expect(find.textContaining('AI Đồng hành'), findsAtLeastNWidgets(2));

      // 2. Bấm Sẵn sàng -> Xuất trận vào màn chiến đấu chính thức!
      await scrollTap(const ValueKey<String>('raid-ready-toggle-btn'));
      await scrollTap(const ValueKey<String>('raid-start-battle-btn'));

      expect(find.byKey(const ValueKey<String>('raid-boss-hp-label')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('raid-live-arena-stage')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('raid-titan-boss-sprite')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('raid-aoe-telegraph-zone')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('raid-bottom-question-dock')), findsOneWidget);
      expect(find.textContaining('COMBO x0'), findsOneWidget);

      // 2b. Bấm Lướt Né / Khiên Đỡ Vòng Đỏ AoE của Đại Boss -> thoát Vòng Đỏ thành công!
      await scrollTap(const ValueKey<String>('raid-dodge-aoe-btn'));
      expect(find.byKey(const ValueKey<String>('raid-aoe-telegraph-zone')), findsNothing);
      expect(find.textContaining('LƯỚT NÉ + KHIÊN CHẮN'), findsOneWidget);

      // 3. Chọn đáp án đúng (option 0) & nhanh -> Nổ ĐÒN CHÍ MẠNG CRIT 1.5x, Combo x1!
      await scrollTap(const ValueKey<String>('raid-answer-option-0'));
      expect(find.textContaining('CRIT 1.5x'), findsOneWidget);
      expect(find.textContaining('COMBO x1'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('raid-live-fx-banner')), findsOneWidget);

      // 4. Chọn đáp án sai (option 1) -> Mất Combo (COMBO x0) & Boss phản đòn trừ HP cả đội!
      await scrollTap(const ValueKey<String>('raid-answer-option-1'));
      expect(find.textContaining('BOSS PHẢN ĐÒN'), findsOneWidget);
      expect(find.textContaining('COMBO x0'), findsOneWidget);

      // 5. Chuyển sang Tab Đấu Nhóm 2v2 -> Đua đề chung & nhận thưởng đội!
      await scrollTap(const ValueKey<String>('rpg-tab-team-pvp'));
      await scrollTap(const ValueKey<String>('team-pvp-start-btn'));
      await scrollTap(const ValueKey<String>('team-pvp-option-0'));
      await scrollTap(const ValueKey<String>('team-pvp-option-0'));
      expect(
        find.byKey(const ValueKey<String>('team-pvp-reward-summary')),
        findsOneWidget,
      );
      expect(find.textContaining('CHIẾN THẮNG'), findsOneWidget);
    },
  );

  test(
    'T138: Persona Engine Flutter phân biệt rõ 4 nhóm tính cách NPC theo ngữ cảnh chiến thắng Boss / sai liên tục / nghỉ dài',
    () async {
      const DebugFixtureCafeNpcGateway gw = DebugFixtureCafeNpcGateway();

      final CafeNpcAskResult gruffBossWin = await gw.askNpcWithSubject(
        npcId: 'bao-thach-thuc',
        questionText: 'Cho em nhận nhiệm vụ tiếp!',
        subjectCode: 'VAT_LY',
        playerContext: const CafePlayerPersonaContext(justDefeatedBossLevel: 4),
      );
      final CafeNpcAskResult cheerfulBossWin = await gw.askNpcWithSubject(
        npcId: 'minh-barista',
        questionText: 'Cho mình gọi nước!',
        playerContext: const CafePlayerPersonaContext(justDefeatedBossLevel: 4),
      );
      final CafeNpcAskResult masterWrong = await gw.askNpcWithSubject(
        npcId: 'thay-kien-toan',
        questionText: 'Em tính sai tích có hướng Oxyz',
        subjectCode: 'TOAN',
        playerContext: const CafePlayerPersonaContext(consecutiveWrong: 3),
      );

      expect(gruffBossWin.personaArchetype, 'GRUFF_WARMHEART');
      expect(cheerfulBossWin.personaArchetype, 'CHEERFUL_ENTHUSIAST');
      expect(masterWrong.personaArchetype, 'STRICT_MASTER');
      expect(gruffBossWin.replyTextVi, isNot(equals(cheerfulBossWin.replyTextVi)));
      expect(gruffBossWin.replyTextVi, contains('Cấp 4'));
      expect(masterWrong.replyTextVi, contains('3 câu'));
    },
  );
}
