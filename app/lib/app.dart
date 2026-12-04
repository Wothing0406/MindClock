import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'data/debug/debug_fixture_alarm_sync_gateway.dart';
import 'data/debug/debug_fixture_auth_gateway.dart';
import 'data/debug/debug_fixture_cafe_npc_gateway.dart';
import 'data/debug/debug_fixture_community_repository.dart';
import 'data/debug/debug_fixture_personal_flow_repository.dart';
import 'data/debug/debug_fixture_pvp_gateway.dart';
import 'data/debug/debug_fixture_study_ai_gateway.dart';
import 'data/repositories/guest_workspace_repository.dart';
import 'data/repositories/local_study_focus_repository.dart';
import 'data/repositories/remote_alarm_sync_gateway.dart';
import 'data/repositories/remote_cafe_npc_gateway.dart';
import 'data/repositories/remote_community_repository.dart';
import 'data/repositories/remote_personal_flow_repository.dart';
import 'data/repositories/remote_pvp_gateway.dart';
import 'data/repositories/remote_study_ai_gateway.dart';
import 'data/services/firebase_auth_gateway.dart';
import 'data/services/local_key_value_store.dart';
import 'data/services/method_channel_camera_gateway.dart';
import 'data/services/method_channel_media_picker_gateway.dart';
import 'data/services/method_channel_schedule_widget_bridge.dart';
import 'data/services/method_channel_study_focus_bridge.dart';
import 'data/services/offline_text_draft_store.dart';
import 'data/services/pending_alarm_event_store.dart';
import 'data/services/personal_api_client.dart';
import 'domain/services/alarm_scheduler_service.dart';
import 'domain/services/alarm_sync_gateway.dart';
import 'domain/services/auth_session_gateway.dart';
import 'domain/services/cafe_npc_gateway.dart';
import 'domain/services/camera_capture_gateway.dart';
import 'domain/services/community_repository.dart';
import 'domain/services/media_picker_gateway.dart';
import 'domain/services/personal_flow_repository.dart';
import 'domain/services/pvp_gateway.dart';
import 'domain/services/schedule_widget_bridge.dart';
import 'domain/services/study_ai_gateway.dart';
import 'domain/services/study_focus_bridge.dart';
import 'ui/core/theme/mindclock_theme.dart';
import 'ui/features/arena/view_models/solo_arena_view_model.dart';
import 'ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'ui/features/guest_shell/views/mindclock_shell_screen.dart';
import 'ui/features/personal_flow/view_models/personal_flow_view_model.dart';
import 'ui/features/study_focus/view_models/study_focus_view_model.dart';

const String _defaultProductionApiBaseUrl = 'https://api.ieltsoasis.site';
const String _envApiBaseUrl =
    String.fromEnvironment('MINDCLOCK_API_BASE_URL', defaultValue: '');
const String _envFirebaseWebApiKey = String.fromEnvironment(
  'MINDCLOCK_FIREBASE_WEB_API_KEY',
  defaultValue: 'AIzaSyA3t_iZR9YuWH2zazi-6zA8PllbQ_-a90Y',
);
const bool _envUseDebugFixture =
    bool.fromEnvironment('MINDCLOCK_DEBUG_FIXTURE', defaultValue: false);

class MindClockApp extends StatefulWidget {
  const MindClockApp({
    super.key,
    required this.repository,
    this.alarmScheduler,
    this.alarmSyncGateway,
    this.pendingAlarmEventStore,
    this.authGateway,
    this.personalRepository,
    this.communityRepository,
    this.pvpGateway,
    this.cameraGateway,
    this.mediaPickerGateway,
    this.draftStore,
    this.studyFocusBridge,
    this.scheduleWidgetBridge,
    this.studyAiGateway,
    this.cafeNpcGateway,
    this.arenaViewModel,
    this.studyNowProvider,
    this.enableStudyTicker = true,
  });

  final GuestWorkspaceRepository repository;
  final AlarmSchedulerService? alarmScheduler;
  final AlarmSyncGateway? alarmSyncGateway;
  final PendingAlarmEventStore? pendingAlarmEventStore;
  final AuthSessionGateway? authGateway;
  final PersonalFlowRepository? personalRepository;
  final CommunityRepository? communityRepository;
  final PvpGateway? pvpGateway;
  final CameraCaptureGateway? cameraGateway;
  final MediaPickerGateway? mediaPickerGateway;
  final OfflineTextDraftStore? draftStore;
  final StudyFocusBridge? studyFocusBridge;
  final ScheduleWidgetBridge? scheduleWidgetBridge;
  final StudyAiGateway? studyAiGateway;
  final CafeNpcGateway? cafeNpcGateway;
  final SoloArenaViewModel? arenaViewModel;
  final DateTime Function()? studyNowProvider;
  final bool enableStudyTicker;

  @override
  State<MindClockApp> createState() => _MindClockAppState();
}

