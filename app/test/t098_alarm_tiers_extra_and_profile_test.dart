import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/domain/models/personal_flow_models.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/alarm_config_screen.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/me_guest_screen.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/mindclock_shell_screen.dart';
import 'package:mindclock_app/ui/features/guest_shell/widgets/circular_sleep_clock_picker.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';

class _TrackingPersonalRepository extends DebugFixturePersonalFlowRepository {
  @override
  bool get isDebugFixture => false;

  final List<String?> fetchedDifficulties = <String?>[];
  final List<String> fetchedModes = <String>[];

  @override
  Future<ChallengeQuestion> fetchNextChallenge({
    required String localDate,
    String? subjectCode,
    String mode = 'bank',
    String? difficulty,
  }) {
    fetchedDifficulties.add(difficulty);
    fetchedModes.add(mode);
    return super.fetchNextChallenge(
      localDate: localDate,
      subjectCode: subjectCode,
      mode: mode,
      difficulty: difficulty,
    );
  }
}

class _T098FakeAlarmScheduler extends UnboundAlarmSchedulerService {
  AlarmRingPayload? pendingRing;

  @override
  Future<AlarmRingPayload?> consumePendingRingLaunch() async => pendingRing;
}

class _T098NoopCamera implements CameraCaptureGateway {
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async {
    return const CameraCaptureOutcome(
      status: CameraCaptureStatus.unavailable,
      messageVi: 'Không dùng camera trong test này.',
    );
  }
}

