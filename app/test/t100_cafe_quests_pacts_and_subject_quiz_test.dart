import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/game/solo_training_question_bank.dart';
import 'package:mindclock_app/domain/models/cafe_pact_quest_models.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/cafe_subject_quiz_service.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_hub_screen.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_quest_and_pact_sheet.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';

void main() {
  Future<GuestWorkspaceViewModel> createVm({
    DateTime? fixedNow,
    String gradeLevel = 'Lớp 11',
    List<String> subjects = const <String>['math', 'literature', 'english'],
  }) async {
    final InMemoryKeyValueStore store = InMemoryKeyValueStore();
    final GuestWorkspaceRepository repo = GuestWorkspaceRepository(store: store);
    final DateTime now = fixedNow ?? DateTime(2026, 12, 3, 7, 15);
    final GuestWorkspaceViewModel vm = GuestWorkspaceViewModel(
      repository: repo,
      alarmScheduler: const UnboundAlarmSchedulerService(),
      nowProvider: () => now,
    );
    await vm.initialize();
    await vm.saveStudyProfile(
      StudyProfile(
        alias: 'Minh Anh',
        gradeLevel: gradeLevel,
        selectedSubjectCodes: subjects,
      ),
    );
    return vm;
  }

  /// Helper tìm đáp án ĐÚNG hoặc SAI theo 4 choices từ UI cho test widget.
  int findChoiceIndexForPrompt(
    String promptText, {
    required String subjectCode,
    required String gradeLevel,
    required bool wantCorrect,
  }) {
    final CafeSubjectQuizSelection allForSubject =
        CafeSubjectQuizService.selectQuestions(
      subjectCode: subjectCode,
      gradeLevel: gradeLevel,
      count: 20,
      seed: 0,
    );
    final SoloApprovedQuestion q = allForSubject.questions.firstWhere(
      (SoloApprovedQuestion item) => item.prompt == promptText,
    );
    final List<SoloQuickChoice> choices =
        SoloTrainingQuestionBank.quickChoicesFor(q);
    for (int i = 0; i < choices.length; i++) {
      final bool isRight = q.acceptedAnswers
          .any((String a) => a.trim() == choices[i].answerValue.trim());
      if (isRight == wantCorrect) return i;
    }
    return 0;
  }

  group('T100 — Khế ước 3 luồng, Đề đúng môn/lớp, Cảm xúc & Bảng nhiệm vụ Xu Cafe', () {
    test('TC-01: Rút đề đúng môn học + đúng lớp (10/11/12) & thoại Pixel <= 44 ký tự/dòng', () {
      for (final String grade in const <String>['Lớp 10', 'Lớp 11', 'Lớp 12']) {
        for (final String subj in const <String>[
          'math',
          'literature',
          'english',
          'physics',
          'chemistry',
        ]) {
          final CafeSubjectQuizSelection sel =
              CafeSubjectQuizService.selectQuestions(
            subjectCode: subj,
            gradeLevel: grade,
            count: 3,
            seed: 42,
          );
          expect(sel.questions.length, 3,
              reason: '$subj $grade phải có ít nhất 3 câu cho đề Chốt sổ');
          expect(sel.allExactGradeMatch, isTrue,
              reason: '$subj $grade phải khớp đúng khối lớp 100%');
          for (final SoloApprovedQuestion q in sel.questions) {
            expect(q.gradeBand, grade);
            expect(q.subjectCode, subj);
          }
        }
      }

      // Kiểm tra mọi dòng thoại chuẩn khung Pixel <= 44 ký tự/dòng
      final List<List<String>> lineGroups = <List<String>>[
        CafePactDialogues.deepEntryLines('Tiếng Anh', 'Lớp 12'),
        CafePactDialogues.deepPassedLines(100, 15),
        CafePactDialogues.deepFailedLines(33),
        CafePactDialogues.deepBribedLines(),
        CafePactDialogues.breakAskLines('Ngữ văn', 'Lớp 11'),
        CafePactDialogues.breakSolvedLines(),
        CafePactDialogues.breakWrongBribePromptLines(),
        CafePactDialogues.breakNaggingLines(0),
        CafePactDialogues.breakNaggingLines(1),
        CafePactDialogues.breakNaggingLines(2),
        CafePactDialogues.breakExitLines(),
        CafePactDialogues.groupInvoiceLines(6),
        CafePactDialogues.groupHeroSuccessLines(),
        CafePactDialogues.groupAllPassLines(),
        CafePactDialogues.groupPaidFundLines(),
      ];
      for (final List<String> group in lineGroups) {
        expect(group, isNotEmpty);
        for (final String line in group) {
          expect(line.length, lessThanOrEqualTo(44),
              reason: 'Dòng vượt quá 44 ký tự: "$line"');
        }
      }
    });

    test('TC-05: Cơ chế kiếm Xu (Dậy đúng giờ, Chăm vào phòng học), idempotency & JSON persistence', () async {
      final GuestWorkspaceViewModel vm = await createVm();
      expect(vm.cafeEconomy.cafeCoins, 20);

      // 1. Hoàn thành báo thức sáng -> tự động thưởng +15 Xu & tick quest daily_wake_on_time
      await vm.markAlarmOccurrenceCompleted(
        alarmId: 'primary_morning',
        questionId: 'q1',
      );
      expect(vm.cafeEconomy.cafeCoins, 35);
      expect(vm.cafeEconomy.wakeOnTimeCountToday, 1);
      expect(vm.cafeEconomy.currentEmotion, CafeCharacterEmotion.happy);

      // Gọi lặp lại trong cùng ngày -> idempotent (+0 Xu)
      final int dupWake = await vm.awardWakeOnTimeIfEligible(isChallenge: true);
      expect(dupWake, 0);
      expect(vm.cafeEconomy.cafeCoins, 35);

      // 2. Chăm vào phòng học -> +8 Xu & chống cộng trùng cùng sessionId
      final int studyReward = await vm.recordStudyRoomCheckin(
        sessionId: 'sess-001',
        durationMinutes: 25,
      );
      expect(studyReward, 8);
      expect(vm.cafeEconomy.cafeCoins, 43);
      final int dupStudy = await vm.recordStudyRoomCheckin(
        sessionId: 'sess-001',
        durationMinutes: 25,
      );
      expect(dupStudy, 0);
      expect(vm.cafeEconomy.cafeCoins, 43);

      // 3. Claim Quest trên Bảng Nhiệm Vụ
      final int wakeQuest = await vm.claimCafeQuest('daily_wake_on_time');
      expect(wakeQuest, 10);
      expect(vm.cafeEconomy.cafeCoins, 53);
      expect(vm.cafeEconomy.currentEmotion, CafeCharacterEmotion.proud);
      final int dupClaim = await vm.claimCafeQuest('daily_wake_on_time');
      expect(dupClaim, 0);

      // 4. JSON round-trip & rollover sang ngày mới giữ nguyên Xu Cafe
      final GuestWorkspace decoded =
          GuestWorkspace.fromJson(vm.workspace.toJson());
      expect(decoded.cafeEconomy.cafeCoins, 53);
      expect(decoded.cafeEconomy.claimedQuestKeys.length, 1);

      final CafeEconomyState nextDay =
          decoded.cafeEconomy.normalizedForDate(DateTime(2026, 12, 4, 7, 0));
      expect(nextDay.cafeCoins, 53);
      expect(nextDay.wakeOnTimeCountToday, 0);
      expect(nextDay.studyCheckinCountToday, 0);
    });

    testWidgets('TC-02: Luồng A Chốt sổ 60% (>= 60% thưởng +15 Xu proud; < 60% mời Bạc Xỉu 5 Xu -> relieved)', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final GuestWorkspaceViewModel vm = await createVm(gradeLevel: 'Lớp 10');

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CafeQuestAndPactPanel(
                viewModel: vm,
                initialSubjectCode: 'math',
                initialTabIndex: 1,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Bắt đầu Chốt sổ 60% (3 câu Toán Lớp 10)
      await tester.ensureVisible(find.byKey(const ValueKey<String>('start-pact-deep60')));
      await tester.tap(find.byKey(const ValueKey<String>('start-pact-deep60')));
      await tester.pumpAndSettle();

      // Trả lời đúng 3/3 câu (>= 60%)
      for (int i = 0; i < 3; i++) {
        final String qPrompt =
            (tester.widgetList<Text>(find.descendant(
          of: find.byKey(const ValueKey<String>('pact-active-question-card')),
          matching: find.byType(Text),
        )).elementAt(1))
                .data!;
        final int rightIdx = findChoiceIndexForPrompt(
          qPrompt,
          subjectCode: 'math',
          gradeLevel: 'Lớp 10',
          wantCorrect: true,
        );
        await tester.ensureVisible(find.byKey(ValueKey<String>('pact-choice-$rightIdx')));
        await tester.tap(find.byKey(ValueKey<String>('pact-choice-$rightIdx')));
        await tester.pumpAndSettle();
      }

      expect(vm.cafeEconomy.cafeCoins, 35); // 20 + 15 Xu
      expect(vm.cafeEconomy.currentEmotion, CafeCharacterEmotion.proud);

      // Chạy lượt khác trả lời sai hết (< 60%) rồi mời ly Bạc Xỉu 5 Xu
      await tester.ensureVisible(find.byKey(const ValueKey<String>('pact-reset-button')));
      await tester.tap(find.byKey(const ValueKey<String>('pact-reset-button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey<String>('start-pact-deep60')));
      await tester.tap(find.byKey(const ValueKey<String>('start-pact-deep60')));
      await tester.pumpAndSettle();

      for (int i = 0; i < 3; i++) {
        final String qPrompt =
            (tester.widgetList<Text>(find.descendant(
          of: find.byKey(const ValueKey<String>('pact-active-question-card')),
          matching: find.byType(Text),
        )).elementAt(1))
                .data!;
        final int wrongIdx = findChoiceIndexForPrompt(
          qPrompt,
          subjectCode: 'math',
          gradeLevel: 'Lớp 10',
          wantCorrect: false,
        );
        await tester.ensureVisible(find.byKey(ValueKey<String>('pact-choice-$wrongIdx')));
        await tester.tap(find.byKey(ValueKey<String>('pact-choice-$wrongIdx')));
        await tester.pumpAndSettle();
      }

      expect(vm.cafeEconomy.currentEmotion, CafeCharacterEmotion.pleading);
      await tester.ensureVisible(find.byKey(const ValueKey<String>('pact-bribe-bacxiu')));
      await tester.tap(find.byKey(const ValueKey<String>('pact-bribe-bacxiu')));
      await tester.pumpAndSettle();

      expect(vm.cafeEconomy.cafeCoins, 30); // 35 - 5 Xu Bạc Xỉu
      expect(vm.cafeEconomy.currentEmotion, CafeCharacterEmotion.relieved);
    });

    testWidgets('TC-03: Luồng B Cầu cứu 5p nghỉ: sai kích hoạt càm ràm xoay vòng -> trả 3 Xu bánh hoặc vào học', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final GuestWorkspaceViewModel vm = await createVm(gradeLevel: 'Lớp 12');

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CafeQuestAndPactPanel(
                viewModel: vm,
                initialSubjectCode: 'literature',
                initialTabIndex: 1,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Bật công tắc Cầu cứu 5p nghỉ
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('switch-pact-interval_break_5m')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('switch-pact-interval_break_5m')),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey<String>('start-pact-break5m')));
      await tester.tap(find.byKey(const ValueKey<String>('start-pact-break5m')));
      await tester.pumpAndSettle();

      // Trả lời sai để kích hoạt cảm xúc nagging
      final String qPrompt =
          (tester.widgetList<Text>(find.descendant(
        of: find.byKey(const ValueKey<String>('pact-active-question-card')),
        matching: find.byType(Text),
      )).elementAt(1))
              .data!;
      final int wrongIdx = findChoiceIndexForPrompt(
        qPrompt,
        subjectCode: 'literature',
        gradeLevel: 'Lớp 12',
        wantCorrect: false,
      );
      await tester.ensureVisible(find.byKey(ValueKey<String>('pact-choice-$wrongIdx')));
      await tester.tap(find.byKey(ValueKey<String>('pact-choice-$wrongIdx')));
      await tester.pumpAndSettle();

      expect(vm.cafeEconomy.currentEmotion, CafeCharacterEmotion.nagging);
      expect(find.byKey(const ValueKey<String>('pact-break-nagging-card')), findsOneWidget);

      // Xoay vòng câu càm ràm
      await tester.ensureVisible(find.byKey(const ValueKey<String>('pact-next-nag-line')));
      await tester.tap(find.byKey(const ValueKey<String>('pact-next-nag-line')));
      await tester.pumpAndSettle();

      // Mời Bánh sừng bò 3 Xu -> dứt càm ràm & cảm xúc relieved
      await tester.ensureVisible(find.byKey(const ValueKey<String>('pact-bribe-croissant')));
      await tester.tap(find.byKey(const ValueKey<String>('pact-bribe-croissant')));
      await tester.pumpAndSettle();

      expect(vm.cafeEconomy.cafeCoins, 17); // 20 - 3 Xu
      expect(vm.cafeEconomy.currentEmotion, CafeCharacterEmotion.relieved);
    });

    testWidgets('TC-04 & TC-06: Quỹ Trà Sữa & Gánh đồng đội >= 80% + UI 320dp không overflow', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final GuestWorkspaceViewModel vm = await createVm(gradeLevel: 'Lớp 11');

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: CafeHubScreen(
              cafeSettings: vm.cafeSettings,
              workspaceViewModel: vm,
              gradeLevel: vm.profile.gradeLevel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('cafe-hub-coins-pill')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('cafe-hub-emotion-pill')), findsOneWidget);

      // Mở runner Quỹ Trà Sữa từ CafeHubScreen
      await tester.ensureVisible(find.byKey(const ValueKey<String>('cafe-open-pact-runner')));
      await tester.tap(find.byKey(const ValueKey<String>('cafe-open-pact-runner')));
      await tester.pumpAndSettle();

      // Góp 2 Xu Quỹ Trà Sữa (20 -> 18 Xu)
      await tester.ensureVisible(find.byKey(const ValueKey<String>('start-pact-milk-tea')));
      await tester.tap(find.byKey(const ValueKey<String>('start-pact-milk-tea')));
      await tester.pumpAndSettle();
      expect(vm.cafeEconomy.cafeCoins, 18);

      // Đạt 3/3 câu (100% >= 80%) trong khi 1 bạn khác hụt -> mở khóa nút Gánh đồng đội
      for (int i = 0; i < 3; i++) {
        final String qPrompt =
            (tester.widgetList<Text>(find.descendant(
          of: find.byKey(const ValueKey<String>('pact-active-question-card')),
          matching: find.byType(Text),
        )).elementAt(1))
                .data!;
        final int rightIdx = findChoiceIndexForPrompt(
          qPrompt,
          subjectCode: 'math',
          gradeLevel: 'Lớp 11',
          wantCorrect: true,
        );
        await tester.ensureVisible(find.byKey(ValueKey<String>('pact-choice-$rightIdx')));
        await tester.tap(find.byKey(ValueKey<String>('pact-choice-$rightIdx')));
        await tester.pumpAndSettle();
      }

      // Bấm nút Anh hùng Gánh đồng đội
      expect(find.byKey(const ValueKey<String>('heroic-save-button')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey<String>('heroic-save-button')));
      await tester.tap(find.byKey(const ValueKey<String>('heroic-save-button')));
      await tester.pumpAndSettle();

      // Giải đúng câu gỡ cứu cả bàn
      final String rescuePrompt =
          (tester.widgetList<Text>(find.descendant(
        of: find.byKey(const ValueKey<String>('pact-active-question-card')),
        matching: find.byType(Text),
      )).elementAt(1))
              .data!;
      final int rescueRight = findChoiceIndexForPrompt(
        rescuePrompt,
        subjectCode: 'math',
        gradeLevel: 'Lớp 11',
        wantCorrect: true,
      );
      await tester.ensureVisible(find.byKey(ValueKey<String>('pact-choice-$rescueRight')));
      await tester.tap(find.byKey(ValueKey<String>('pact-choice-$rescueRight')));
      await tester.pumpAndSettle();

      expect(vm.cafeEconomy.currentEmotion, CafeCharacterEmotion.heroicSave);
      expect(vm.cafeEconomy.cafeCoins, 26); // 18 + 2 hoàn quỹ + 6 quán khao

      // Chuyển sang Bảng Nhiệm Vụ ngay trong sheet và claim Quest Tuần Người gánh bàn (+25 Xu)
      await tester.ensureVisible(find.byKey(const ValueKey<String>('cafe-tab-quests')));
      await tester.tap(find.byKey(const ValueKey<String>('cafe-tab-quests')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey<String>('claim-quest-weekly_milk_tea_hero')));
      await tester.tap(find.byKey(const ValueKey<String>('claim-quest-weekly_milk_tea_hero')));
      await tester.pumpAndSettle();

      expect(vm.cafeEconomy.cafeCoins, 51); // 26 + 25 Xu Quest Tuần
      expect(tester.takeException(), isNull);
    });
  });
}
