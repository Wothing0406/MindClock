import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/ui/core/strings/app_strings.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/alarm_ring_screen.dart';

void main() {
  testWidgets(
    'T148: Challenge AlarmRingScreen hides emergency stop & snooze, mentions 15-minute auto-stop',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            extensions: const <ThemeExtension<dynamic>>[MindClockTheme.light],
          ),
          home: Scaffold(
            body: AlarmRingScreen(
              payload: const AlarmRingPayload(
                alarmId: 'primary_morning',
                formattedTime: '06:00',
                mode: AlarmMode.challenge,
                label: 'Báo thức Sáng Chính',
                subjectCode: 'TOAN',
                triggeredAtEpochMillis: 1700000000000,
              ),
              onOpenQuestion: () {},
              onEmergencyStop: () {},
              onSnooze5Min: () {},
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey<String>('ring-open-question')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('ring-dismiss-alarm')), findsNothing);
      expect(find.byKey(const ValueKey<String>('ring-snooze-5m')), findsNothing);
      expect(find.textContaining('Dừng khẩn cấp'), findsNothing);
      expect(find.textContaining('15 phút'), findsOneWidget);
      expect(AppStrings.challengeModeNotice.contains('Dừng khẩn cấp'), isFalse);
      expect(AppStrings.ringChallengeHint.contains('Dừng khẩn cấp'), isFalse);
      expect(AppStrings.ringEmergencyStop, 'Tắt chuông');
    },
  );
}
