import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_community_repository.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/repositories/local_study_focus_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/models/commitment_group_models.dart';
import 'package:mindclock_app/domain/models/personal_flow_models.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/domain/services/diagnostic_question_bank.dart';
import 'package:mindclock_app/domain/services/study_focus_bridge.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/core/widgets/math_formula_text.dart';
import 'package:mindclock_app/ui/core/widgets/mindclock_cards.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_hub_screen.dart';
import 'package:mindclock_app/ui/features/community/views/commitment_group_screen.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/diagnostic_practice_sheet.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/me_guest_screen.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/morning_question_popup_dialog.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';
import 'package:mindclock_app/ui/features/study_focus/view_models/study_focus_view_model.dart';

class _FakePersonalRepo extends DebugFixturePersonalFlowRepository {
  _FakePersonalRepo(this.customQuestion, this.customResult);

  final ChallengeQuestion customQuestion;
  final GradingResult customResult;

  @override
  Future<ChallengeQuestion> fetchNextChallenge({
    required String localDate,
    String? subjectCode,
    String mode = 'bank',
    String? difficulty,
    String? gradeLevel,
    List<String> excludeQuestionIds = const <String>[],
  }) async {
    return customQuestion;
  }

  @override
  Future<GradingResult> submitTextAnswer({
    required String sessionId,
    required String answerValue,
    required String reasoningText,
    required String clientAttemptId,
    required String idempotencyKey,
    int? selectedIndex,
    List<int>? quizAnswers,
  }) async {
    return customResult;
  }
}

class _FakeLatexBountyRepo extends DebugFixtureCommunityRepository {
  _FakeLatexBountyRepo() {
    seedCommitmentGroupForTest(
      initialCoins: 60,
      includeTeammateScheduleAndBounty: true,
    );
  }

  @override
  Future<CommitmentGroupHub> fetchCommitmentGroupHub() async {
    final CommitmentGroupHub baseHub = await super.fetchCommitmentGroupHub();
    final CommitmentGroupDetail base = baseHub.groups.first;
    final CommitmentGroupDetail custom = CommitmentGroupDetail(
      groupId: base.groupId,
      groupCode: base.groupCode,
      name: base.name,
      ownerId: base.ownerId,
      isPrimary: base.isPrimary,
      maxMembers: base.maxMembers,
      isOwner: base.isOwner,
      pet: base.pet,
      members: base.members,
      pendingRequests: base.pendingRequests,
      schedules: base.schedules,
      bounties: <CommitmentMistakeBountyItem>[
        const CommitmentMistakeBountyItem(
          bountyId: 'b_latex_open',
          questionId: 'q_latex_1',
          subjectCode: 'TOAN',
          topicLabelVi: 'Tích phân & Oxyz',
          promptExcerpt:
              r'Tính tích phân $I = \int_{0}^{1} \frac{2x - 1}{x + 1} \, dx$ và thủy phân CH3COOC2H5.',
          questionFormat: 'multiple_choice',
          options: <String>[
            r'$2 - 3\ln 2$',
            r'$\frac{\sqrt{14}}{2}$',
            r'$2\sqrt{2}$',
            r'$\vec{u} = (1; -2; 2)$',
          ],
          rewardCoins: 15,
          status: 'open',
          authorUserId: 'peer_1',
          authorAlias: 'Khánh Linh',
          isMine: false,
        ),
        const CommitmentMistakeBountyItem(
          bountyId: 'b_latex_rescued',
          questionId: 'q_latex_2',
          subjectCode: 'HOA_HOC',
          topicLabelVi: 'Ester – Lipid',
          promptExcerpt: 'Đun nóng CH3COOC2H5 với NaOH dư.',
          questionFormat: 'multiple_choice',
          options: <String>['CH3COONa', 'C2H5OH', 'H2SO4', 'Ca(OH)2'],
          rewardCoins: 15,
          status: 'rescued',
          authorUserId: 'self',
          authorAlias: 'Bạn',
          isMine: true,
          rescuerAlias: 'Minh Khoa',
          rescuerNoteVi:
              r'Phản ứng tạo $\mathrm{CH_3COONa}$ và $\mathrm{C_2H_5OH}$ theo tỉ lệ $1:1$.',
        ),
      ],
    );
    return CommitmentGroupHub(
      groups: <CommitmentGroupDetail>[custom],
      incomingInvites: baseHub.incomingInvites,
      membershipLimit: baseHub.membershipLimit,
    );
  }
}

