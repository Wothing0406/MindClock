import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_hub_screen.dart';
import 'package:mindclock_app/ui/shared/leaderboard_titles_card.dart';
import 'package:mindclock_app/ui/shared/topic_selector_bar.dart';

void main() {
  Widget wrap(Widget child, {double width = 360}) {
    return MaterialApp(
      theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[MindClockTheme.light]),
      home: MediaQuery(
        data: MediaQueryData(size: Size(width, 800)),
        child: Scaffold(body: child),
      ),
    );
  }

  testWidgets('TopicSelectorBar renders Grades 10-12 and separates CONG_NGHE_CN/NN', (WidgetTester tester) async {
    int grade = 12;
    String subj = 'TOAN';
    String topic = 'khao_sat_ham_so';

    await tester.pumpWidget(
      wrap(
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return SingleChildScrollView(
              child: TopicSelectorBar(
                gradeLevel: grade,
                subjectCode: subj,
                topicId: topic,
                onGradeChanged: (int g) => setState(() => grade = g),
                onSubjectChanged: (String s) => setState(() => subj = s),
                onTopicChanged: (String t) => setState(() => topic = t),
              ),
            );
          },
        ),
      ),
    );

    expect(TopicSelectorBar.allSubjects.length, greaterThanOrEqualTo(12));
    expect(TopicSelectorBar.allSubjects.any((s) => s.code == 'CONG_NGHE_CN'), isTrue);
    expect(TopicSelectorBar.allSubjects.any((s) => s.code == 'CONG_NGHE_NN'), isTrue);
    expect(find.byKey(const ValueKey<String>('topic-grade-10')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('topic-grade-11')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('topic-grade-12')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('topic-grade-11')));
    await tester.pumpAndSettle();
    expect(grade, 11);
  });

  testWidgets('LeaderboardTitlesCard switches 5 tabs and equips unlocked title', (WidgetTester tester) async {
    String? equipped;
    await tester.pumpWidget(
      wrap(
        SingleChildScrollView(
          child: LeaderboardTitlesCard(
            selfAlias: 'Minh Thư 12A',
            selfStreakDays: 5,
            selfBossWins: 1,
            selfPoints: 180,
            onEquipTitle: (TitleBadgeOption t) => equipped = t.titleId,
          ),
        ),
      ),
    );

    for (final String tab in <String>['weekly', 'monthly', 'streak', 'boss', 'subject']) {
      await tester.tap(find.byKey(ValueKey<String>('lb-tab-$tab')));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const ValueKey<String>('equip-title-sao_binh_minh')));
    await tester.pumpAndSettle();
    expect(equipped, 'sao_binh_minh');
  });

  testWidgets('CafeHubScreen renders T223 parity cards cleanly at 360dp without jargon', (WidgetTester tester) async {
    await tester.pumpWidget(
      wrap(
        const CafeHubScreen(
          cafeSettings: CafeGraphicsSettings(),
          gradeLevel: 'Lớp 12',
          initialSubjectCode: 'TOAN',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('t223-topic-selector-bar')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('t223-story-boss-summary-card')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('t223-leaderboard-titles-card')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
