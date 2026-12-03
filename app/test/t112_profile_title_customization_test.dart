import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/models/auth_session.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/me_guest_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';

class _TestAuthGateway extends DebugFixtureAuthGateway {
  @override
  bool get isDebugFixture => false;

  @override
  Future<AuthSession> loadSavedSession() async => const AuthSession(
        status: AuthStatus.authenticated,
        uid: 'u_t112',
        email: 't112@mindclock.vn',
        idToken: 'tok_t112',
        isDebugFixture: false,
      );
}

class _TestCam implements CameraCaptureGateway {
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async =>
      const CameraCaptureOutcome(status: CameraCaptureStatus.unavailable);
}

class _TrackingCustomizationRepo extends DebugFixturePersonalFlowRepository {
  @override
  bool get isDebugFixture => false;

  String? savedTitleId;
  String? savedBadgeId;
  String? savedAlias;

  @override
  Future<void> syncProfileCustomization({
    String? alias,
    String? gradeLevel,
    String? goalLabel,
    String? equippedTitleId,
    String? equippedBadgeId,
  }) async {
    savedAlias = alias;
    savedTitleId = equippedTitleId;
    savedBadgeId = equippedBadgeId;
  }
}

void main() {
  testWidgets(
      'T112 MeGuestScreen mở sheet Tuỳ chỉnh Danh hiệu & Huy hiệu ở 320dp 200%',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final InMemoryKeyValueStore store = InMemoryKeyValueStore();
    final GuestWorkspaceViewModel gwVm = GuestWorkspaceViewModel(
      repository: GuestWorkspaceRepository(store: store),
      alarmScheduler: const UnboundAlarmSchedulerService(),
    );
    await gwVm.initialize();
    await gwVm.saveStudyProfile(
      const StudyProfile(
        alias: 'An Nhiên 11A',
        avatarId: 'sunrise',
        gradeLevel: 'Lớp 11',
        selectedSubjectCodes: <String>['TOAN'],
        goalLabel: 'Ôn thi 8.5+',
      ),
    );

    final _TrackingCustomizationRepo repo = _TrackingCustomizationRepo();
    final PersonalFlowViewModel pVm = PersonalFlowViewModel(
      authGateway: _TestAuthGateway(),
      repository: repo,
      cameraGateway: _TestCam(),
      draftStore: OfflineTextDraftStore(store: store),
    );
    await pVm.initialize();
    await pVm.loadProfileShowcase();

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 760),
          textScaler: TextScaler.linear(2.0),
        ),
        child: MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: MeGuestScreen(
              viewModel: gwVm,
              personalViewModel: pVm,
              onEditProfileAndTimetable: () {},
              onResetGuestData: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('me-equipped-badge-img')),
        findsOneWidget);
    final Finder btn =
        find.byKey(const ValueKey<String>('me-customize-title-btn'));
    expect(btn, findsOneWidget);
    await tester.ensureVisible(btn);
    await tester.tap(btn);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('customizer-alias-input')),
      'An Nhiên Pro',
    );
    final Finder titleChip =
        find.byKey(const ValueKey<String>('customizer-title-si_tu_thpt'));
    await tester.ensureVisible(titleChip);
    await tester.tap(titleChip);
    await tester.pump();

    final Finder saveBtn =
        find.byKey(const ValueKey<String>('customizer-save-btn'));
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(repo.savedAlias, 'An Nhiên Pro');
    expect(repo.savedTitleId, 'si_tu_thpt');
    expect(repo.savedBadgeId, 'tan_binh');
    expect(tester.takeException(), isNull);
  });
}