class _MindClockAppState extends State<MindClockApp> {
  late final GuestWorkspaceViewModel _viewModel;
  late final PersonalFlowViewModel _personalViewModel;
  late final StudyFocusViewModel _studyFocusViewModel;
  late final SoloArenaViewModel _arenaViewModel;
  late final CommunityRepository _communityRepository;
  late final PvpGateway _pvpGateway;
  late final CafeNpcGateway _cafeNpcGateway;
  late final MediaPickerGateway _mediaPickerGateway;

  @override
  void initState() {
    super.initState();
    _mediaPickerGateway =
        widget.mediaPickerGateway ?? MethodChannelMediaPickerGateway();
    final LocalKeyValueStore kvStore = widget.repository.store;
    final AuthSessionGateway authGateway =
        widget.authGateway ?? createDefaultAuthGateway(store: kvStore);
    final PersonalApiClient sharedApiClient =
        createDefaultPersonalApiClient(authGateway: authGateway);

    final AlarmSyncGateway alarmSyncGateway = widget.alarmSyncGateway ??
        createDefaultAlarmSyncGateway(apiClient: sharedApiClient);
    final PendingAlarmEventStore pendingEventStore =
        widget.pendingAlarmEventStore ?? PendingAlarmEventStore(store: kvStore);

    _viewModel = GuestWorkspaceViewModel(
      repository: widget.repository,
      alarmScheduler:
          widget.alarmScheduler ?? createDefaultAlarmSchedulerService(),
      alarmSyncGateway: alarmSyncGateway,
      pendingAlarmEventStore: pendingEventStore,
      scheduleWidgetBridge:
          widget.scheduleWidgetBridge ?? createDefaultScheduleWidgetBridge(),
    );

    final PersonalFlowRepository personalRepository =
        widget.personalRepository ??
            createDefaultPersonalRepository(
              authGateway: authGateway,
              apiClient: sharedApiClient,
            );
    _communityRepository = widget.communityRepository ??
        createDefaultCommunityRepository(apiClient: sharedApiClient);
    _pvpGateway = widget.pvpGateway ??
        createDefaultPvpGateway(apiClient: sharedApiClient);
    _cafeNpcGateway = widget.cafeNpcGateway ??
        createDefaultCafeNpcGateway(apiClient: sharedApiClient);
    final CameraCaptureGateway cameraGateway =
        widget.cameraGateway ?? const MethodChannelCameraCaptureGateway();
    final OfflineTextDraftStore draftStore =
        widget.draftStore ?? OfflineTextDraftStore(store: kvStore);

    _personalViewModel = PersonalFlowViewModel(
      authGateway: authGateway,
      repository: personalRepository,
      cameraGateway: cameraGateway,
      draftStore: draftStore,
    );
    _studyFocusViewModel = StudyFocusViewModel(
      repository: LocalStudyFocusRepository(store: kvStore),
      bridge: widget.studyFocusBridge ?? createDefaultStudyFocusBridge(),
      aiGateway: widget.studyAiGateway ??
          createDefaultStudyAiGateway(apiClient: sharedApiClient),
      nowProvider: widget.studyNowProvider,
      enablePeriodicTicker: widget.enableStudyTicker,
      onStudyXpSynced: () => _personalViewModel.refreshProgressAndHistory(),
    );
    _arenaViewModel = widget.arenaViewModel ??
        SoloArenaViewModel(enableRoundTimer: widget.enableStudyTicker);
    _initializeAll();
  }

  Future<void> _initializeAll() async {
    final String? savedSelfHostUrl = await widget.repository.store
        .readString(PersonalApiClient.selfHostUrlPrefsKey);
    if (savedSelfHostUrl != null && savedSelfHostUrl.trim().isNotEmpty) {
      PersonalApiClient.setRuntimeOverrideUrl(savedSelfHostUrl);
    }
    await _personalViewModel.initialize();
    await _viewModel.initialize();
    await _viewModel.setAccountContext(
      ownerScopeKey: _personalViewModel.authSession.ownerScopeKey,
      isAuthenticated: _personalViewModel.authSession.isAuthenticated,
    );
    await _studyFocusViewModel.initialize(
      ownerScopeKey: _personalViewModel.authSession.ownerScopeKey,
    );
    await _studyFocusViewModel.setAccountAuthenticated(
      _personalViewModel.authSession.isAuthenticated,
      gradeLevel: _viewModel.profile.gradeLevel,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _personalViewModel.dispose();
    _studyFocusViewModel.dispose();
    if (widget.arenaViewModel == null) {
      _arenaViewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (BuildContext context, _) {
        final bool useDark = _viewModel.cafeSettings.darkThemeEnabled;
        return MaterialApp(
          title: 'MindClock',
          debugShowCheckedModeBanner: false,
          theme: MindClockTheme.buildThemeData(),
          darkTheme: MindClockTheme.buildDarkThemeData(),
          themeMode: useDark ? ThemeMode.dark : ThemeMode.light,
          home: MindClockShellScreen(
            viewModel: _viewModel,
            personalViewModel: _personalViewModel,
            studyViewModel: _studyFocusViewModel,
            arenaViewModel: _arenaViewModel,
            communityRepository: _communityRepository,
            pvpGateway: _pvpGateway,
            cafeNpcGateway: _cafeNpcGateway,
            mediaPickerGateway: _mediaPickerGateway,
          ),
        );
      },
    );
  }
}

GuestWorkspaceRepository createDefaultGuestRepository() {
  return GuestWorkspaceRepository(store: SharedPreferencesKeyValueStore());
}

AlarmSchedulerService createDefaultAlarmSchedulerService() {
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    return AndroidMethodChannelAlarmSchedulerService();
  }
  return const UnboundAlarmSchedulerService();
}

