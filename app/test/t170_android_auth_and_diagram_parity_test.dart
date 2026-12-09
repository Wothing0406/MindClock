import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/services/personal_api_client.dart';
import 'package:mindclock_app/domain/services/diagnostic_question_bank.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/core/widgets/question_diagram_card.dart';

void main() {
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
    'T170.2: Flutter diagram parity — cylinder_cone never resolves to space_oxyz and renders cleanly',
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
          home: const Scaffold(
            body: QuestionDiagramCard(
              kind: 'cylinder_cone',
              titleVi: 'Mô hình bồn chứa trụ – nón',
            ),
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey<String>('diagnostic-question-diagram-card')),
        findsOneWidget,
      );
    },
  );
}
