import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/domain/services/diagnostic_question_bank.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/core/widgets/question_diagram_card.dart';

DiagnosticQuestion _q({
  String subject = 'TOAN',
  required String prompt,
  String? diagramKind,
  Map<String, dynamic>? diagramParams,
}) {
  return DiagnosticQuestion(
    id: 'q_t221',
    subjectCode: subject,
    subjectLabelVi: subject,
    gradeBand: 'Lớp 12',
    topicId: 't_t221',
    topicTitleVi: 'Kiểm thử sơ đồ',
    prompt: prompt,
    stepByStepFixVi: '',
    keyFormulaVi: '',
    diagramKind: diagramKind,
    diagramParams: diagramParams,
  );
}

void main() {
  test('T221 Flutter: strict subject lock blocks cross-subject explicit & inferred specs', () {
    expect(
      _q(
        subject: 'HOA_HOC',
        prompt: 'Đun nóng tristearin với NaOH.',
        diagramKind: 'heating_curve',
        diagramParams: const <String, dynamic>{'tStart': 20, 'tEnd': 100},
      ).effectiveDiagramKind,
      isNull,
    );
    expect(
      _q(
        subject: 'HOA_HOC',
        prompt: 'Một bồn hóa chất hình trụ có bán kính r = 2 m.',
      ).effectiveDiagramKind,
      isNull,
    );
    expect(
      _q(
        subject: 'CONG_NGHE_CN',
        prompt: 'Đất trồng lúa có pH = 4,2.',
      ).effectiveDiagramKind,
      isNull,
    );
    expect(
      _q(
        subject: 'CONG_NGHE_NN',
        prompt: 'Mạch điện 3 pha nối sao có điện áp dây Ud = 380 V.',
      ).effectiveDiagramKind,
      isNull,
    );
    expect(
      _q(
        subject: 'VAT_LY',
        prompt: 'Cho hình chóp S.ABCD.',
      ).effectiveDiagramKind,
      isNull,
    );
    expect(
      QuestionDiagramCard.isDiagramAllowedForSubject('heating_curve', 'HOA_HOC'),
      isFalse,
    );
    expect(
      QuestionDiagramCard.isDiagramAllowedForSubject('ph_scale_bar', 'CONG_NGHE_CN'),
      isFalse,
    );
    expect(
      QuestionDiagramCard.isDiagramAllowedForSubject('three_phase_circuit', 'CONG_NGHE_NN'),
      isFalse,
    );
    expect(
      QuestionDiagramCard.isDiagramAllowedForSubject('unknown_bogus', 'TOAN'),
      isFalse,
    );
  });

  test('T221 Flutter: default needs_image=false for plain algebra & concept questions', () {
    expect(_q(subject: 'TOAN', prompt: 'Giải phương trình 2^x = 8.').effectiveDiagramKind, isNull);
    expect(_q(subject: 'TOAN', prompt: 'Tính đạo hàm của hàm số y = sin(2x).').effectiveDiagramKind, isNull);
    expect(_q(subject: 'CONG_NGHE_CN', prompt: 'Diode thuộc nhóm linh kiện điện tử cơ bản nào?').effectiveDiagramKind, isNull);
    expect(_q(subject: 'VAT_LY', prompt: 'Nhiệt dung riêng có đơn vị là gì?').effectiveDiagramKind, isNull);
    expect(_q(subject: 'VAT_LY', prompt: 'Công thức tính từ thông qua khung dây kín?').effectiveDiagramKind, isNull);
    expect(_q(subject: 'TOAN', prompt: 'Trong không gian Oxyz, vectơ đơn vị là gì?').effectiveDiagramKind, isNull);
  });

  test('T221 Flutter: parses fraction cubic BBT, rational BBT, SB⊥(ABCD), \\cos phase φ, RLC vector, DC & E°_Zn2+/Zn', () {
    final DiagnosticQuestion fracQ = _q(
      subject: 'TOAN',
      prompt: r'Lập bảng biến thiên của hàm số $y = \frac{1}{3}x^3 - x^2 + 2$.',
    );
    expect(fracQ.effectiveDiagramKind, 'variation_table');
    expect(fracQ.effectiveDiagramParams['aSign'], 1);
    expect(fracQ.effectiveDiagramParams['x1'], '0');
    expect(fracQ.effectiveDiagramParams['x2'], '2');

    final DiagnosticQuestion negQ = _q(
      subject: 'TOAN',
      prompt: r'Lập bảng biến thiên của hàm số $y = -x^3 + 3x^2 - 1$.',
    );
    expect(negQ.effectiveDiagramParams['aSign'], -1);

    final DiagnosticQuestion ratBbt = _q(
      subject: 'TOAN',
      prompt: r'Xét tính đơn điệu và lập bảng biến thiên hàm số $y = \frac{2x + 1}{x - 1}$.',
    );
    expect(ratBbt.effectiveDiagramKind, 'variation_table');
    expect(ratBbt.effectiveDiagramParams['tableType'], 'rational');
    expect(ratBbt.effectiveDiagramParams['adSign'], -1);

    final DiagnosticQuestion pyrQ = _q(
      subject: 'TOAN',
      prompt: 'Cho hình chóp S.ABCD có đáy là hình vuông cạnh a, SB ⊥ (ABCD), SB = 2a,.',
    );
    expect(pyrQ.effectiveDiagramKind, 'space_pyramid');
    expect(pyrQ.effectiveDiagramParams['perpTarget'], 'B');
    expect(pyrQ.effectiveDiagramParams['altitudeLabel'], 'SB = 2a');

    final DiagnosticQuestion hwQ = _q(
      subject: 'VAT_LY',
      prompt: r'Một vật dao động điều hòa có phương trình $x = 6\cos(4\pi t + \frac{\pi}{3})$ (cm).',
    );
    expect(hwQ.effectiveDiagramKind, 'harmonic_wave');
    expect((hwQ.effectiveDiagramParams['phaseRad'] as double), closeTo(3.14159 / 3, 0.01));

    final DiagnosticQuestion rlcQ = _q(
      subject: 'VAT_LY',
      prompt: 'Cho mạch RLC nối tiếp có R = 40 Ω, Z_L = 80 Ω, Z_C = 50 Ω. Tính tổng trở.',
    );
    expect(rlcQ.effectiveDiagramKind, 'rlc_vector_diagram');

    final DiagnosticQuestion dcQ = _q(
      subject: 'VAT_LY',
      prompt: 'Mạch điện một chiều gồm nguồn có suất điện động E = 12 V, điện trở trong r = 1 Ω mắc nối tiếp R_1 = 3 Ω, R_2 = 2 Ω.',
    );
    expect(dcQ.effectiveDiagramKind, 'dc_circuit');

    final DiagnosticQuestion ecQ = _q(
      subject: 'HOA_HOC',
      prompt: 'Pin điện hóa tạo bởi E°_Zn2+/Zn = -0,76 V và E°_Cu2+/Cu = +0,34 V. Tính suất điện động chuẩn.',
    );
    expect(ecQ.effectiveDiagramKind, 'electrochem_cell');
    expect(ecQ.effectiveDiagramParams['anodeMetal'], 'Zn');
    expect(ecQ.effectiveDiagramParams['cathodeMetal'], 'Cu');
  });

  testWidgets('T221 Flutter: QuestionDiagramCard renders new kinds and hides wrong-subject / unknown',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MindClockTheme.buildThemeData(),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: <Widget>[
                QuestionDiagramCard(
                  kind: 'heating_curve',
                  subjectCode: 'HOA_HOC',
                  params: <String, dynamic>{'tStart': 20, 'tEnd': 100},
                ),
                QuestionDiagramCard(
                  kind: 'unknown_bogus',
                  subjectCode: 'TOAN',
                  params: <String, dynamic>{'foo': 1},
                ),
                QuestionDiagramCard(
                  kind: 'rlc_vector_diagram',
                  subjectCode: 'VAT_LY',
                  params: <String, dynamic>{'rVal': 40, 'zlVal': 80, 'zcVal': 50, 'zVal': 50, 'phiDeg': 37},
                ),
                QuestionDiagramCard(
                  kind: 'dc_circuit',
                  subjectCode: 'VAT_LY',
                  params: <String, dynamic>{'connection': 'series', 'emfVal': 12, 'rInternal': 1, 'r1Val': 3, 'r2Val': 2},
                ),
                QuestionDiagramCard(
                  kind: 'wave_circuit',
                  subjectCode: 'VAT_LY',
                  params: <String, dynamic>{'rTex': 'R', 'lTex': 'L', 'cTex': 'C'},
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
  });
}
