import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/personal_api_client.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/diagnostic_question_bank.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/core/widgets/math_formula_text.dart';
import 'package:mindclock_app/ui/core/widgets/question_diagram_card.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/diagnostic_practice_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() {
    PersonalApiClient.setRuntimeOverrideUrl(null);
  });

  test('T170.1: PersonalApiClient rejects retired ieltsoasis.site host overrides', () {
    expect(PersonalApiClient.isRetiredApiHost('https://api.ieltsoasis.site'), isTrue);
    expect(PersonalApiClient.isRetiredApiHost('https://ieltsoasis.site/v1'), isTrue);
    expect(PersonalApiClient.isRetiredApiHost('https://mindclock.online'), isFalse);

    final bool okRetired =
        PersonalApiClient.setRuntimeOverrideUrl('https://api.ieltsoasis.site');
    expect(okRetired, isFalse);
    expect(PersonalApiClient.runtimeOverrideBaseUri, isNull);
    expect(PersonalApiClient.effectiveBaseUrlString, 'https://mindclock.online');
  });

  testWidgets(
    'T170.2 & T171.2: Flutter parametric LaTeX diagrams match cylinder_cone, function_graph, space_pyramid, and space_oxyz',
    (WidgetTester tester) async {
      final DiagnosticQuestion tankQ = DiagnosticQuestion.fromQd764Json(
        <String, dynamic>{
          'questionId': 't170_tank',
          'subject': 'TOAN',
          'examPart': 1,
          'questionFormat': 'MULTIPLE_CHOICE',
          'topic': 'vecto_khong_gian_oxyz',
          'topicTitleVi': 'Vectơ và hệ trục tọa độ trong không gian Oxyz',
          'stem':
              'Một bồn chứa nước gồm phần hình trụ bán kính r, chiều cao h và phần hình nón phía trên. Diện tích bề mặt là 120π m².',
          'options': <String>['3 m', '4 m', '5 m', '6 m'],
          'correctIndex': 1,
        },
      );
      expect(tankQ.effectiveDiagramKind, 'cylinder_cone');
      expect(
        tankQ.effectiveDiagramParams['constraintTex']?.toString(),
        contains(r'\pi'),
      );

      final DiagnosticQuestion ratQ = DiagnosticQuestion.fromQd764Json(
        <String, dynamic>{
          'questionId': 't171_rat',
          'subject': 'TOAN',
          'examPart': 1,
          'questionFormat': 'MULTIPLE_CHOICE',
          'stem':
              r'Cho hàm số $y = \frac{2x - 1}{x - 1}$ có đồ thị như hình vẽ. Tiệm cận đứng của đồ thị là:',
          'options': <String>['x = 1', 'x = 2', 'y = 1', 'y = 2'],
          'correctIndex': 0,
        },
      );
      expect(ratQ.effectiveDiagramKind, 'function_graph');
      expect(ratQ.effectiveDiagramParams['graphType'], 'rational');
      expect(ratQ.effectiveDiagramParams['xAsym'], 1.0);
      expect(ratQ.effectiveDiagramParams['yAsym'], 2.0);

      final DiagnosticQuestion pyrQ = DiagnosticQuestion.fromQd764Json(
        <String, dynamic>{
          'questionId': 't171_pyr',
          'subject': 'TOAN',
          'examPart': 1,
          'questionFormat': 'MULTIPLE_CHOICE',
          'stem':
              'Cho hình chóp S.ABCD có đáy ABCD là hình vuông cạnh a, SA vuông góc với đáy và SA = 2a.',
          'options': <String>['a³', '2a³', '2a³/3', 'a³/3'],
          'correctIndex': 2,
        },
      );
      expect(pyrQ.effectiveDiagramKind, 'space_pyramid');
      expect(pyrQ.effectiveDiagramParams['baseVertices'], <String>['A', 'B', 'C', 'D']);
      expect(pyrQ.effectiveDiagramParams['perpTarget'], 'A');

      final DiagnosticQuestion nonGeomQ = DiagnosticQuestion.fromQd764Json(
        <String, dynamic>{
          'questionId': 't170_prob',
          'subject': 'TOAN',
          'examPart': 1,
          'questionFormat': 'MULTIPLE_CHOICE',
          'topic': 'vecto_khong_gian_oxyz',
          'topicTitleVi': 'Mặt phẳng và không gian Oxyz',
          'stem':
              'Một nhà máy có hai dây chuyền sản xuất linh kiện với tỷ lệ lỗi 2% và 5%. Tính xác suất gặp linh kiện lỗi.',
          'options': <String>['0,03', '0,04', '0,05', '0,06'],
          'correctIndex': 0,
        },
      );
      expect(nonGeomQ.effectiveDiagramKind, isNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  QuestionDiagramCard(
                    kind: 'cylinder_cone',
                    titleVi: 'Mô hình bồn chứa trụ – nón',
                    params: tankQ.effectiveDiagramParams,
                  ),
                  QuestionDiagramCard(
                    kind: 'function_graph',
                    titleVi: 'Đồ thị hàm phân thức',
                    params: ratQ.effectiveDiagramParams,
                  ),
                  QuestionDiagramCard(
                    kind: 'space_pyramid',
                    titleVi: 'Hình chóp S.ABCD',
                    params: pyrQ.effectiveDiagramParams,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('diagnostic-question-diagram-card')),
        findsNWidgets(3),
      );
      expect(find.byType(Math), findsWidgets);
    },
  );

  testWidgets(
    '2025 Toán 12 applied diagrams: shaded_region (4 shapes) and solid_cross_section (2 shapes) render without error',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  QuestionDiagramCard(
                    kind: 'shaded_region',
                    titleVi: 'Bức tường nửa đường tròn và parabol',
                    params: <String, dynamic>{
                      'shape': 'wall_semicircle_parabola',
                      'width': 6,
                      'height': 3,
                      'halfSpan': 1.5,
                      'parabolaHeight': 2,
                      'unit': 'm',
                    },
                  ),
                  QuestionDiagramCard(
                    kind: 'shaded_region',
                    titleVi: 'Hình vuông hai parabol',
                    params: <String, dynamic>{
                      'shape': 'square_two_parabolas',
                      'side': 6,
                      'unit': 'm',
                    },
                  ),
                  QuestionDiagramCard(
                    kind: 'shaded_region',
                    titleVi: 'Hai đồ thị bậc ba',
                    params: <String, dynamic>{
                      'shape': 'two_cubic_ratio',
                      'roots': <int>[-4, -1, 4],
                    },
                  ),
                  QuestionDiagramCard(
                    kind: 'shaded_region',
                    titleVi: 'Logo hai parabol',
                    params: <String, dynamic>{
                      'shape': 'dual_parabola_eye',
                      'halfSpan': 3,
                      'topY': 2,
                      'bottomY': -1,
                      'unit': 'm',
                    },
                  ),
                  QuestionDiagramCard(
                    kind: 'solid_cross_section',
                    titleVi: 'Thiết diện tam giác đều',
                    params: <String, dynamic>{
                      'shape': 'equilateral_cross_section',
                      'radius': 2,
                      'unit': 'cm',
                    },
                  ),
                  QuestionDiagramCard(
                    kind: 'solid_cross_section',
                    titleVi: 'Ly parabol tròn xoay',
                    params: <String, dynamic>{
                      'shape': 'paraboloid_cup',
                      'diameter': 8,
                      'height': 10,
                      'fillFraction': 0.25,
                      'unit': 'cm',
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('diagnostic-question-diagram-card')),
        findsNWidgets(6),
      );
      expect(find.byType(Math), findsWidgets);
    },
  );

  testWidgets(
    'T171.1: Tapping Tạo đề ngay enters a dedicated fullscreen exam room without setup clutter',
    (WidgetTester tester) async {
      final GuestWorkspaceViewModel wvm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: InMemoryKeyValueStore()),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await wvm.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                return Center(
                  child: FilledButton(
                    key: const ValueKey<String>('open-practice-trigger'),
                    onPressed: () {
                      showDiagnosticPracticeSheet(
                        context: context,
                        workspaceViewModel: wvm,
                        initialSubjectCode: 'TOAN',
                      );
                    },
                    child: const Text('Mở luyện đề'),
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('open-practice-trigger')),
      );
      await tester.pumpAndSettle();

      // 1. Setup sheet opens first
      expect(
        find.byKey(const ValueKey<String>('android-exam-setup-sheet')),
        findsOneWidget,
      );
      expect(find.textContaining('Cấu hình bộ đề'), findsOneWidget);

      // 2. Tap Tạo đề ngay -> enters dedicated fullscreen exam room!
      final Finder createBtn = find.byKey(
        const ValueKey<String>('android-create-enter-exam-room-btn'),
      );
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      expect(
        find.byKey(const ValueKey<String>('android-dedicated-exam-room-page')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('diagnostic-dedicated-arena-hud')),
        findsOneWidget,
      );
      // Zero setup subject chips left above the question inside the dedicated room
      expect(
        find.byKey(const ValueKey<String>('diag-subj-TOAN')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'T172.1: MathFormulaText renders multi-line steps cleanly and Setup Sheet exposes Học kì 1 pacing chip',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const Scaffold(
            body: MathFormulaText(
              'Bước 1: Ta có V_trụ = πR²h.\nBước 2: Giải đạo hàm V\'(h) = 0 được h = 4.',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Column), findsWidgets);
      expect(find.textContaining('Bước 1:'), findsOneWidget);
      expect(find.textContaining('Bước 2:'), findsOneWidget);

      final GuestWorkspaceViewModel wvm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: InMemoryKeyValueStore()),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await wvm.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                return FilledButton(
                  key: const ValueKey<String>('open-t172-setup'),
                  onPressed: () {
                    showDiagnosticPracticeSheet(
                      context: context,
                      workspaceViewModel: wvm,
                      initialSubjectCode: 'TOAN',
                    );
                  },
                  child: const Text('Mở cấu hình'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey<String>('open-t172-setup')));
      await tester.pumpAndSettle();

      final Finder hk1Chip = find.byKey(
        const ValueKey<String>('setup-pacing-hk1'),
      );
      expect(hk1Chip, findsOneWidget);
      await tester.ensureVisible(hk1Chip);
      await tester.tap(hk1Chip);
      await tester.pumpAndSettle();
    },
  );
}

