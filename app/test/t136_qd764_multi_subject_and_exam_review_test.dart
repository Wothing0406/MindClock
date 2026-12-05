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
    'T136: Chuẩn cấu trúc đề đa môn QĐ 764/QĐ-BGDĐT (Sử/Địa/GDKT&PL đúng 2 phần có tư liệu, Tiếng Anh MCQ mới, Toán/KHTN đủ 3 phần) & tự nhảy năm thi mục tiêu',
    () {
      expect(
        DiagnosticQuestionBank.targetExamYear(now: DateTime(2026, 12, 5)),
        2027,
      );
      expect(
        DiagnosticQuestionBank.targetExamYear(now: DateTime(2027, 5, 20)),
        2027,
      );
      expect(
        DiagnosticQuestionBank.targetExamYear(now: DateTime(2027, 9, 5)),
        2028,
      );

      for (final String socialSubj in const <String>[
        'LICH_SU',
        'DIA_LY',
        'GDKT_PL',
      ]) {
        final List<DiagnosticQuestion> socialExam =
            DiagnosticQuestionBank.questionsFor(
          gradeBand: 'Lớp 12',
          subjectCode: socialSubj,
          limit: 3,
        );
        expect(
          socialExam.length,
          2,
          reason: '$socialSubj theo QĐ 764 chỉ gồm Phần I và Phần II',
        );
        expect(socialExam[0].examPart, 1);
        expect(socialExam[0].questionFormat, 'mcq');
        expect(socialExam[1].examPart, 2);
        expect(socialExam[1].questionFormat, 'true_false_4');
        expect(socialExam[1].contextPassageVi.isNotEmpty, isTrue);
        expect(
          socialExam.any((DiagnosticQuestion q) => q.examPart == 3),
          isFalse,
        );
      }

      final List<DiagnosticQuestion> engExam =
          DiagnosticQuestionBank.questionsFor(
        gradeBand: 'Lớp 12',
        subjectCode: 'TIENG_ANH',
        limit: 3,
      );
      expect(engExam.isNotEmpty, isTrue);
      for (final DiagnosticQuestion q in engExam) {
        expect(q.questionFormat, 'mcq');
        expect(q.contextPassageVi.isNotEmpty, isTrue);
      }
    },
  );

  testWidgets(
    'T136: Hiển thị Bảng Chữa Đề Chi Tiết (Điểm sai cốt lõi + Lời giải từng bước + Cách sửa tư duy) sau khi làm xong & Giải lại riêng câu sai',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 1080);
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

      // Cố tình làm SAI Câu 1 để kiểm tra phần chỉ điểm sai
      final List<DiagnosticQuestion> activeExam =
          DiagnosticQuestionBank.lastGeneratedSet;
      final int wrongOptIdx = (activeExam.first.correctIndex + 1) % 4;
      await tester.ensureVisible(
        find.byKey(ValueKey<String>('diagnostic-option-$wrongOptIdx')),
      );
      await tester.tap(
        find.byKey(ValueKey<String>('diagnostic-option-$wrongOptIdx')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('diagnostic-error-card')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-next-btn')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-next-btn')));
      await tester.pumpAndSettle();

      // Làm ĐÚNG Câu 2 (PHẦN II: Đ - S - Đ - S)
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

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-next-btn')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-next-btn')));
      await tester.pumpAndSettle();

      // Làm ĐÚNG Câu 3 (PHẦN III: Trả lời ngắn tối đa 4 ký tự = '18')
      final TextField shortInput = tester.widget<TextField>(
        find.byKey(const ValueKey<String>('diagnostic-short-input')),
      );
      expect(shortInput.maxLength, 4);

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

      // Bấm nút hoàn tất để mở BẢNG CHỮA ĐỀ CHI TIẾT
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-next-btn')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-next-btn')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('diagnostic-post-exam-review-screen')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('exam-review-card-0')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('exam-review-card-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('exam-review-card-2')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Điểm sai cốt lõi (Vì sao bạn nhầm):'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Lời giải & Cách làm chuẩn từng bước:'),
        findsNWidgets(3),
      );

      // Bấm "Giải Lại Riêng 1 Câu Sai Ngay" -> nạp lại đúng 1 câu vừa sai!
      final Finder retryBtn =
          find.byKey(const ValueKey<String>('exam-review-retry-wrong-btn'));
      await tester.ensureVisible(retryBtn);
      await tester.tap(retryBtn);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('diagnostic-post-exam-review-screen')),
        findsNothing,
      );
      expect(find.textContaining('Câu 1/1'), findsWidgets);
    },
  );
}
