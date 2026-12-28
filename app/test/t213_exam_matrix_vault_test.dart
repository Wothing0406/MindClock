import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/domain/models/exam_matrix_models.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/community/views/exam_matrix_vault_screen.dart';

void main() {
  test('ExamMatrixItem parses backend wire json and builds Godot host fragment', () {
    final ExamMatrixItem item = ExamMatrixItem.fromJson(<String, dynamic>{
      'id': 'mtx_1',
      'ownerUserId': 'u_1',
      'scope': 'personal',
      'trackKey': 'L12:TOAN',
      'subjectCode': 'TOAN',
      'subjectLabelVi': 'Toán',
      'gradeLevel': 'Lớp 12',
      'titleVi': 'Giữa kỳ II Toán 12',
      'sourceKind': 'image_ocr',
      'sourceCleaned': false,
      'alignmentScore': 88,
      'status': 'active',
      'bossTotalHp': 60,
      'bossRemainingHp': 30,
      'cells': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'c_done',
          'orderIndex': 0,
          'topicId': 'khao_sat_ham_so',
          'topicTitleVi': 'Khảo sát hàm số',
          'weightPoints': 2.0,
          'questionQuota': 2,
          'difficultyBand': 'medium',
          'verifyState': 'matched',
          'userConfirmed': true,
          'armorHp': 30,
          'armorRemaining': 0,
          'attemptsCount': 2,
          'correctCount': 2,
        },
        <String, dynamic>{
          'id': 'c_alive',
          'orderIndex': 1,
          'topicId': 'nguyen_ham_tich_phan',
          'topicTitleVi': 'Nguyên hàm - Tích phân',
          'weightPoints': 2.0,
          'questionQuota': 2,
          'difficultyBand': 'hard',
          'verifyState': 'matched',
          'userConfirmed': true,
          'armorHp': 30,
          'armorRemaining': 30,
          'attemptsCount': 0,
          'correctCount': 0,
        },
      ],
    });

    expect(item.armorRatio, 0.5);
    final Map<String, dynamic> frag = item.toGodotHostFragment();
    expect(frag['activeMatrixId'], 'mtx_1');
    final List<dynamic> topics = frag['activeMatrixTopics'] as List<dynamic>;
    expect((topics.first as Map<String, String>)['topicId'], 'nguyen_ham_tich_phan');
  });

  testWidgets('ExamMatrixVaultScreen shows sign-in prompt when apiClient is null',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: const <ThemeExtension<dynamic>>[MindClockTheme.light],
        ),
        home: const ExamMatrixVaultScreen(apiClient: null),
      ),
    );
    expect(find.text('Ma trận & Đề cương'), findsOneWidget);
    expect(
      find.textContaining('Bạn đăng nhập để tải đề cương'),
      findsOneWidget,
    );
  });
}