void main() {
  group('T098 — 2 chế độ thử thách, chuông ngoài giờ dậy & Profile gọn', () {
    test('AlarmConfig json giữ tương thích challengeStyle và isExtraChallenge', () {
      const AlarmConfig cfg = AlarmConfig(
        id: 'extra:123',
        hour: 14,
        minute: 30,
        mode: AlarmMode.challenge,
        challengeStyle: AlarmChallengeStyle.miniQuiz,
        isExtraChallenge: true,
      );
      final AlarmConfig restored = AlarmConfig.fromJson(cfg.toJson());
      expect(restored.challengeStyle, AlarmChallengeStyle.miniQuiz);
      expect(restored.isExtraChallenge, isTrue);

      final AlarmConfig legacy = AlarmConfig.fromJson(const <String, dynamic>{
        'id': 'primary_morning',
        'hour': 6,
        'minute': 0,
        'mode': 'challenge',
      });
      expect(legacy.challengeStyle, AlarmChallengeStyle.quickQuestion);
      expect(legacy.isExtraChallenge, isFalse);
    });

    testWidgets(
      'TC-01 & TC-04: Đặt chuông ngoài thứ 2 tự gập vòng ngủ, chọn 1 đề ngắn >= 70% và lưu thành công',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final InMemoryKeyValueStore kv = InMemoryKeyValueStore();
        final GuestWorkspaceRepository repo = GuestWorkspaceRepository(store: kv);
        await repo.save(
          GuestWorkspace.initial().copyWith(
            alarms: const <AlarmConfig>[
              AlarmConfig(
                id: 'primary_morning',
                hour: 6,
                minute: 0,
                mode: AlarmMode.challenge,
              ),
            ],
          ),
        );

        final GuestWorkspaceViewModel vm = GuestWorkspaceViewModel(
          repository: repo,
          alarmScheduler: _T098FakeAlarmScheduler(),
        );
        await vm.initialize();

        bool saved = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: AlarmConfigScreen(
              viewModel: vm,
              onSaved: (_) => saved = true,
              onCancel: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Đã có chuông sáng -> thêm chuông mới tự coi là chuông ngoài giờ dậy và thu gọn vòng ngủ
        expect(find.byType(CircularSleepClockPicker), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('alarm-wake-suggestion-toggle')),
          findsOneWidget,
        );

        // Chọn dạng 1 đề ngắn >= 70% (+20 XP)
        await tester.tap(
          find.byKey(const ValueKey<String>('alarm-challenge-style-advanced')),
        );
        await tester.pump();

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('save-alarm-config')),
        );
        await tester.tap(find.byKey(const ValueKey<String>('save-alarm-config')));
        await tester.pumpAndSettle();

        expect(saved, isTrue);
        expect(vm.alarms.length, 2);
        final AlarmConfig created = vm.alarms.last;
        expect(created.id.startsWith('extra:'), isTrue);
        expect(created.isExtraChallenge, isTrue);
        expect(created.challengeStyle, AlarmChallengeStyle.miniQuiz);
      },
    );

    testWidgets(
      'TC-03: Sau khi xong chuông sáng, chuông ngoài isExtraChallenge vẫn hiện Mở câu hỏi & gửi difficulty=advanced',
      (WidgetTester tester) async {
        final DateTime now = DateTime(2026, 12, 3, 14, 0);
        final InMemoryKeyValueStore kv = InMemoryKeyValueStore();
        final GuestWorkspaceRepository repo = GuestWorkspaceRepository(store: kv);
        final _T098FakeAlarmScheduler scheduler = _T098FakeAlarmScheduler();
        final _TrackingPersonalRepository personalRepo = _TrackingPersonalRepository();

        final GuestWorkspaceViewModel preVm = GuestWorkspaceViewModel(
          repository: repo,
          alarmScheduler: scheduler,
          nowProvider: () => now,
        );
        await preVm.initialize();
        await preVm.saveStudyProfile(
          preVm.profile.copyWith(
            alias: 'Minh Khang',
            gradeLevel: 'Lớp 11',
            selectedSubjectCodes: const <String>['TOAN'],
          ),
        );
        await preVm.saveAlarm(
          const AlarmConfig(
            id: 'extra:afternoon_quiz',
            hour: 14,
            minute: 0,
            mode: AlarmMode.challenge,
            challengeStyle: AlarmChallengeStyle.miniQuiz,
            isExtraChallenge: true,
          ),
        );
        await preVm.markAlarmQuestionOpened(
          alarmId: 'primary_morning',
          subjectCode: 'TOAN',
        );
        await preVm.markAlarmOccurrenceCompleted(
          alarmId: 'primary_morning',
          sessionId: 's_morning',
        );
        expect(preVm.hasCompletedAlarmToday, isTrue);

        // Khởi động lại VM với chuông ngoài đang reo trong scheduler
        scheduler.pendingRing = const AlarmRingPayload(
          alarmId: 'extra:afternoon_quiz',
          formattedTime: '14:00',
          mode: AlarmMode.challenge,
          label: 'Ôn chiều',
          subjectCode: 'TOAN',
        );
        final GuestWorkspaceViewModel guestVm = GuestWorkspaceViewModel(
          repository: repo,
          alarmScheduler: scheduler,
          nowProvider: () => now,
        );
        await guestVm.initialize();

        final PersonalFlowViewModel pvm = PersonalFlowViewModel(
          authGateway: DebugFixtureAuthGateway(),
          repository: personalRepo,
          cameraGateway: _T098NoopCamera(),
          draftStore: OfflineTextDraftStore(store: kv),
          nowProvider: () => now,
        );
        await pvm.signIn(email: 't098@mindclock.vn', password: 'Password@123');

        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: MindClockShellScreen(
              viewModel: guestVm,
              personalViewModel: pvm,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Chuông ngoài giờ dậy KHÔNG bị khóa thành Tắt chuông -> vẫn hiện Mở câu hỏi
        expect(
          find.byKey(const ValueKey<String>('ring-open-question')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('ring-open-question')),
        );
        await tester.pumpAndSettle();

        expect(personalRepo.fetchedDifficulties, contains('advanced'));
        expect(personalRepo.fetchedModes, contains('bank'));
      },
    );

    testWidgets(
      'TC-05: MeGuestScreen hiển thị mốc Hạng kế tiếp & thẻ tóm tắt mất chuỗi/EXP/báo thức không overflow ở 320dp',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final GuestWorkspaceViewModel vm = GuestWorkspaceViewModel(
          repository: GuestWorkspaceRepository(store: InMemoryKeyValueStore()),
          alarmScheduler: const UnboundAlarmSchedulerService(),
        );
        await vm.initialize();

        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: Scaffold(
              body: MeGuestScreen(
                viewModel: vm,
                onEditProfileAndTimetable: () {},
                onResetGuestData: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('me-next-rank-hint')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('me-rules-summary-card')),
          findsOneWidget,
        );
        expect(find.textContaining('Còn 100 EXP lên hạng Bạc'), findsOneWidget);
        expect(find.textContaining('không trừ EXP, Cấp, Hạng'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
