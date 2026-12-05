import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/domain/services/diagnostic_question_bank.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/mindclock_shell_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';

class _NoopCamera implements CameraCaptureGateway {
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async =>
      const CameraCaptureOutcome(status: CameraCaptureStatus.unavailable);
}

void main() {
  test(
    'T135: Lịch phân phối chương trình Tháng 12 chuẩn Oxyz, xoá sạch câu tiệm cận lớp 1 và nâng bài ôn cũ lên Vận dụng (band >= 3)',
    () {
      final String decBanner = DiagnosticQuestionBank.currentCurriculumBannerVi(
        'Lớp 12',
        month: 12,
      );
      expect(decBanner, contains('Vectơ không gian'));
      expect(decBanner, contains('Oxyz'));

      for (final DiagnosticQuestion q in DiagnosticQuestionBank.catalog) {
        expect(q.prompt.contains('2x - 1)/(x + 3)'), isFalse);
        expect(q.prompt.contains('2x + 1)/(x - 3)'), isFalse);
        if (q.isReviewTopic) {
          expect(q.difficultyBand, greaterThanOrEqualTo(3));
        }
      }

      final List<DiagnosticQuestion> exam12 = DiagnosticQuestionBank.questionsFor(
        gradeBand: 'Lớp 12',
        subjectCode: 'TOAN',
        limit: 3,
      );
      expect(exam12.length, 3);
      expect(exam12[0].examPart, 1);
      expect(exam12[0].questionFormat, 'mcq');
      expect(exam12[1].examPart, 2);
      expect(exam12[1].questionFormat, 'true_false_4');
      expect(exam12[1].statements.length, 4);
      expect(exam12[2].examPart, 3);
      expect(exam12[2].questionFormat, 'short_answer');

      // Kiểm tra thang điểm Bộ GD&ĐT Phần II (0,1 / 0,25 / 0,5 / 1,0đ)
      final DiagnosticQuestion p2 = exam12[1];
      final List<bool> rightAll =
          p2.statements.map((DiagnosticStatement s) => s.isTrue).toList();
      expect(
        DiagnosticQuestionBank.evaluateTrueFalse4(p2, rightAll).scorePoints,
        1.0,
      );
      final List<bool> wrongOne = List<bool>.from(rightAll)..[3] = !rightAll[3];
      final DiagnosticEvaluation eval3 =
          DiagnosticQuestionBank.evaluateTrueFalse4(p2, wrongOne);
      expect(eval3.isCorrect, isFalse);
      expect(eval3.scorePoints, 0.5);
      expect(eval3.misconceptionVi, contains('d) Sai'));

      // Kiểm tra Phần III chấp nhận dấu phẩy/chấm và phát hiện bẫy sai số học
      final DiagnosticQuestion p3 = exam12[2];
      final String trapInput = p3.numericTrapsVi.keys.isNotEmpty
          ? p3.numericTrapsVi.keys.first
          : '9999';
      final DiagnosticEvaluation trapEval =
          DiagnosticQuestionBank.evaluateShortAnswer(p3, trapInput);
      expect(trapEval.isCorrect, isFalse);
      expect(
        DiagnosticQuestionBank.evaluateShortAnswer(
          p3,
          '${p3.shortAnswerCanonical},0',
        ).isCorrect,
        isTrue,
      );
    },
  );

  testWidgets(
    'T135: Giao diện Đề chuẩn THPT 3 Phần rõ chữ (PHẦN I -> PHẦN II Đúng/Sai a,b,c,d -> PHẦN III Trả lời ngắn)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 1020);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceViewModel gvm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await gvm.initialize();
      await gvm.saveStudyProfile(
        const StudyProfile(
          alias: 'Quang 12A1',
          gradeLevel: 'Lớp 12',
          selectedSubjectCodes: <String>['TOAN'],
        ),
      );

      final PersonalFlowViewModel pvm = PersonalFlowViewModel(
        authGateway: DebugFixtureAuthGateway(),
        repository: DebugFixturePersonalFlowRepository(),
        cameraGateway: _NoopCamera(),
        draftStore: OfflineTextDraftStore(store: store),
      );
      await pvm.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: MindClockShellScreen(
            viewModel: gvm,
            personalViewModel: pvm,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('today-start-diagnostic-btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('today-start-diagnostic-btn')),
      );
      await tester.pumpAndSettle();

      // --- PHẦN I: Trắc nghiệm 4 phương án (Sinh động đa chuyên đề) ---
      expect(find.textContaining('PHẦN I'), findsWidgets);
      final List<DiagnosticQuestion> activeExam =
          DiagnosticQuestionBank.lastGeneratedSet;
      final int rightOptIdx = activeExam.first.correctIndex;
      await tester.ensureVisible(
        find.byKey(ValueKey<String>('diagnostic-option-$rightOptIdx')),
      );
      await tester.tap(
        find.byKey(ValueKey<String>('diagnostic-option-$rightOptIdx')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('diagnostic-correct-card')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-next-btn')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-next-btn')));
      await tester.pumpAndSettle();

      // --- PHẦN II: Trắc nghiệm Đúng / Sai 4 mệnh đề a, b, c, d ---
      expect(find.textContaining('PHẦN II'), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('diagnostic-tf-row-0')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('diagnostic-tf-row-3')),
        findsOneWidget,
      );
      // Chọn đúng chuỗi Đ - S - Đ - S cho UAV Oxyz
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-tf-true-0')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-tf-true-0')));
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-tf-false-1')),
      );
      await tester
          .tap(find.byKey(const ValueKey<String>('diagnostic-tf-false-1')));
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-tf-true-2')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-tf-true-2')));
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-tf-false-3')),
      );
      await tester
          .tap(find.byKey(const ValueKey<String>('diagnostic-tf-false-3')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-submit-tf-btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('diagnostic-submit-tf-btn')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('diagnostic-correct-card')),
        findsOneWidget,
      );
      expect(find.textContaining('1,00 / 1,00 điểm'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-next-btn')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-next-btn')));
      await tester.pumpAndSettle();

      // --- PHẦN III: Trắc nghiệm Trả lời ngắn ---
      expect(find.textContaining('PHẦN III'), findsWidgets);
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-short-input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('diagnostic-short-input')),
        activeExam[2].shortAnswerCanonical,
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-submit-short-btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('diagnostic-submit-short-btn')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('diagnostic-correct-card')),
        findsOneWidget,
      );
      expect(find.textContaining('0,50 / 0,50 điểm (Phần III)'), findsOneWidget);
    },
  );
}
