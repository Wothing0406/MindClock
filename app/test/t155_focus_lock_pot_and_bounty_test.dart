import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_community_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/repositories/local_study_focus_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/diagnostic_question_bank.dart';
import 'package:mindclock_app/domain/services/study_focus_bridge.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/core/widgets/math_formula_text.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_hub_screen.dart';
import 'package:mindclock_app/ui/features/community/views/commitment_group_screen.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/study_focus/view_models/study_focus_view_model.dart';

void main() {
  const List<String> bannedWords = <String>[
    'API',
    'PWA',
    'Standalone',
    'Engine',
    'Cache',
    'Gemini',
    'VNHSGE',
    'MULTIPLE_CHOICE',
    'WebSocket',
  ];

  testWidgets(
    'T155 Lát 1 (Android): Chọn chuyên đề đầu ca -> Khóa chat khi đồng hồ chạy -> Chốt ca 3 câu 90s (0/3 = 0 Xu/0 phút; >=2/3 = 100% Xu/phút)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceViewModel workspaceVm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await workspaceVm.initialize();

      final StudyFocusViewModel studyVm = StudyFocusViewModel(
        repository: LocalStudyFocusRepository(store: store),
        bridge: const UnboundStudyFocusBridge(),
        enablePeriodicTicker: false,
      );
      await studyVm.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CafeBurnClockDock(
                workspaceViewModel: workspaceVm,
                studyViewModel: studyVm,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      TextField chatField() => tester.widget<TextField>(
            find.byKey(const ValueKey<String>('cafe-desk-chat-input')),
          );
      expect(chatField().enabled, isTrue);

      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-focus-topic-khao_sat_ham_so')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-burn-dur-25')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-burn-start-btn')),
      );
      await tester.pumpAndSettle();

      expect(studyVm.hasOngoingSession, isTrue);
      expect(chatField().enabled, isFalse);

      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-burn-pause-toggle-btn')),
      );
      await tester.pumpAndSettle();
      expect(chatField().enabled, isTrue);

      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-burn-pause-toggle-btn')),
      );
      await tester.pumpAndSettle();
      expect(chatField().enabled, isFalse);

      final int coinsBeforeZero = workspaceVm.cafeEconomy.cafeCoins;
      final int minsBeforeZero = workspaceVm.learningLedger.focusMinutes;
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-burn-finish-btn')),
      );
      await tester.pump();
      final Finder skipBtn = find.byKey(
        const ValueKey<String>('cafe-checkout-skip-btn'),
      );
      await tester.ensureVisible(skipBtn);
      await tester.tap(skipBtn);
      await tester.pumpAndSettle();

      expect(workspaceVm.cafeEconomy.cafeCoins, coinsBeforeZero);
      expect(workspaceVm.learningLedger.focusMinutes, minsBeforeZero);

      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-burn-dur-25')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-burn-start-btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-burn-finish-btn')),
      );
      await tester.pump();

      final List<DiagnosticQuestion> qs = DiagnosticQuestionBank.catalog
          .where(
            (DiagnosticQuestion q) =>
                q.subjectCode == 'TOAN' &&
                q.questionFormat == 'mcq' &&
                q.options.length >= 4,
          )
          .take(3)
          .toList(growable: false);
      for (int qi = 0; qi < 3; qi++) {
        final int idx = qi < 2
            ? qs[qi].correctIndex
            : (qs[qi].correctIndex + 1) % 4;
        final Finder f = find.byKey(
          ValueKey<String>('cafe-checkout-q$qi-opt-$idx'),
        );
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pump();
      }
      final Finder submit = find.byKey(
        const ValueKey<String>('cafe-checkout-submit-btn'),
      );
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(workspaceVm.cafeEconomy.cafeCoins, coinsBeforeZero + 25);
      expect(workspaceVm.learningLedger.focusMinutes, minsBeforeZero + 25);

      for (final String w in bannedWords) {
        expect(find.textContaining(w), findsNothing);
      }
    },
  );

  testWidgets(
    'T155 Lát 2 (Android): Hũ Kèo 20 Xu & Bảng Cứu Bồ Lỗi Sai (+15 Xu) + chặn tự cứu + 320dp @ 200% không tràn viền',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final DebugFixtureCommunityRepository repo =
          DebugFixtureCommunityRepository()
            ..seedCommitmentGroupForTest(
              initialCoins: 60,
              includeTeammateScheduleAndBounty: true,
            );
      final DiagnosticQuestion peerQ = DiagnosticQuestionBank.catalog.firstWhere(
        (DiagnosticQuestion q) =>
            q.questionFormat == 'mcq' && q.options.length >= 4,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2.0),
            ),
            child: child!,
          ),
          home: CommitmentGroupScreen(
            repository: repo,
            alarmScheduler: const UnboundAlarmSchedulerService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder acceptPotBtn = find.byKey(
        const ValueKey<String>('group-accept-pot-btn-sched_peer_1'),
      );
      await tester.scrollUntilVisible(
        acceptPotBtn,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(acceptPotBtn);
      await tester.pumpAndSettle();

      expect(repo.fixtureCoins, 40);
      expect(find.textContaining('Hũ Kèo: 40 Xu'), findsOneWidget);

      final Finder rescueBtn = find.byKey(
        const ValueKey<String>('group-rescue-bounty-btn-bounty_peer_1'),
      );
      await tester.scrollUntilVisible(
        rescueBtn,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(rescueBtn);
      await tester.pumpAndSettle();

      final Finder rescueOpt = find.byKey(
        ValueKey<String>('group-rescue-opt-${peerQ.correctIndex}'),
      );
      await tester.ensureVisible(rescueOpt);
      await tester.pumpAndSettle();
      await tester.tap(rescueOpt);
      await tester.pump();

      final Finder rescueNote = find.byKey(
        const ValueKey<String>('group-rescue-note-input'),
      );
      await tester.ensureVisible(rescueNote);
      await tester.pumpAndSettle();
      await tester.enterText(
        rescueNote,
        'Áp dụng công thức đạo hàm cơ bản là ra ngay.',
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('group-rescue-submit-btn')),
      );
      await tester.pumpAndSettle();

      expect(repo.fixtureCoins, 55);
      final Finder rescuedText = find.byKey(
        const ValueKey<String>('group-bounty-rescued-bounty_peer_1'),
      );
      await tester.scrollUntilVisible(
        rescuedText,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Đã được Bạn cứu'), findsOneWidget);

      final Finder postBtn = find.byKey(
        const ValueKey<String>('group-post-bounty-btn'),
      );
      await tester.scrollUntilVisible(
        postBtn,
        -120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(postBtn);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('group-post-bounty-submit')),
      );
      await tester.pumpAndSettle();

      final Finder postBoard = find.byKey(
        const ValueKey<String>('group-bounty-board-card'),
      );
      await tester.scrollUntilVisible(
        postBoard,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Đang chờ bạn cùng nhóm giải giúp'),
        findsOneWidget,
      );

      for (final String w in bannedWords) {
        expect(find.textContaining(w), findsNothing);
      }
    },
  );

  testWidgets(
    'T156: MathFormulaText renders nested LaTeX fractions, roots with vinculum, vectors & chemistry subscripts cleanly',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(12),
              child: MathFormulaText(
                r'Đun CH3COOC2H5 với H2SO4; véc-tơ chỉ phương u = (1; -2; 2); d = \frac{\sqrt{14}}{2} và B = 10^{-6} T.',
                key: ValueKey<String>('t156-math-chem-sample'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining(r'\frac'), findsNothing);
      expect(find.textContaining(r'\sqrt'), findsNothing);
      expect(find.byType(Math), findsAtLeastNWidgets(4));
      expect(
        tester
            .getSemantics(
              find.byKey(const ValueKey<String>('t156-math-chem-sample')),
            )
            .label,
        contains('(√(14))/2'),
      );
      expect(find.text('-6'), findsOneWidget);
    },
  );
}
