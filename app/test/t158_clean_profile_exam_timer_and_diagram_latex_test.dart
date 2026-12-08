import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/diagnostic_question_bank.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/core/widgets/math_formula_text.dart';
import 'package:mindclock_app/ui/core/widgets/question_diagram_card.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/diagnostic_practice_sheet.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/me_guest_screen.dart';

void main() {
  testWidgets(
    'T158 TC-01: MeGuestScreen thu gọn 4 ô thống kê thành 1 thanh ngang mỏng, xoá nhãn thừa và không tràn ở 320dp @ 200%',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceViewModel wvm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await wvm.initialize();
      await wvm.saveStudyProfile(
        const StudyProfile(
          alias: 'Quang 12A1',
          gradeLevel: 'Lớp 12',
          selectedSubjectCodes: <String>['TOAN', 'VAT_LY', 'HOA_HOC'],
        ),
      );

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

      expect(find.textContaining('Phút tập trung MindClock'), findsNothing);
      expect(find.textContaining('Môn đang ôn:'), findsNothing);

      final Rect stat1 = tester.getRect(
        find.byKey(const ValueKey<String>('me-stat-practiced')),
      );
      final Rect stat4 = tester.getRect(
        find.byKey(const ValueKey<String>('me-stat-fixed-mistakes')),
      );
      // Ở màn 390dp chuẩn, cả 4 ô nằm gọn trên cùng 1 hàng ngang (cùng tung độ top)
      expect((stat1.top - stat4.top).abs(), lessThan(2.0));
      expect(stat1.height, lessThan(80.0));

      // Kiểm tra co giãn 2x2 gọn ở màn hẹp 320dp @ 200% không tràn viền
      tester.view.physicalSize = const Size(320, 780);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 780),
            textScaler: TextScaler.linear(2.0),
          ),
          child: MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: Scaffold(
              body: MeGuestScreen(
                viewModel: wvm,
                onEditProfileAndTimetable: () {},
                onResetGuestData: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'T158 TC-02: Chuẩn hóa KaTeX cho cả Hình vẽ (QuestionDiagramCard), Tọa độ điểm, Số khoa học, Ký hiệu hình học và Phân số đáp án',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  MathFormulaText(
                    'Cho △ABC có SA ⊥ (ABCD), góc 60°, điểm M(1; -2; 3) thuộc (Oxy), tốc độ ánh sáng 3·10^8 m/s, |v| = √6 và P = -3/5.',
                    key: ValueKey<String>('t158-rich-symbols'),
                  ),
                  MathFormulaText(
                    '-3/5',
                    key: ValueKey<String>('t158-pure-fraction-option'),
                  ),
                  MathFormulaText(
                    'Đúng 2/3 câu trong ngày',
                    key: ValueKey<String>('t158-count-ratio-not-latex-frac'),
                  ),
                  QuestionDiagramCard(
                    kind: 'space_oxyz',
                    promptContext:
                        'Đường thẳng đi qua A(2; 1; 5), điểm M(1; 2; 3) và có véc-tơ chỉ phương u = (1; -2; 2).',
                  ),
                  QuestionDiagramCard(
                    kind: 'space_pyramid',
                    promptContext: 'Cho hình chóp S.ABC có SH ⊥ (ABC).',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Dựng rất nhiều node KaTeX Math cho cả chữ, số, ký hiệu và nhãn trên 2 hình vẽ
      expect(find.byType(Math), findsAtLeastNWidgets(18));
      // Tỷ lệ đếm "2/3 câu" giữ nguyên chữ thường, không bị biến thành phân số LaTeX
      expect(find.text('Đúng 2/3 câu trong ngày'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'T158 TC-03: Luyện đề thoáng dễ nhìn + Đồng hồ Đếm giờ & Đốt giờ học thật (chặn giờ ảo AFK, giải thật cộng phút vào Hồ sơ)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceViewModel wvm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await wvm.initialize();
      expect(wvm.learningLedger.focusMinutes, 0);

      DateTime fakeNow = DateTime(2026, 12, 8, 21, 0, 0);
      const DiagnosticQuestion qOnly = DiagnosticQuestion(
        id: 'q_burn_1',
        subjectCode: 'TOAN',
        subjectLabelVi: 'Toán',
        gradeBand: 'Lớp 12',
        topicId: 'vecto_oxyz',
        topicTitleVi: 'Tọa độ không gian Oxyz',
        prompt:
            'Trong không gian Oxyz, khoảng cách từ M(1; 2; 3) đến mặt phẳng (Oxy) bằng:',
        options: <String>['3', '√14', '2√2', '-3/5'],
        correctIndex: 0,
        optionMisconceptionsVi: <String>[
          'Chính xác: d(M, (Oxy)) = |z_M| = 3.',
          'Nhầm với độ dài OM = √14.',
          'Nhầm công thức chiếu.',
          'Khoảng cách không thể âm.',
        ],
        stepByStepFixVi: 'Bước 1: Mặt phẳng (Oxy) có z = 0. Bước 2: d = |3| = 3.',
        keyFormulaVi: r'$d(M, (Oxy)) = |z_M|$',
        difficultyBand: 2,
        difficultyLabelVi: 'Thông hiểu',
      );

      // 1. Treo máy AFK 5 phút nhưng KHÔNG trả lời câu nào rồi bấm Đóng -> 0 phút ảo!
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: Builder(
              builder: (BuildContext ctx) => Center(
                child: ElevatedButton(
                  key: const ValueKey<String>('open-sheet-afk'),
                  onPressed: () => showDiagnosticPracticeSheet(
                    context: ctx,
                    workspaceViewModel: wvm,
                    nowProvider: () => fakeNow,
                    initialOverrideQuestions: const <DiagnosticQuestion>[qOnly],
                  ),
                  child: const Text('Mở'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey<String>('open-sheet-afk')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('practice-live-burn-timer-pill')),
        findsOneWidget,
      );
      expect(find.text('00:00'), findsOneWidget);

      fakeNow = fakeNow.add(const Duration(seconds: 150));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('02:30'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-close-btn')));
      await tester.pumpAndSettle();
      expect(wvm.learningLedger.focusMinutes, 0);

      // 2. Mở làm bài thật trong 65 giây -> nộp đúng & hoàn thành -> cộng +1 phút học thật vào Hồ sơ!
      await tester.tap(find.byKey(const ValueKey<String>('open-sheet-afk')));
      await tester.pumpAndSettle();

      // Tên chuyên đề chỉ xuất hiện đúng 1 lần (không bị lặp 2 lần như cũ)
      expect(
        find.byKey(const ValueKey<String>('practice-question-source-badge')),
        findsOneWidget,
      );

      fakeNow = fakeNow.add(const Duration(seconds: 65));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('01:05'), findsOneWidget);

      final Finder opt0 =
          find.byKey(const ValueKey<String>('diagnostic-option-0'));
      await tester.ensureVisible(opt0);
      await tester.tap(opt0);
      await tester.pumpAndSettle();

      expect(wvm.learningLedger.focusMinutes, 1);

      final Finder nextBtn =
          find.byKey(const ValueKey<String>('diagnostic-next-btn'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('exam-review-burned-minutes')),
        findsOneWidget,
      );
      expect(wvm.learningLedger.focusMinutes, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
