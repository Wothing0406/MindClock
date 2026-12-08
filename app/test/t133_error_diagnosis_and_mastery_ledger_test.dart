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
  testWidgets(
    'T133: Phát hiện đúng lỗi sai từng phương án nhiễu, lưu Sổ tay Lỗi sai, bấm Sửa lỗi nhận +5 Xu và hiển thị Đã học được gì trên Hồ sơ',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 960);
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
          alias: 'Minh Thư 12A1',
          gradeLevel: 'Lớp 12',
          selectedSubjectCodes: <String>['TOAN', 'VAT_LY'],
        ),
      );

      final PersonalFlowViewModel pvm = PersonalFlowViewModel(
        authGateway: DebugFixtureAuthGateway(),
        repository: DebugFixturePersonalFlowRepository(),
        cameraGateway: _NoopCamera(),
        draftStore: OfflineTextDraftStore(store: store),
      );
      await pvm.initialize();
      await pvm.signIn(email: 'minhthu12@mindclock.vn', password: 'Password@123');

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

      // 1. Thẻ Rèn luyện & Sửa lỗi hôm nay xuất hiện ngay dưới Báo thức Sáng Chính
      expect(
        find.byKey(const ValueKey<String>('today-daily-diagnostic-card')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('today-start-diagnostic-btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('today-start-diagnostic-btn')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('diagnostic-practice-sheet')),
        findsOneWidget,
      );

      // 2. Cố tình chọn đáp án nhiễu -> Hiện hộp Phát hiện lỗi sai cụ thể!
      final DiagnosticQuestion activeQ =
          DiagnosticQuestionBank.lastGeneratedSet.first;
      final int wrongIdx = (activeQ.correctIndex + 1) % 4;
      await tester.ensureVisible(
        find.byKey(ValueKey<String>('diagnostic-option-$wrongIdx')),
      );
      await tester.tap(
        find.byKey(ValueKey<String>('diagnostic-option-$wrongIdx')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('diagnostic-error-card')),
        findsOneWidget,
      );
      expect(gvm.learningLedger.unresolvedMistakes.length, 1);
      final String savedTopicTitle =
          gvm.learningLedger.unresolvedMistakes.first.topicTitleVi;

      // Đóng sheet -> màn chính hiện nút Sửa 1 lỗi sai ngay (+5 Xu)
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-close-btn')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('today-fix-mistakes-btn')),
        findsOneWidget,
      );

      // 3. Bấm Sửa 1 lỗi sai ngay -> chọn đúng phương án chuẩn -> Khắc phục thành công +5 Xu!
      final int coinsBeforeFix = gvm.cafeEconomy.cafeCoins;
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('today-fix-mistakes-btn')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('today-fix-mistakes-btn')));
      await tester.pumpAndSettle();

      final int rightIdx =
          DiagnosticQuestionBank.lastGeneratedSet.first.correctIndex;
      await tester.ensureVisible(
        find.byKey(ValueKey<String>('diagnostic-option-$rightIdx')),
      );
      await tester.tap(
        find.byKey(ValueKey<String>('diagnostic-option-$rightIdx')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('diagnostic-correct-card')),
        findsOneWidget,
      );
      expect(gvm.learningLedger.unresolvedMistakes, isEmpty);
      expect(gvm.learningLedger.resolvedMistakeCount, 1);
      expect(gvm.cafeEconomy.cafeCoins, coinsBeforeFix + 5);

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-next-btn')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-next-btn')));
      await tester.pumpAndSettle();

      // 4. Chuyển sang Tab Hồ sơ (nav-me) -> Bảng Đã luyện tập & Học được những gì hiển thị rõ số câu, chuyên đề & lỗi đã sửa!
      await tester.tap(find.byKey(const ValueKey<String>('nav-me')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('me-learning-mastery-card')),
      );
      expect(
        find.byKey(const ValueKey<String>('me-learning-mastery-card')),
        findsOneWidget,
      );
      expect(find.text('2 câu'), findsOneWidget);
      expect(find.text('1 lỗi'), findsOneWidget);
      expect(
        find.textContaining(DiagnosticQuestion.cleanStudentUiText(savedTopicTitle)),
        findsWidgets,
      );
    },
  );

  test(
    'T133: Độ khó tăng dần theo ngày (Bậc 1 -> Bậc 4) và parse chuẩn đề sáng Hybrid Archetype Solver',
    () {
      expect(
        DiagnosticQuestionBank.computeProgressiveBand(
          streakDays: 0,
          totalPracticed: 0,
          accuracyPercent: 0,
        ).band,
        1,
      );
      expect(
        DiagnosticQuestionBank.computeProgressiveBand(
          streakDays: 3,
          totalPracticed: 6,
          accuracyPercent: 60,
        ).band,
        2,
      );
      expect(
        DiagnosticQuestionBank.computeProgressiveBand(
          streakDays: 7,
          totalPracticed: 15,
          accuracyPercent: 70,
        ).band,
        3,
      );
      expect(
        DiagnosticQuestionBank.computeProgressiveBand(
          streakDays: 14,
          totalPracticed: 30,
          accuracyPercent: 85,
        ).band,
        4,
      );

      final DiagnosticQuestion parsed = DiagnosticQuestion.fromMorningDeckJson(
        <String, dynamic>{
          'questionId': 'md-12-toan-b3-abc123',
          'gradeBand': 'Lớp 12',
          'subjectCode': 'TOAN',
          'topicId': 'toan12-xac-suat-co-dieu-kien-bayes',
          'topicTitleVi': 'Xác suất toàn phần & Công thức Bayes',
          'difficultyBand': 3,
          'difficultyLabelVi': 'Bậc 3/4 · Vận dụng',
          'prompt':
              'Hộp I có 3 bi đỏ, 2 bi xanh; hộp II có 2 bi đỏ, 3 bi xanh. Chọn ngẫu nhiên 1 hộp rồi lấy 1 bi, xác suất lấy được bi đỏ là?',
          'options': <String>['1/2', '3/5', '2/5', '6/25'],
          'correctOptionIndex': 0,
          'optionMisconceptionsVi': <String>[
            'Chính xác: P(Đ) = 0.5*(3/5) + 0.5*(2/5) = 1/2.',
            'Lỗi sai: Chỉ tính xác suất ở hộp I mà quên nhân xác suất chọn hộp 1/2.',
            'Lỗi sai: Chỉ tính xác suất ở hộp II mà quên cộng nhánh hộp I.',
            'Lỗi sai: Nhân hai xác suất độc lập (3/5)*(2/5) thay vì cộng xác suất toàn phần.',
          ],
          'stepByStepFixVi':
              'Bước 1: P(H1)=P(H2)=1/2. Bước 2: P(Đ) = 1/2*(3/5) + 1/2*(2/5) = 1/2.',
          'keyFormulaVi':
              'Công thức xác suất toàn phần: cộng các nhánh xung khắc.',
        },
      );
      expect(parsed.difficultyBand, 3);
      expect(parsed.difficultyLabelVi, 'Bậc 3/4 · Vận dụng');
      expect(
        DiagnosticQuestionBank.evaluateChoice(parsed, 1).isCorrect,
        isFalse,
      );
      expect(
        DiagnosticQuestionBank.evaluateChoice(parsed, 1).misconceptionVi,
        contains('quên nhân xác suất chọn hộp'),
      );
      expect(
        DiagnosticQuestionBank.evaluateChoice(parsed, 0).isCorrect,
        isTrue,
      );
    },
  );
}