StudyFocusBridge createDefaultStudyFocusBridge() {
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    return const MethodChannelStudyFocusBridge();
  }
  return const UnboundStudyFocusBridge();
}

ScheduleWidgetBridge createDefaultScheduleWidgetBridge() {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return const MethodChannelScheduleWidgetBridge();
  }
  return const UnboundScheduleWidgetBridge();
}

Uri? resolveApiBaseUriFor({
  required String envBaseUrl,
  required bool isRelease,
  required bool isWeb,
  required TargetPlatform platform,
}) {
  final String trimmed = envBaseUrl.trim();
  if (trimmed.isNotEmpty) {
    if (trimmed == 'http://127.0.0.1:8000' &&
        !isWeb &&
        platform == TargetPlatform.android) {
      return Uri.tryParse('http://10.0.2.2:8000');
    }
    return Uri.tryParse(trimmed);
  }
  if (isRelease) {
    return Uri.tryParse(_defaultProductionApiBaseUrl);
  }
  if (!isWeb && platform == TargetPlatform.android) {
    return Uri.tryParse('http://10.0.2.2:8000');
  }
  return Uri.tryParse('http://127.0.0.1:8000');
}

Uri? resolveDefaultApiBaseUri() {
  return resolveApiBaseUriFor(
    envBaseUrl: _envApiBaseUrl,
    isRelease: kReleaseMode,
    isWeb: kIsWeb,
    platform: defaultTargetPlatform,
  );
}

AuthSessionGateway createDefaultAuthGateway({
  required LocalKeyValueStore store,
}) {
  if (kDebugMode && _envUseDebugFixture) {
    return DebugFixtureAuthGateway();
  }
  return FirebaseAuthGateway(
    store: store,
    firebaseWebApiKey: _envFirebaseWebApiKey,
    backendBaseUri: resolveDefaultApiBaseUri(),
  );
}

PersonalApiClient createDefaultPersonalApiClient({
  required AuthSessionGateway authGateway,
}) {
  return PersonalApiClient(
    baseUri: resolveDefaultApiBaseUri(),
    authGateway: authGateway,
  );
}

PersonalFlowRepository createDefaultPersonalRepository({
  required AuthSessionGateway authGateway,
  PersonalApiClient? apiClient,
}) {
  if (kDebugMode && _envUseDebugFixture) {
    return DebugFixturePersonalFlowRepository();
  }
  return RemotePersonalFlowRepository(
    apiClient:
        apiClient ?? createDefaultPersonalApiClient(authGateway: authGateway),
  );
}

AlarmSyncGateway createDefaultAlarmSyncGateway({
  required PersonalApiClient apiClient,
}) {
  if (kDebugMode && _envUseDebugFixture) {
    return const DebugFixtureAlarmSyncGateway();
  }
  return RemoteAlarmSyncGateway(apiClient: apiClient);
}

StudyAiGateway createDefaultStudyAiGateway({
  required PersonalApiClient apiClient,
}) {
  if (kDebugMode && _envUseDebugFixture) {
    return const DebugFixtureStudyAiGateway();
  }
  return RemoteStudyAiGateway(apiClient: apiClient);
}

CommunityRepository createDefaultCommunityRepository({
  required PersonalApiClient apiClient,
}) {
  if (kDebugMode && _envUseDebugFixture) {
    return DebugFixtureCommunityRepository();
  }
  return RemoteCommunityRepository(apiClient: apiClient);
}

PvpGateway createDefaultPvpGateway({
  required PersonalApiClient apiClient,
}) {
  if (kDebugMode && _envUseDebugFixture) {
    return DebugFixturePvpGateway();
  }
  return RemotePvpGateway(apiClient: apiClient);
}

CafeNpcGateway createDefaultCafeNpcGateway({
  required PersonalApiClient apiClient,
}) {
  if (kDebugMode && _envUseDebugFixture) {
    return const DebugFixtureCafeNpcGateway();
  }
  return RemoteCafeNpcGateway(apiClient: apiClient);
}
