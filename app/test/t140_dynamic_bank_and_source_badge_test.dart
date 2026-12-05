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
import 'package:mindclock_app/ui/features/guest_shell/views/diagnostic_practice_sheet.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';

class _NoopCamera implements CameraCaptureGateway {
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async =>
      const CameraCaptureOutcome(status: CameraCaptureStatus.unavailable);
}

void main() {
  test(
    'T140: Kho Backup Động VNHSGE (17.054 mẫu) xoay vòng đa chuyên đề theo đúng Khối 10/11/12 & không bao giờ lặp câu cố định A(1; 0; 1)',
    () {
      final Set<String> topics12 = <String>{};
      final Set<String> prompts12 = <String>{};
      for (int i = 0; i < 12; i++) {
        final List<DiagnosticQuestion> set12 =
            DiagnosticQuestionBank.questionsFor(
          gradeBand: 'Lớp 12',
          subjectCode: 'TOAN',
          limit: 3,
        );
        expect(set12.length, 3);
        expect(set12[0].sourceLabelVi, contains('Bộ đề'));
        expect(set12[0].sourceLabelVi.contains('VNHSGE'), isFalse);
        expect(set12[0].prompt.contains('A(1; 0; 1), B(2; 1; 2)'), isFalse);
        topics12.add(set12[0].topicId);
        prompts12.add(set12[0].prompt);
      }
      expect(topics12.length, greaterThanOrEqualTo(4));
      expect(prompts12.length, greaterThanOrEqualTo(6));

      final List<DiagnosticQuestion> set11 =
          DiagnosticQuestionBank.questionsFor(
        gradeBand: 'Lớp 11',
        subjectCode: 'TOAN',
        limit: 3,
      );
      expect(set11[0].topicId, 'mu_va_logarit');

      final List<DiagnosticQuestion> set10 =
          DiagnosticQuestionBank.questionsFor(
        gradeBand: 'Lớp 10',
        subjectCode: 'TOAN',
        limit: 3,
      );
      expect(set10[0].topicId, 'ham_so_bac_hai_10');
    },
  );

  testWidgets(
    'T140: Bảng luyện đề hiển thị rõ Nhãn Nguồn Đề & nút Sinh đề mới đổi ngay sang bài tập khác',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 980);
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
          home: Scaffold(
            body: DiagnosticPracticeSheet(
              workspaceViewModel: gvm,
              personalViewModel: pvm,
              initialSubjectCode: 'TOAN',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('practice-question-source-badge')),
        findsOneWidget,
      );
      expect(find.textContaining('Nguồn đề:'), findsNothing);
      expect(find.textContaining('VNHSGE'), findsNothing);
      expect(find.textContaining('Gemini'), findsNothing);

      final String promptBefore =
          DiagnosticQuestionBank.lastGeneratedSet.first.prompt;
      await tester.tap(
        find.byKey(const ValueKey<String>('practice-regenerate-exam-btn')),
      );
      await tester.pumpAndSettle();
      final String promptAfter =
          DiagnosticQuestionBank.lastGeneratedSet.first.prompt;
      expect(promptAfter, isNot(equals(promptBefore)));
    },
  );
}