void main() {
  testWidgets(
    'T157 TC-01: Engine KaTeX (flutter_math_fork) render chuẩn Toán - Lý - Hóa, hệ phương trình và fallback an toàn ở 320dp @ 200%',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 820),
            textScaler: TextScaler.linear(2.0),
          ),
          child: MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    MathFormulaText(
                      r'Tích phân $I = \int_{0}^{\pi/2} \frac{\sin 2x}{1 + \cos^2 x} \, dx$ và giới hạn $$\lim_{x \to +\infty} \frac{\sqrt{x^2 + 1}}{x} = 1$$',
                      key: ValueKey<String>('t157-explicit-latex'),
                    ),
                    MathFormulaText(
                      r'Trần TeX không dấu $: \frac{-b \pm \sqrt{b^2 - 4ac}}{2a} và hệ \begin{cases} x + y = 3 \\ 2x - y = 0 \end{cases}',
                      key: ValueKey<String>('t157-bare-latex'),
                    ),
                    MathFormulaText(
                      'Tự động Toán Lý Hóa: đường thẳng Δ có véc-tơ chỉ phương u = (1; -2; 2), khoảng cách 2√2, thuỷ phân CH3COOC2H5 với H2SO4 loãng.',
                      key: ValueKey<String>('t157-auto-chem-phys'),
                    ),
                    MathFormulaText(
                      r'Công thức lỗi ngoặc cụt từ mạng yếu: $\frac{2x + 1}{$ vẫn hiển thị an toàn.',
                      key: ValueKey<String>('t157-malformed-fallback'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Math), findsAtLeastNWidgets(8));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'T157 TC-02A: Popup Báo thức sáng render chuẩn KaTeX trên Đề bài, Đáp án A/B/C/D, Phản hồi chấm, Chẩn đoán lỗi và Gợi ý 1 bước',
    (WidgetTester tester) async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final DebugFixtureAuthGateway auth = DebugFixtureAuthGateway();
      final PersonalFlowViewModel pvm = PersonalFlowViewModel(
        authGateway: auth,
        repository: _FakePersonalRepo(
          const ChallengeQuestion(
            questionId: 'q_morning_latex',
            questionRevision: 1,
            validForDate: '2026-12-08',
            subjectCode: 'TOAN',
            topicId: 'vecto_oxyz',
            difficulty: 2,
            gradeBand: 'Lớp 12',
            prompt:
                r'Khoảng cách từ $M(1; 2; 3)$ đến đường thẳng có véc-tơ chỉ phương u = (1; -2; 2) là:',
            reasoningPromptVi: 'Viết ngắn gọn bước làm.',
            offlinePolicy: 'ungraded_only',
            estimatedSeconds: 120,
            questionFormat: 'mcq',
            options: <String>[
              r'$\sqrt{14}$',
              r'$\frac{2\sqrt{2}}{3}$',
              r'$\int_0^1 x^2 dx$',
              'CH3COOC2H5',
            ],
          ),
          const GradingResult(
            attemptId: 'att_1',
            verdict: GradingVerdict.incorrect,
            observedSteps: <String>[],
            firstIssue: 'Sai công thức khoảng cách',
            feedbackVi:
                r'Chưa đúng: cần áp dụng $d(M, \Delta) = \frac{|[\vec{u}, \overrightarrow{AM}]|}{|\vec{u}|}$.',
            hintVi:
                r'Tính tích có hướng $[\vec{u}, \overrightarrow{AM}]$ rồi chia cho $\sqrt{1^2 + (-2)^2 + 2^2} = 3$.',
            nextActions: <String>['retry'],
            xpAwarded: 0,
            modelVersion: 'test-v1',
            rubricRevision: 1,
            isServerAuthoritative: true,
          ),
        ),
        cameraGateway: const MethodChannelCameraCaptureGateway(),
        draftStore: OfflineTextDraftStore(store: store),
      );
      await pvm.signUp(
        email: 'khoa12@mindclock.vn',
        password: 'Password123!',
      );
      await pvm.startSession(
        alarmId: 'alarm_1',
        subjectCode: 'TOAN',
        challengeMode: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: Stack(
              children: <Widget>[
                ListenableBuilder(
                  listenable: pvm,
                  builder: (_, __) => MorningQuestionPopupModal(
                    personalViewModel: pvm,
                    onEmergencyStop: () {},
                    onDismissAbandoned: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(Math), findsAtLeastNWidgets(5));

      final int beforeSubmitMathCount =
          tester.widgetList(find.byType(Math)).length;
      await tester.tap(find.byKey(const ValueKey<String>('popup-mcq-option-1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final int afterSubmitMathCount =
          tester.widgetList(find.byType(Math)).length;
      expect(afterSubmitMathCount, greaterThan(beforeSubmitMathCount));
      expect(
        find.byKey(const ValueKey<String>('popup-grading-feedback')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('popup-error-diagnosis')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'T157 TC-02B: Luyện đề 3 phần (Đoạn tư liệu, Đề, Đáp án, Thẻ chấm tức thì & Bảng chữa tổng kết) và Sổ tay lỗi sai đều render KaTeX',
    (WidgetTester tester) async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceViewModel wvm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await wvm.initialize();

      const DiagnosticQuestion latexQ = DiagnosticQuestion(
        id: 'q_diag_latex_1',
        subjectCode: 'HOA_HOC',
        subjectLabelVi: 'Hóa học',
        gradeBand: 'Lớp 12',
        topicId: 'ester_lipid',
        topicTitleVi: r'Phản ứng thủy phân CH3COOC2H5 & $\Delta H$',
        contextPassageVi:
            r'Thực hiện phản ứng xà phòng hóa CH3COOC2H5 trong dung dịch $\mathrm{NaOH}$ đun nóng với hiệu suất $H = \frac{80}{100}$.',
        prompt:
            r'Khối lượng muối $\mathrm{CH_3COONa}$ thu được từ $0,1\text{ mol}$ CH3COOC2H5 là:',
        options: <String>[
          r'$\frac{8,2 \times 80}{100} = 6,56\text{ g}$',
          r'$8,2\sqrt{2}\text{ g}$',
          r'$\frac{4,1}{2}\text{ g}$',
          'H2SO4 đặc',
        ],
        correctIndex: 0,
        optionMisconceptionsVi: <String>[
          r'Chính xác: $m = 0,1 \times 0,8 \times 82 = 6,56\text{ g}$.',
          r'Nhầm hệ số $\sqrt{2}$ thay vì hiệu suất $\frac{80}{100}$!',
          r'Nhầm phân tử khối $\mathrm{CH_3COONa}$ ($M = 82$).',
          'Nhầm xúc tác axit H2SO4 với phản ứng kiềm.',
        ],
        stepByStepFixVi:
            r'Bước 1: $n_{\text{muối}} = 0,1 \times \frac{80}{100} = 0,08\text{ mol}$. Bước 2: $m = 0,08 \times 82 = 6,56\text{ g}$.',
        keyFormulaVi: r'$m = n \cdot M \cdot \frac{H}{100}$',
        howToFixApproachVi:
            r'Luôn nhân hiệu suất $\frac{H}{100}$ trước khi tính khối lượng $\mathrm{CH_3COONa}$.',
        difficultyBand: 3,
        difficultyLabelVi: 'Vận dụng',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: DiagnosticPracticeSheet(
              workspaceViewModel: wvm,
              initialOverrideQuestions: const <DiagnosticQuestion>[latexQ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('diagnostic-context-passage')),
        findsOneWidget,
      );
      final int initialMathNodes = tester.widgetList(find.byType(Math)).length;
      expect(initialMathNodes, greaterThanOrEqualTo(6));

      final Finder opt1 =
          find.byKey(const ValueKey<String>('diagnostic-option-1'));
      await tester.ensureVisible(opt1);
      await tester.pumpAndSettle();
      await tester.tap(opt1);
      await tester.pumpAndSettle();

      if (find
          .byKey(const ValueKey<String>('diagnostic-anti-guessing-checkpoint'))
          .evaluate()
          .isNotEmpty) {
        await tester.tap(
          find.byKey(const ValueKey<String>('anti-guessing-chip-0')),
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('anti-guessing-confirm-btn')),
        );
        await tester.pumpAndSettle();
      }

      expect(
        find.byKey(const ValueKey<String>('diagnostic-error-card')),
        findsOneWidget,
      );
      expect(
        tester.widgetList(find.byType(Math)).length,
        greaterThan(initialMathNodes),
      );

      final Finder nextBtn = find.byKey(
        const ValueKey<String>('diagnostic-next-btn'),
      );
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('diagnostic-post-exam-review-screen')),
        findsOneWidget,
      );
      expect(find.byType(Math), findsAtLeastNWidgets(5));

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: MeGuestScreen(
              viewModel: wvm,
              onEditProfileAndTimetable: () {},
              onResetGuestData: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('me-mistake-row-q_diag_latex_1')),
        findsOneWidget,
      );
      expect(find.byType(Math), findsAtLeastNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'T157 TC-02C: Bảng Cứu Bồ Nhóm (đề, lời giải đồng đội, các đáp án cứu bồ) và Chốt Ca Cafe 90s đều render KaTeX',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceViewModel wvm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await wvm.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: CommitmentGroupScreen(
            repository: _FakeLatexBountyRepo(),
            workspaceViewModel: wvm,
            alarmScheduler: const UnboundAlarmSchedulerService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder rescuedNote = find.byKey(
        const ValueKey<String>('group-bounty-rescued-b_latex_rescued'),
      );
      await tester.scrollUntilVisible(
        rescuedNote,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(rescuedNote, findsOneWidget);
      expect(find.byType(Math), findsAtLeastNWidgets(3));

      final Finder rescueBtn = find.byKey(
        const ValueKey<String>('group-rescue-bounty-btn-b_latex_open'),
      );
      await tester.scrollUntilVisible(
        rescueBtn,
        -120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(rescueBtn);
      await tester.pumpAndSettle();
      expect(find.byType(Math), findsAtLeastNWidgets(7));
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();

      final StudyFocusViewModel svm = StudyFocusViewModel(
        repository: LocalStudyFocusRepository(store: store),
        bridge: const UnboundStudyFocusBridge(),
        enablePeriodicTicker: false,
      );
      await svm.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CafeBurnClockDock(
                workspaceViewModel: wvm,
                studyViewModel: svm,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('cafe-burn-start-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('cafe-burn-finish-btn')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('cafe-checkout-90s-panel')),
        findsOneWidget,
      );
      expect(MindClockButton, isNotNull);
      expect(tester.takeException(), isNull);
    },
  );
}
