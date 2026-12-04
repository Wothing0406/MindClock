import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/mindclock_shell_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';

class _NoopCamera implements CameraCaptureGateway {
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async =>
      const CameraCaptureOutcome(status: CameraCaptureStatus.unavailable);
}

class _SpyAlarmScheduler extends UnboundAlarmSchedulerService {
  AlarmRingPayload? pendingRing;
  int armWatchdogCalls = 0;
  int retriggerCalls = 0;

  @override
  Future<AlarmRingPayload?> consumePendingRingLaunch() async {
    final AlarmRingPayload? current = pendingRing;
    pendingRing = null;
    return current;
  }

  @override
  Future<void> armChallengeWatchdog(String? alarmId) async {
    armWatchdogCalls += 1;
  }

  @override
  Future<void> retriggerChallengeAlarm(String? alarmId) async {
    retriggerCalls += 1;
  }
}

void main() {
  testWidgets(
    'T130: Khóa đúng Lớp 12 (không lọt Lớp 11), Đổi câu 2/2, Hết giờ 02:00 reo lại chuông & Vé Phá Chuông tối đa 1/1',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final _SpyAlarmScheduler scheduler = _SpyAlarmScheduler();
      final GuestWorkspaceViewModel gvm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: scheduler,
      );
      await gvm.initialize();

      final PersonalFlowViewModel pvm = PersonalFlowViewModel(
        authGateway: DebugFixtureAuthGateway(),
        repository: DebugFixturePersonalFlowRepository(),
        cameraGateway: _NoopCamera(),
        draftStore: OfflineTextDraftStore(store: store),
      );
      await pvm.initialize();
      await pvm.signIn(email: 'lop12iron@mindclock.vn', password: 'Password@123');
      await gvm.saveStudyProfile(
        const StudyProfile(
          alias: 'Quang 12A1',
          gradeLevel: 'Lớp 12',
          selectedSubjectCodes: <String>['TOAN'],
        ),
      );

      const AlarmConfig primary = AlarmConfig(
        id: 'primary_morning',
        hour: 5,
        minute: 45,
        enabled: true,
        mode: AlarmMode.challenge,
        subjectRule: AlarmSubjectRule.fixedSubject,
        subjectCode: 'TOAN',
        label: 'Báo thức Sáng Chính',
      );
      await gvm.saveAlarm(primary);

      // Giả lập chuông Sáng Chính reo
      scheduler.pendingRing = AlarmRingPayload(
        alarmId: 'primary_morning',
        formattedTime: '05:45',
        mode: AlarmMode.challenge,
        label: 'Báo thức Sáng Chính',
        subjectCode: 'TOAN',
        triggeredAtEpochMillis: DateTime.now().millisecondsSinceEpoch,
      );
      await gvm.refreshOsStatus();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: MindClockShellScreen(
            viewModel: gvm,
            personalViewModel: pvm,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Bấm Mở câu hỏi -> armChallengeWatchdog được gọi, hiện đếm ngược Còn 02:00, đúng Lớp 12, KHÔNG có nút Skip/Abandon miễn phí
      await tester.tap(find.byKey(const ValueKey<String>('ring-open-question')));
      await tester.pumpAndSettle();

      expect(scheduler.armWatchdogCalls, greaterThanOrEqualTo(1));
      expect(
        find.byKey(const ValueKey<String>('popup-countdown-timer')),
        findsOneWidget,
      );
      expect(find.textContaining('Còn 02:'), findsOneWidget);
      expect(find.text('Lớp 12'), findsWidgets);
      expect(
        pvm.currentQuestion!.prompt.toLowerCase().contains('cấp số cộng'),
        isFalse,
      );
      expect(
        find.byKey(const ValueKey<String>('popup-use-break-ticket')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('popup-no-free-skip-hint')),
        findsOneWidget,
      );

      // 2. Đổi câu khác tối đa 2 lần cùng Lớp 12, không lặp lại câu cũ
      final String firstQId = pvm.currentQuestion!.questionId;
      expect(find.textContaining('còn 2/2'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('popup-reroll-question')),
      );
      await tester.pumpAndSettle();
      final String secondQId = pvm.currentQuestion!.questionId;
      expect(secondQId, isNot(equals(firstQId)));
      expect(pvm.currentQuestion!.gradeBand, 'Lớp 12');
      expect(find.textContaining('còn 1/2'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('popup-reroll-question')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('còn 0/2'), findsOneWidget);
      expect(pvm.rerollsRemaining, 0);

      // 3. Để hết 120 giây (02:00) không giải -> chuông báo thức bật nổ lại toàn màn hình!
      await tester.pump(const Duration(seconds: 121));
      await tester.pumpAndSettle();
      expect(scheduler.retriggerCalls, 1);
      expect(
        find.byKey(const ValueKey<String>('ring-open-question')),
        findsOneWidget,
      );

      // 4. Kiểm chứng giới hạn tối đa 1/1 Vé Phá Chuông trong túi & dùng Vé Phá Chuông tắt chuông (0 Chuỗi)
      await gvm.applyRemoteWalletSnapshot(<String, dynamic>{
        'coins': 220,
        'stars': 5,
        'breakTickets': 0,
      });
      final String? buy1 = await gvm.buyBreakTicketWithCoins();
      expect(buy1, isNull);
      expect(gvm.cafeEconomy.breakTickets, 1);
      expect(gvm.cafeEconomy.cafeCoins, 120);

      // Mua tờ thứ 2 bị chặn ngay lập tức (tối đa 1/1)
      final String? buy2 = await gvm.buyBreakTicketWithCoins();
      expect(buy2, isNotNull);
      expect(gvm.cafeEconomy.breakTickets, 1);
      expect(gvm.cafeEconomy.cafeCoins, 120);

      // Mở lại câu hỏi từ màn chuông reo -> lúc này có 1/1 Vé Phá Chuông nên hiện nút Dùng Vé Phá Chuông
      await tester.tap(find.byKey(const ValueKey<String>('ring-open-question')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('popup-use-break-ticket')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('popup-use-break-ticket')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('popup-use-break-ticket')),
      );
      await tester.pumpAndSettle();

      // Chuông tắt sạch, Vé Phá Chuông về 0/1, KHÔNG được cộng Chuỗi hay Xu thưởng sáng
      expect(
        find.byKey(const ValueKey<String>('morning-question-popup-dialog')),
        findsNothing,
      );
      expect(gvm.cafeEconomy.breakTickets, 0);
      expect(gvm.cafeEconomy.cafeCoins, 120);
      expect(gvm.hasCompletedAlarmToday, isFalse);
    },
  );
}
