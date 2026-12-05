import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_cafe_npc_gateway.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_in_game_overlays.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_playable_canvas.dart';

List<CafeBossQuestionSpec> _makeFakeAiBatch({
  required String subjectCode,
  required String prefix,
  required int count,
}) {
  return List<CafeBossQuestionSpec>.generate(
    count,
    (int i) => CafeBossQuestionSpec(
      questionId: '${prefix}_$i',
      subjectCode: subjectCode,
      promptVi: '[$prefix #$i] Câu hỏi AI Hóa 12 về Pin điện hóa bậc ${i + 1}: chọn đáp án chuẩn.',
      options: <String>[
        'Đáp án chuẩn #$i (${1.10 + i * 0.05} V)',
        'Nhiễu #${i}A',
        'Nhiễu #${i}B',
        'Nhiễu #${i}C',
      ],
      correctIndex: i % 4,
      scopeBadgeVi: 'Hóa 12 • Pin điện & Điện phân',
      isAiGenerated: true,
      sourceLabelVi: 'Bộ đề Hóa học · Lớp 12',
    ),
  );
}

void main() {
  test(
    'T142: BossQuestionPoolController lọc bỏ askedQuestionIds và tự gọi prefetch batch 10 khi kho còn < 3 câu',
    () async {
      final List<List<String>> capturedExcludes = <List<String>>[];
      int callSeq = 0;

      final BossQuestionPoolController pool = BossQuestionPoolController(
        subjectCode: 'HOA_HOC',
        bossLevel: 3,
        batchFetcher: ({
          required String subjectCode,
          required int bossLevel,
          required List<String> excludeQuestionIds,
        }) async {
          callSeq += 1;
          capturedExcludes.add(List<String>.from(excludeQuestionIds));
          if (callSeq == 1) {
            return _makeFakeAiBatch(
              subjectCode: subjectCode,
              prefix: 'ai_b1',
              count: 4,
            );
          }
          return _makeFakeAiBatch(
            subjectCode: subjectCode,
            prefix: 'ai_b2',
            count: 10,
          );
        },
      );

      pool.ensureInitialRemoteLoad();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(callSeq, 1);
      expect(pool.remainingUnaskedCount, 4);

      final Set<String> seenIds = <String>{};
      final Set<String> seenPrompts = <String>{};

      // Hỏi liên tiếp 8 câu -> tới câu 2 (còn 2 < 3) phải tự prefetch batch #2 gồm 10 câu mới
      for (int turn = 0; turn < 8; turn++) {
        final CafeBossQuestionSpec q = pool.currentQuestion;
        expect(seenIds.contains(q.questionId), isFalse);
        expect(seenPrompts.contains(q.promptVi), isFalse);
        seenIds.add(q.questionId);
        seenPrompts.add(q.promptVi);
        pool.advanceToNextQuestion();
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }

      expect(seenIds.length, 8);
      expect(pool.askedQuestionIds.length, 8);
      expect(callSeq, greaterThanOrEqualTo(2));
      // Lần prefetch batch #2 phải gửi kèm các ID đã hỏi trước đó để backend không sinh trùng
      expect(capturedExcludes[1], contains('ai_b1_0'));
    },
  );

  testWidgets(
    'T142: CafeRpgBattleAndTeamPvpDialog chọn nhanh Môn học trước khi vào phòng, hiện Scope Badge & đánh 5+ câu không lặp',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 880);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      int fetchCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: CafeRpgBattleAndTeamPvpDialog(
              initialSubjectCode: 'TOAN',
              bossLevel: 8,
              bossBatchFetcher: ({
                required String subjectCode,
                required int bossLevel,
                required List<String> excludeQuestionIds,
              }) async {
                fetchCalls += 1;
                return _makeFakeAiBatch(
                  subjectCode: subjectCode,
                  prefix: 'rpg_${subjectCode}_call$fetchCalls',
                  count: fetchCalls <= 2 ? 4 : 10,
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Có nhãn hướng dẫn & nút chọn nhanh Môn học trước khi vào chiến đấu
      expect(
        find.text('Chọn nhanh Môn học trước khi vào phòng:'),
        findsOneWidget,
      );
      final Finder chemChip = find.byKey(const ValueKey<String>('rpg-subject-HOA_HOC'));
      await tester.ensureVisible(chemChip);
      await tester.tap(chemChip);
      await tester.pumpAndSettle();

      // 2. Sẵn sàng & Xuất trận
      final Finder readyBtn = find.byKey(const ValueKey<String>('raid-ready-toggle-btn'));
      await tester.ensureVisible(readyBtn);
      await tester.tap(readyBtn);
      await tester.pumpAndSettle();

      final Finder startBtn = find.byKey(const ValueKey<String>('raid-start-battle-btn'));
      await tester.ensureVisible(startBtn);
      await tester.tap(startBtn);
      await tester.pumpAndSettle();

      // 3. Kiểm tra Badge phạm vi ngắn gọn trên header trận Boss (không có jargon Mức:/Gemini)
      final Finder scopeBadge =
          find.byKey(const ValueKey<String>('raid-question-scope-badge'));
      expect(scopeBadge, findsOneWidget);
      expect(find.textContaining('Hóa 12 • Pin điện & Điện phân'), findsOneWidget);
      expect(find.textContaining('Mức:'), findsNothing);
      expect(find.textContaining('Gemini'), findsNothing);

      // 4. Đánh liên tiếp 5 câu hỏi -> thu 5 câu hoàn toàn khác nhau, 0 câu lặp lại 2 câu
      final Set<String> observedOption0Labels = <String>{};
      for (int step = 0; step < 5; step++) {
        final Finder opt0 = find.byKey(const ValueKey<String>('raid-answer-option-0'));
        await tester.ensureVisible(opt0);
        final Text txtWidget = tester.widget<Text>(
          find.descendant(of: opt0, matching: find.byType(Text)),
        );
        observedOption0Labels.add(txtWidget.data ?? '');
        await tester.tap(opt0);
        await tester.pumpAndSettle();
      }
      expect(observedOption0Labels.length, 5);
      expect(fetchCalls, greaterThanOrEqualTo(3));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'T142: Sân Đấu Boss trên CafePlayableStageCard hiện Scope Badge & chuyển qua 4+ câu AI không lặp',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 880);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      int canvasFetchCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CafePlayableStageCard(
                cafeSettings: const CafeGraphicsSettings(reduceMotion: true),
                npcGateway: const DebugFixtureCafeNpcGateway(),
                bossBatchFetcher: ({
                  required String subjectCode,
                  required int bossLevel,
                  required List<String> excludeQuestionIds,
                }) async {
                  canvasFetchCalls += 1;
                  return _makeFakeAiBatch(
                    subjectCode: subjectCode,
                    prefix: 'cv_${subjectCode}_b$canvasFetchCalls',
                    count: 10,
                  );
                },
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

      expect(
        find.byKey(const ValueKey<String>('boss-question-scope-badge')),
        findsOneWidget,
      );

      final Set<String> seenCanvasPrompts = <String>{};
      for (int i = 0; i < 4; i++) {
        final Finder opt = find.byKey(const ValueKey<String>('cafe-boss-opt-0'));
        await tester.ensureVisible(opt);
        final Text optTxt = tester.widget<Text>(
          find.descendant(of: opt, matching: find.byType(Text)),
        );
        seenCanvasPrompts.add(optTxt.data ?? '');
        await tester.tap(opt);
        await tester.pumpAndSettle();
      }
      expect(seenCanvasPrompts.length, 4);
      expect(canvasFetchCalls, greaterThanOrEqualTo(1));
      expect(tester.takeException(), isNull);
    },
  );
}
