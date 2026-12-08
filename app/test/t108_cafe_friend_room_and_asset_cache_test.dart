import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_community_repository.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/repositories/local_study_focus_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/domain/services/study_focus_bridge.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/mindclock_shell_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';
import 'package:mindclock_app/ui/features/study_focus/view_models/study_focus_view_model.dart';

class _T108NoopCamera implements CameraCaptureGateway {
  const _T108NoopCamera();

  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async {
    return const CameraCaptureOutcome(
      status: CameraCaptureStatus.unavailable,
      messageVi: 'Không dùng camera trong test T108.',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'T108 TC-01: Quán Cafe mở thẳng Sảnh phòng bạn bè, tìm phòng theo mã/tên, vào học và quay lại Quán Cafe',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceRepository repo =
          GuestWorkspaceRepository(store: store);
      final GuestWorkspaceViewModel guestVm = GuestWorkspaceViewModel(
        repository: repo,
        alarmScheduler: const UnboundAlarmSchedulerService(),
        nowProvider: () => DateTime(2026, 12, 4, 8, 30),
      );
      await guestVm.initialize();
      await guestVm.saveStudyProfile(
        const StudyProfile(
          alias: 'An Nhiên',
          gradeLevel: 'Lớp 11',
          selectedSubjectCodes: <String>['math', 'physics'],
          goalLabel: 'Ôn thi THPT',
        ),
      );
      await guestVm.saveAlarm(
        const AlarmConfig(
          id: 'alarm-t108',
          hour: 6,
          minute: 30,
          mode: AlarmMode.normal,
          subjectRule: AlarmSubjectRule.fixedSubject,
          subjectCode: 'math',
        ),
      );
      await guestVm.completeOnboardingAsLater(alarmOnly: false);

      final PersonalFlowViewModel personalVm = PersonalFlowViewModel(
        authGateway: DebugFixtureAuthGateway(),
        repository: DebugFixturePersonalFlowRepository(),
        cameraGateway: const _T108NoopCamera(),
        draftStore: OfflineTextDraftStore(store: store),
      );
      await personalVm.initialize();
      final StudyFocusViewModel studyVm = StudyFocusViewModel(
        repository: LocalStudyFocusRepository(store: store),
        bridge: const UnboundStudyFocusBridge(),
        enablePeriodicTicker: false,
        nowProvider: () => DateTime(2026, 12, 4, 8, 30),
      );
      await studyVm.initialize(
        ownerScopeKey: personalVm.authSession.ownerScopeKey,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: MindClockShellScreen(
            viewModel: guestVm,
            personalViewModel: personalVm,
            studyViewModel: studyVm,
            communityRepository: DebugFixtureCommunityRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('nav-cafe')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('cafe-open-friend-rooms')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-open-friend-rooms')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('study-community-hub-sheet')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('community-room-search-input')),
        'PHY11A',
      );
      await tester.pumpAndSettle();
      expect(find.text('Ôn Dao động cơ nâng cao'), findsOneWidget);
      expect(find.text('Cày đề Đạo hàm & Hàm số 11'), findsNothing);

      final Finder joinBtn =
          find.byKey(const ValueKey<String>('community-join-room_vat_ly_11'));
      await tester.ensureVisible(joinBtn);
      await tester.tap(joinBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('cafe-hub-screen')), findsOneWidget);
    },
  );
}
