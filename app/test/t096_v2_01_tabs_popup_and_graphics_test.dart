import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/repositories/local_study_focus_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/models/personal_flow_models.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/domain/services/study_focus_bridge.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/core/widgets/mindclock_avatar_view.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/mindclock_shell_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';
import 'package:mindclock_app/ui/features/study_focus/view_models/study_focus_view_model.dart';

class _T096NoopCamera implements CameraCaptureGateway {
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async {
    return const CameraCaptureOutcome(
      status: CameraCaptureStatus.unavailable,
      messageVi: 'Không dùng camera trong test này.',
    );
  }
}

class _T096AuthGateway extends DebugFixtureAuthGateway {
  @override
  bool get isDebugFixture => false;
}

class _T096FakeAlarmScheduler extends UnboundAlarmSchedulerService {
  AlarmRingPayload? pendingRing;

  @override
  Future<AlarmRingPayload?> consumePendingRingLaunch() async => pendingRing;
}

/// Fake repo mô phỏng chính xác luật:
/// - Sai rõ lần 1..2: chưa có hint / chưa có Bỏ cuộc
/// - Sai rõ lần 3..4: có hint phương pháp, chưa có Bỏ cuộc
/// - `uncertain`: không tăng số lần sai rõ
/// - Sai rõ lần 5: bật Bỏ cuộc (`canAbandonCurrentSession`)
class _T096PopupRepo extends DebugFixturePersonalFlowRepository {
  @override
  bool get isDebugFixture => false;

  int wrongCount = 0;

  @override
  Future<ChallengeQuestion> fetchNextChallenge({
    required String localDate,
    String? subjectCode,
    String mode = 'bank',
    String? difficulty,
    String? gradeLevel,
    List<String> excludeQuestionIds = const <String>[],
  }) async {
    return ChallengeQuestion(
      questionId: 'q_t096_popup',
      questionRevision: 1,
      validForDate: localDate,
      subjectCode: subjectCode ?? 'math',
      topicId: 'Đạo hàm cơ bản',
      difficulty: 1,
      prompt: r'Tính đạo hàm của hàm số $y = x^2$ tại $x = 3$:',
      reasoningPromptVi: 'Nhập đáp án ngắn.',
      offlinePolicy: 'ungraded_only',
      estimatedSeconds: 30,
      questionFormat: 'text',
    );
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
    final String normalized = answerValue.trim();
    if (normalized == '6') {
      return const GradingResult(
        attemptId: 'att_ok',
        verdict: GradingVerdict.correct,
        observedSteps: <String>[],
        firstIssue: null,
        feedbackVi: 'Chính xác! Đạo hàm tại x = 3 bằng 6.',
        hintVi: null,
        nextActions: <String>['finish'],
        xpAwarded: 20,
        modelVersion: 't096-grader',
        rubricRevision: 1,
        isServerAuthoritative: true,
        scorePercent: 100,
        masteryScore: 80,
      );
    }
    if (normalized == '?') {
      return const GradingResult(
        attemptId: 'att_uncertain',
        verdict: GradingVerdict.uncertain,
        observedSteps: <String>[],
        firstIssue: null,
        feedbackVi: 'Chưa đủ rõ để chấm, bạn nhập lại đáp án nhé.',
        hintVi: null,
        nextActions: <String>['retry'],
        xpAwarded: 0,
        modelVersion: 't096-grader',
        rubricRevision: 1,
        isServerAuthoritative: true,
        scorePercent: 0,
        masteryScore: 50,
      );
    }
    wrongCount++;
    return GradingResult(
      attemptId: 'att_wrong_$wrongCount',
      verdict: GradingVerdict.incorrect,
      observedSteps: const <String>[],
      firstIssue: null,
      feedbackVi: 'Chưa đúng (lần $wrongCount), kiểm tra lại phép tính nhé.',
      hintVi: wrongCount >= 3 ? 'Áp dụng công thức (x^n)\' = n.x^(n-1).' : null,
      nextActions: const <String>['retry'],
      xpAwarded: 0,
      modelVersion: 't096-grader',
      rubricRevision: 1,
      isServerAuthoritative: true,
      scorePercent: 0,
      masteryScore: 50,
      canAbandon: wrongCount >= 5,
    );
  }
}

