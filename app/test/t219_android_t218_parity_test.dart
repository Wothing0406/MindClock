import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/core/widgets/math_formula_text.dart';
import 'package:mindclock_app/ui/core/widgets/question_diagram_card.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/wellbeing_and_review_card.dart';

void main() {
  test('T219 AC-1: MathFormulaText repairs corrupted LaTeX tokens', () {
    const String broken =
        'Bước 1: \$n =\nrac{17,8}{890} = 0,02 ext{ kmol}\$. \$m_{ext{NaOH}} = 0,06imes40\$';
    final String repaired = MathFormulaText.repairCorruptedLatex(broken);
    expect(repaired, contains(r'\frac{17,8}{890}'));
    expect(repaired, contains(r'\text{ kmol}'));
    expect(repaired, contains(r'\text{NaOH}'));
    expect(repaired, contains(r'\times'));
    final List<MathTextSegment> segs = MathFormulaText.tokenizeSegments(broken);
    expect(
      segs.any((MathTextSegment s) =>
          s.kind == MathSegmentKind.latex &&
          s.content.contains(r'\frac{17,8}{890}')),
      isTrue,
    );
  });

  test('T219 AC-2: Chemistry tristearin question never infers Physics heating_curve', () {
    final res = QuestionDiagramCard.inferFromPrompt(
      'Đun nóng 17,8 kg tristearin với dung dịch NaOH vừa đủ để sản xuất xà phòng.',
      subjectCode: 'HOA_HOC',
    );
    expect(res, isNull);

    final phys = QuestionDiagramCard.inferFromPrompt(
      'Đun nóng 2 kg nước từ 20°C đến 100°C biết nhiệt dung riêng c = 4200 J/(kg.K).',
      subjectCode: 'VAT_LY',
    );
    expect(phys, isNotNull);
    expect(phys!.kind, 'heating_curve');
  });

  testWidgets('T219 AC-3: WellbeingAndReviewCard removes orphan Ý a-d toy block and keeps 1-tap presets',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: const <ThemeExtension<dynamic>>[MindClockTheme.light],
        ),
        home: const Scaffold(
          body: SingleChildScrollView(child: WellbeingAndReviewCard()),
        ),
      ),
    );
    expect(find.text('Giờ đi ngủ & kế hoạch tối'), findsOneWidget);
    expect(find.text('Đặt máy xa giường'), findsOneWidget);
    expect(find.text('Ưu tiên ôn ý yếu (Đúng/Sai 4 ý)'), findsNothing);
    expect(find.text('Mơ hồ'), findsNothing);

    await tester.tap(find.text('Đặt máy xa giường'));
    await tester.pump();
    expect(find.textContaining('đặt máy xa giường và đi ngủ'), findsOneWidget);
  });
}