ThemeData _t096Theme() {
  return ThemeData.light().copyWith(
    extensions: const <ThemeExtension<dynamic>>[MindClockTheme.light],
  );
}

Future<({
  GuestWorkspaceViewModel guestVm,
  PersonalFlowViewModel personalVm,
  StudyFocusViewModel studyVm,
  _T096FakeAlarmScheduler scheduler,
  _T096AuthGateway authGateway,
})> _mountShell(
  WidgetTester tester, {
  required InMemoryKeyValueStore store,
  _T096AuthGateway? authGateway,
  _T096PopupRepo? repo,
  AlarmRingPayload? pendingRing,
  DateTime? fixedNow,
  Size surfaceSize = const Size(412, 915),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final _T096FakeAlarmScheduler scheduler = _T096FakeAlarmScheduler();
  final DateTime now = fixedNow ?? DateTime(2026, 12, 3, 6, 30);

  final GuestWorkspaceViewModel guestVm = GuestWorkspaceViewModel(
    repository: GuestWorkspaceRepository(store: store),
    alarmScheduler: scheduler,
    nowProvider: () => now,
  );
  await guestVm.initialize();
  if (!guestVm.workspace.onboardingCompleted) {
    await guestVm.saveStudyProfile(
      const StudyProfile(
        alias: 'An Nhiên',
        gradeLevel: 'Lớp 12',
        selectedSubjectCodes: <String>['math', 'english'],
        goalLabel: 'Ôn thi ĐGNL',
      ),
    );
    await guestVm.saveAlarm(
      const AlarmConfig(
        id: 'alarm-v2-morning',
        hour: 6,
        minute: 30,
        mode: AlarmMode.challenge,
        subjectRule: AlarmSubjectRule.fixedSubject,
        subjectCode: 'math',
      ),
    );
    await guestVm.completeOnboardingAsLater(alarmOnly: false);
  }
  if (pendingRing != null) {
    scheduler.pendingRing = pendingRing;
    await guestVm.refreshOsStatus();
  }

  final _T096AuthGateway effectiveAuth = authGateway ?? _T096AuthGateway();
  final PersonalFlowViewModel personalVm = PersonalFlowViewModel(
    authGateway: effectiveAuth,
    repository: repo ?? _T096PopupRepo(),
    cameraGateway: _T096NoopCamera(),
    draftStore: OfflineTextDraftStore(store: store),
  );
  await personalVm.initialize();
  if (!personalVm.authSession.isAuthenticated) {
    await personalVm.signIn(
      email: 'annhien@mindclock.vn',
      password: 'Password@123',
    );
  }

  final StudyFocusViewModel studyVm = StudyFocusViewModel(
    repository: LocalStudyFocusRepository(store: store),
    bridge: const UnboundStudyFocusBridge(),
    enablePeriodicTicker: false,
    nowProvider: () => now,
  );
  await studyVm.initialize(ownerScopeKey: personalVm.authSession.ownerScopeKey);

  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: surfaceSize,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: _t096Theme(),
        home: MindClockShellScreen(
          viewModel: guestVm,
          personalViewModel: personalVm,
          studyViewModel: studyVm,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return (
    guestVm: guestVm,
    personalVm: personalVm,
    studyVm: studyVm,
    scheduler: scheduler,
    authGateway: effectiveAuth,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('T096 V2-01 — 3 tab gọn, Popup câu hỏi báo thức & Cài đặt đồ họa/FPS', () {
    testWidgets('TC-01: Shell chỉ có 3 tab (Hôm nay / Quán Cafe / Tôi) và vào được Quán Cafe', (WidgetTester tester) async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      await _mountShell(tester, store: store);

      expect(find.byKey(const ValueKey<String>('nav-today')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('nav-cafe')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('nav-me')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('nav-practice')), findsNothing);
      expect(find.byKey(const ValueKey<String>('nav-arena')), findsNothing);

      expect(find.byKey(const ValueKey<String>('today-dir-cafe')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('today-dir-practice')), findsNothing);
      expect(find.byKey(const ValueKey<String>('today-dir-arena')), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('nav-cafe')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('cafe-hub-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('cafe-burn-clock-dock')), findsOneWidget);
    });

    testWidgets('TC-02 & TC-03: Mở câu hỏi bật đúng 1 Popup trên Hôm nay; sai 3 hiện gợi ý, sai 5 mới hiện Bỏ cuộc, uncertain không tính sai, restart khôi phục được', (WidgetTester tester) async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final _T096PopupRepo repo = _T096PopupRepo();
      final mounted = await _mountShell(
        tester,
        store: store,
        repo: repo,
        pendingRing: const AlarmRingPayload(
          alarmId: 'alarm-v2-morning',
          formattedTime: '06:30',
          mode: AlarmMode.challenge,
          label: 'Dậy ôn Toán',
          subjectCode: 'math',
        ),
      );

      // Màn chuông hiển thị Mở câu hỏi + Dừng khẩn cấp (không Hoãn).
      expect(find.byKey(const ValueKey<String>('ring-open-question')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('ring-snooze-5m')), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('ring-open-question')));
      await tester.pumpAndSettle();

      // Vào thẳng Hôm nay và bật duy nhất 1 Popup câu hỏi.
      expect(find.byKey(const ValueKey<String>('morning-question-popup-dialog')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('popup-question-prompt')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('practice-diff-basic')), findsNothing);
      expect(find.byKey(const ValueKey<String>('popup-emergency-stop')), findsNothing);

      // Lần sai 1 & 2: chưa có gợi ý, chưa có Bỏ cuộc.
      for (int i = 1; i <= 2; i++) {
        await tester.enterText(find.byKey(const ValueKey<String>('popup-answer-field')), '1');
        await tester.tap(find.byKey(const ValueKey<String>('popup-submit-text')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('popup-method-hint')), findsNothing);
        expect(find.byKey(const ValueKey<String>('popup-abandon-session')), findsNothing);
      }

      // Uncertain không tăng số lần sai rõ, vẫn chưa có Bỏ cuộc.
      await tester.enterText(find.byKey(const ValueKey<String>('popup-answer-field')), '?');
      await tester.tap(find.byKey(const ValueKey<String>('popup-submit-text')));
      await tester.pumpAndSettle();
      expect(mounted.personalVm.clearWrongCount, 2);
      expect(find.byKey(const ValueKey<String>('popup-method-hint')), findsNothing);

      // Lần sai 3: hiện gợi ý phương pháp, vẫn ẩn Bỏ cuộc.
      await tester.enterText(find.byKey(const ValueKey<String>('popup-answer-field')), '2');
      await tester.tap(find.byKey(const ValueKey<String>('popup-submit-text')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('popup-method-hint')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('popup-abandon-session')), findsNothing);

      // Lần sai 4: vẫn ẩn Bỏ cuộc.
      await tester.enterText(find.byKey(const ValueKey<String>('popup-answer-field')), '3');
      await tester.tap(find.byKey(const ValueKey<String>('popup-submit-text')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('popup-abandon-session')), findsNothing);

      // Lần sai 5: theo Kỷ luật thép (T130) vẫn KHÔNG có Bỏ cuộc miễn phí, chỉ có Đổi câu khác & nhắc Vé Phá Chuông.
      await tester.enterText(find.byKey(const ValueKey<String>('popup-answer-field')), '4');
      await tester.tap(find.byKey(const ValueKey<String>('popup-submit-text')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('popup-abandon-session')), findsNothing);
      expect(find.byKey(const ValueKey<String>('popup-reroll-question')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('popup-no-free-skip-hint')), findsOneWidget);

      // Giả lập đóng mở lại app khi occurrence vẫn đang open -> khôi phục lại Popup trên Hôm nay.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await _mountShell(
        tester,
        store: store,
        authGateway: mounted.authGateway,
        repo: repo,
      );
      expect(find.byKey(const ValueKey<String>('morning-question-popup-dialog')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('popup-emergency-stop')), findsNothing);

      // Trả lời đúng "6" -> đóng Popup và hiện thông báo chúc mừng trên Hôm nay.
      await tester.enterText(find.byKey(const ValueKey<String>('popup-answer-field')), '6');
      await tester.tap(find.byKey(const ValueKey<String>('popup-submit-text')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('morning-question-popup-dialog')), findsNothing);
      expect(find.textContaining('+20 EXP'), findsOneWidget);
    });

    testWidgets('TC-04: Tab Tôi lưu bền vững Cài đặt đồ họa, FPS, Reduce Motion và nhân vật Quán Cafe', (WidgetTester tester) async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final mounted = await _mountShell(tester, store: store);

      await tester.tap(find.byKey(const ValueKey<String>('nav-me')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('me-open-settings-btn')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey<String>('me-gfx-high')));
      await tester.tap(find.byKey(const ValueKey<String>('me-gfx-high')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey<String>('me-fps-30')));
      await tester.tap(find.byKey(const ValueKey<String>('me-fps-30')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey<String>('me-reduce-motion-toggle')));
      await tester.tap(find.byKey(const ValueKey<String>('me-reduce-motion-toggle')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey<String>('me-cafe-char-gia-huy')));
      await tester.tap(find.byKey(const ValueKey<String>('me-cafe-char-gia-huy')));
      await tester.pumpAndSettle();

      expect(mounted.guestVm.cafeSettings.graphicsQuality, 'high');
      expect(mounted.guestVm.cafeSettings.targetFps, 30);
      expect(mounted.guestVm.cafeSettings.reduceMotion, isTrue);
      expect(mounted.guestVm.cafeSettings.cafeCharacterId, 'gia-huy');

      // Mở lại từ cùng store -> giá trị vẫn còn nguyên.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      final reloaded = await _mountShell(
        tester,
        store: store,
        authGateway: mounted.authGateway,
      );
      expect(reloaded.guestVm.cafeSettings.graphicsQuality, 'high');
      expect(reloaded.guestVm.cafeSettings.targetFps, 30);
      expect(reloaded.guestVm.cafeSettings.reduceMotion, isTrue);
      expect(reloaded.guestVm.cafeSettings.cafeCharacterId, 'gia-huy');
    });

    testWidgets('TC-05: Không tràn layout ở 320dp + textScale 1.3 và đã gỡ assets/game/ khỏi pubspec + avatar catalog', (WidgetTester tester) async {
      final String pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec.contains('assets/game/'), isFalse);
      for (final Map<String, dynamic> p in MindClockAvatarCatalog.presets) {
        expect((p['assetPath'] as String).contains('assets/game/'), isFalse);
      }

      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      await _mountShell(
        tester,
        store: store,
        surfaceSize: const Size(320, 640),
        textScale: 1.3,
        pendingRing: const AlarmRingPayload(
          alarmId: 'alarm-v2-morning',
          formattedTime: '06:30',
          mode: AlarmMode.challenge,
          label: 'Dậy ôn Toán',
          subjectCode: 'math',
        ),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey<String>('ring-open-question')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.enterText(
        find.byKey(const ValueKey<String>('popup-answer-field')),
        '6',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('popup-submit-text')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('popup-submit-text')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey<String>('nav-cafe')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey<String>('nav-me')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('me-open-settings-btn')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
