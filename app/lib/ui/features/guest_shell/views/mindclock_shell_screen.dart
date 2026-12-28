import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../data/debug/debug_fixture_community_repository.dart';
import '../../../../data/services/method_channel_media_picker_gateway.dart';
import '../../../../domain/models/alarm_config.dart';
import '../../../../domain/models/alarm_occurrence.dart';
import '../../../../domain/models/community_models.dart';
import '../../../../domain/models/personal_flow_models.dart';
import '../../../../domain/models/study_profile.dart';
import '../../../../domain/models/timetable.dart';
import '../../../../domain/services/alarm_scheduler_service.dart';
import '../../../../domain/services/community_repository.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../../domain/services/morning_question_selector.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_brand_mark.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../../core/widgets/mindclock_pressable.dart';
import '../../cafe/views/cafe_hub_screen.dart';
import '../../cafe/views/godot_cafe_fullscreen_host.dart';
import '../../community/views/commitment_group_screen.dart';
import '../../community/views/floating_mini_pet_overlay.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../../study_focus/view_models/study_focus_view_model.dart';
import '../../study_focus/views/study_community_sheet.dart';
import '../view_models/guest_workspace_view_model.dart';
import 'alarm_config_screen.dart';
import 'alarm_ring_screen.dart';
import 'app_settings_screen.dart';
import 'auth_screen.dart';
import 'me_guest_screen.dart';
import 'morning_question_popup_dialog.dart';
import 'onboarding_setup_screen.dart';
import 'timetable_profile_screen.dart';
import 'today_screen.dart';
import 'welcome_screen.dart';

enum _GuestFlowStage {
  welcome,
  auth,
  onboardingSetup,
  mainTabs,
  alarmConfig,
  timetableProfile,
}

class MindClockShellScreen extends StatefulWidget {
  const MindClockShellScreen({
    super.key,
    required this.viewModel,
    required this.personalViewModel,
    this.studyViewModel,
    this.communityRepository,
    this.mediaPickerGateway,
  });

  final GuestWorkspaceViewModel viewModel;
  final PersonalFlowViewModel personalViewModel;
  final StudyFocusViewModel? studyViewModel;
  final CommunityRepository? communityRepository;
  final MediaPickerGateway? mediaPickerGateway;

  @override
  State<MindClockShellScreen> createState() => _MindClockShellScreenState();
}

class _MindClockShellScreenState extends State<MindClockShellScreen>
    with WidgetsBindingObserver {
  _GuestFlowStage _stage = _GuestFlowStage.welcome;
  int _selectedTabIndex = 0;
  StudyRoomDetail? _joinedCommunityRoom;
  String? _roomOwnerScope;
  AlarmConfig? _editingAlarm;
  String? _todayBanner;
  bool _syncedInitialRoute = false;
  String? _hydratedRemoteScope;
  String? _restoredOccurrenceKey;
  bool _morningPopupOpen = false;
  String? _morningPopupSubjectHint;
  String? _activeStudySubjectCode;
  String? _celebratedPopupSessionId;

  void _handleAlarmOccurrenceEvent({
    required String alarmId,
    required String event,
    String? sessionId,
    String? questionId,
    bool hasSyncError = false,
  }) {
    switch (event) {
      case 'question_open':
        unawaited(
          widget.viewModel.markAlarmQuestionOpened(
            alarmId: alarmId,
            sessionId: sessionId,
            questionId: questionId,
            hasSyncError: hasSyncError,
          ),
        );
      case 'submitted':
        unawaited(
          widget.viewModel.markAlarmOccurrenceSubmitted(
            alarmId: alarmId,
            sessionId: sessionId,
            questionId: questionId,
            hasSyncError: hasSyncError,
          ),
        );
      case 'sync_error':
        unawaited(
          widget.viewModel.markAlarmOccurrenceSyncError(
            alarmId: alarmId,
            sessionId: sessionId,
            questionId: questionId,
          ),
        );
      case 'completed':
        unawaited(
          widget.viewModel.markAlarmOccurrenceCompleted(
            alarmId: alarmId,
            sessionId: sessionId,
            questionId: questionId,
            hasSyncError: hasSyncError,
          ),
        );
      case 'skipped':
        unawaited(
          widget.viewModel.markAlarmOccurrenceSkipped(
            alarmId: alarmId,
            sessionId: sessionId,
            questionId: questionId,
            hasSyncError: hasSyncError,
          ),
        );
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.personalViewModel.onAlarmOccurrenceEvent =
        _handleAlarmOccurrenceEvent;
    widget.viewModel.addListener(_onViewModelChanged);
    widget.personalViewModel.addListener(_onViewModelChanged);
    widget.studyViewModel?.addListener(_onViewModelChanged);
    _syncFromViewModel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (identical(
      widget.personalViewModel.onAlarmOccurrenceEvent,
      _handleAlarmOccurrenceEvent,
    )) {
      widget.personalViewModel.onAlarmOccurrenceEvent = null;
    }
    widget.viewModel.removeListener(_onViewModelChanged);
    widget.personalViewModel.removeListener(_onViewModelChanged);
    widget.studyViewModel?.removeListener(_onViewModelChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      widget.studyViewModel?.onAppBackgrounded();
    } else if (state == AppLifecycleState.resumed) {
      widget.studyViewModel?.onAppResumed();
      if (widget.viewModel.isLoaded) {
        widget.viewModel.refreshOsStatus();
      }
      unawaited(_revalidateJoinedRoomOnResume());
    }
  }

  Future<void> _revalidateJoinedRoomOnResume() async {
    final StudyRoomDetail? current = _joinedCommunityRoom;
    final CommunityRepository? repo = widget.communityRepository;
    if (current == null || repo == null || repo.isDebugFixture) return;
    final String scopeAtCheck = widget.personalViewModel.authSession.ownerScopeKey;
    try {
      final StudyRoomDetail refreshed =
          await repo.fetchRoom(current.summary.roomId);
      if (!mounted ||
          _roomOwnerScope != scopeAtCheck ||
          _joinedCommunityRoom?.summary.roomId != current.summary.roomId) {
        return;
      }
      if (!refreshed.summary.isOpen ||
          !refreshed.members.any((StudyRoomMemberTile m) => m.isSelf)) {
        setState(() => _joinedCommunityRoom = null);
      } else {
        setState(() => _joinedCommunityRoom = refreshed);
      }
    } on PersonalApiException catch (error) {
      if (!mounted || _roomOwnerScope != scopeAtCheck) return;
      if (<int>[401, 403, 404, 410].contains(error.httpStatus)) {
        setState(() => _joinedCommunityRoom = null);
      }
    } catch (_) {
    }
  }

  void _onViewModelChanged() {
    if (!mounted) return;
    _syncFromViewModel();
    _maybeHandlePopupCompleted();
    setState(() {});
  }

  void _maybeHandlePopupCompleted() {
    if (!_morningPopupOpen) return;
    final PersonalFlowViewModel pvm = widget.personalViewModel;
    final GradingResult? result = pvm.lastResult;
    final String? sid = pvm.activeSession?.sessionId;
    if (result?.verdict != GradingVerdict.correct ||
        sid == null ||
        _celebratedPopupSessionId == sid) {
      return;
    }
    _celebratedPopupSessionId = sid;
    final int xp = result!.authoritativeXpAwarded > 0
        ? result.authoritativeXpAwarded
        : 10;
    final int streak = pvm.progressSummary.streak > 0
        ? pvm.progressSummary.streak
        : 1;
    final String solvedSubj =
        (pvm.currentQuestion?.subjectCode ?? _morningPopupSubjectHint ?? '')
            .trim()
            .toUpperCase();
    if (solvedSubj.isNotEmpty && solvedSubj != 'AUTO') {
      _activeStudySubjectCode = solvedSubj;
    }
    final int h = DateTime.now().hour;
    final String periodVi = (h >= 4 && h < 11)
        ? 'buổi sáng'
        : (h >= 11 && h < 14)
            ? 'buổi trưa'
            : (h >= 14 && h < 18)
                ? 'buổi chiều'
                : 'buổi tối';
    _morningPopupOpen = false;
    _morningPopupSubjectHint = null;
    _todayBanner =
        'Hoàn thành khởi động $periodVi! +$xp EXP · +30 Xu · Chuỗi $streak ngày!';
    if (widget.personalViewModel.authSession.isAuthenticated &&
        GodotCafeFullscreenHost.shouldUseNativeGodotView) {
      _selectedTabIndex = 1;
    }
    unawaited(
      widget.viewModel.awardWakeOnTimeIfEligible(
        isChallenge: true,
        currentStreak: streak,
      ),
    );
    unawaited(_syncRemoteWalletQuietly());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      pvm.clearFinishedSession();
    });
  }

  void _syncFromViewModel() {
    final String scope = widget.personalViewModel.authSession.ownerScopeKey;
    final bool isAuth = widget.personalViewModel.authSession.isAuthenticated;
    final bool requireRealAuth = !widget.personalViewModel.isDebugFixture;
    final bool authReady = widget.personalViewModel.isInitialized ||
        isAuth ||
        widget.personalViewModel.isDebugFixture;
    if (!_syncedInitialRoute && widget.viewModel.isLoaded && authReady) {
      _syncedInitialRoute = true;
      final bool canEnterMain = widget.viewModel.workspace.onboardingCompleted;
      _stage = canEnterMain
          ? _GuestFlowStage.mainTabs
          : (isAuth
              ? _GuestFlowStage.onboardingSetup
              : _GuestFlowStage.welcome);
    } else if (_stage == _GuestFlowStage.welcome &&
        isAuth &&
        widget.viewModel.isLoaded) {
      _stage = widget.viewModel.workspace.onboardingCompleted
          ? _GuestFlowStage.mainTabs
          : _GuestFlowStage.onboardingSetup;
    }
    if (requireRealAuth &&
        !isAuth &&
        authReady &&
        !widget.viewModel.workspace.onboardingCompleted &&
        _stage != _GuestFlowStage.welcome &&
        _stage != _GuestFlowStage.auth &&
        _stage != _GuestFlowStage.onboardingSetup) {
      _stage = _GuestFlowStage.welcome;
    }
    if (_roomOwnerScope != scope || !isAuth) {
      _joinedCommunityRoom = null;
      _roomOwnerScope = scope;
    }

    if (widget.viewModel.isLoaded &&
        (widget.viewModel.ownerScopeKey != scope ||
            widget.viewModel.isAuthenticated != isAuth)) {
      widget.viewModel.setAccountContext(
        ownerScopeKey: scope,
        isAuthenticated: isAuth,
      );
    }

    if (!isAuth) {
      _hydratedRemoteScope = null;
    } else if (widget.viewModel.isLoaded &&
        _hydratedRemoteScope != scope &&
        !widget.personalViewModel.isDebugFixture) {
      _hydratedRemoteScope = scope;
      unawaited(_hydrateRemoteProfileAndTimetable(scope));
    }

    final StudyFocusViewModel? studyVm = widget.studyViewModel;
    if (widget.viewModel.isLoaded) {
      final AlarmOccurrenceRecord? openOcc =
          widget.viewModel.activeOpenOccurrenceToday;
      if (openOcc != null &&
          _restoredOccurrenceKey != openOcc.occurrenceKey &&
          widget.personalViewModel.currentQuestion == null) {
        _restoredOccurrenceKey = openOcc.occurrenceKey;
        _selectedTabIndex = 0;
        _morningPopupSubjectHint = openOcc.subjectCode;
        _morningPopupOpen = true;
        unawaited(
          widget.personalViewModel.resumeOrOpenAlarmQuestion(
            alarmId: openOcc.alarmId,
            subjectCode: openOcc.subjectCode,
            gradeLevel: widget.viewModel.profile.gradeLevel,
            challengeMode: true,
          ),
        );
      }
    }
    if (studyVm != null && studyVm.isLoaded) {
      if (studyVm.ownerScopeKey != scope) {
        studyVm.setOwnerScope(scope);
      }
      if (studyVm.isAuthenticated != isAuth ||
          studyVm.gradeLevel != widget.viewModel.profile.gradeLevel) {
        studyVm.setAccountAuthenticated(
          isAuth,
          gradeLevel: widget.viewModel.profile.gradeLevel,
        );
      }
    }
  }

  Future<void> _hydrateRemoteProfileAndTimetable(String expectedScope) async {
    final StudyProfile? remoteProfile =
        await widget.personalViewModel.fetchRemoteProfileIfSignedIn();
    if (!mounted ||
        widget.personalViewModel.authSession.ownerScopeKey != expectedScope) {
      return;
    }
    if (remoteProfile != null &&
        (remoteProfile.selectedSubjectCodes.isNotEmpty ||
            remoteProfile.alias.isNotEmpty)) {
      final StudyProfile current = widget.viewModel.profile;
      final bool isRemoteDefaultPlaceholder =
          remoteProfile.alias.trim().isEmpty ||
          remoteProfile.alias.trim() == 'Học sinh MindClock';
      final String? resolvedGrade =
          (current.gradeLevel != null &&
                  current.gradeLevel!.trim().isNotEmpty &&
                  isRemoteDefaultPlaceholder)
              ? current.gradeLevel
              : (remoteProfile.gradeLevel ?? current.gradeLevel);
      final StudyProfile merged = current.copyWith(
        alias: (!isRemoteDefaultPlaceholder && remoteProfile.alias.isNotEmpty)
            ? remoteProfile.alias
            : (current.alias.isNotEmpty ? current.alias : remoteProfile.alias),
        avatarId: remoteProfile.avatarId.isNotEmpty
            ? remoteProfile.avatarId
            : current.avatarId,
        gradeLevel: resolvedGrade,
        selectedSubjectCodes: (current.selectedSubjectCodes.isNotEmpty &&
                isRemoteDefaultPlaceholder)
            ? current.selectedSubjectCodes
            : (remoteProfile.selectedSubjectCodes.isNotEmpty
                ? remoteProfile.selectedSubjectCodes
                : current.selectedSubjectCodes),
        goalLabel: remoteProfile.goalLabel.isNotEmpty
            ? remoteProfile.goalLabel
            : current.goalLabel,
      );
      await widget.viewModel.saveStudyProfile(merged);
      if (isRemoteDefaultPlaceholder &&
          merged.gradeLevel != null &&
          merged.gradeLevel!.trim().isNotEmpty) {
        unawaited(widget.personalViewModel.syncProfileToServer(merged));
      }
    }

    final WeeklyTimetable? remoteTimetable =
        await widget.personalViewModel.fetchRemoteTimetableIfSignedIn();
    if (!mounted ||
        widget.personalViewModel.authSession.ownerScopeKey != expectedScope) {
      return;
    }
    if (remoteTimetable != null &&
        widget.viewModel.timetable.days
            .every((DaySchedule d) => d.entries.isEmpty)) {
      await widget.viewModel.replaceEntireTimetable(remoteTimetable);
    }
    await _syncRemoteWalletQuietly();
  }

  Future<void> _syncRemoteWalletQuietly() async {
    final Map<String, dynamic>? wire =
        await widget.personalViewModel.fetchRemoteWalletIfSignedIn();
    if (!mounted || wire == null) return;
    await widget.viewModel.applyRemoteWalletSnapshot(wire);
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;

    if (!widget.viewModel.isLoaded) {
      return Scaffold(
        key: const ValueKey<String>('app-boot-loading'),
        backgroundColor: mc.paper,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(mc.space24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const MindClockBrandMark(size: 88),
                    SizedBox(height: mc.space16),
                    Text(
                      'MindClock',
                      style: mc.screenTitleStyle,
                    ),
                    SizedBox(height: mc.space8),
                    Text(
                      'Đang tải dữ liệu trên máy...',
                      textAlign: TextAlign.center,
                      style: mc.bodyStyle,
                    ),
                    SizedBox(height: mc.space16),
                    const MindClockLoadingProgressBar(onNightSurface: false),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final AlarmRingPayload? activeRing = widget.viewModel.activeRingPayload;
    if (activeRing != null) {
      final AlarmConfig? matchedRingAlarm =
          widget.viewModel.alarmById(activeRing.alarmId);
      final bool isExtraRingAlarm =
          widget.viewModel.isExtraChallengeAlarm(activeRing.alarmId);
      return Scaffold(
        backgroundColor: mc.night,
        body: AlarmRingScreen(
          payload: activeRing,
          alreadyCompletedToday:
              widget.viewModel.hasCompletedAlarmToday && !isExtraRingAlarm,
          onOpenQuestion: () {
            final String alarmId = activeRing.alarmId;
            String? resolvedSubject = activeRing.subjectCode;
            final AlarmConfig resolvedAlarm = matchedRingAlarm ??
                AlarmConfig(
                  id: alarmId,
                  hour: 6,
                  minute: 0,
                  mode: activeRing.mode,
                  subjectRule: AlarmSubjectRule.todaySchedule,
                );
            if (resolvedSubject == null || resolvedSubject.trim().isEmpty) {
              final MorningQuestionProposal proposal =
                  MorningQuestionSelector.resolveForAlarm(
                alarm: resolvedAlarm,
                profile: widget.viewModel.profile,
                timetable: widget.viewModel.timetable,
                weekday: DateTime.now().weekday,
              );
              if (proposal.subjectCode.trim().isNotEmpty) {
                resolvedSubject = proposal.subjectCode;
              }
            }
            unawaited(
              widget.viewModel.markAlarmQuestionOpened(
                alarmId: alarmId,
                subjectCode: resolvedSubject,
              ),
            );
            unawaited(
              widget.personalViewModel.resumeOrOpenAlarmQuestion(
                alarmId: alarmId,
                subjectCode: resolvedSubject,
                gradeLevel: widget.viewModel.profile.gradeLevel,
                challengeMode: activeRing.mode == AlarmMode.challenge,
                difficulty: resolvedAlarm.challengeStyle.apiDifficulty,
              ),
            );
            setState(() {
              _stage = _GuestFlowStage.mainTabs;
              _selectedTabIndex = 0;
              _morningPopupSubjectHint = resolvedSubject;
              _morningPopupOpen = true;
            });
          },
          onSnooze5Min: activeRing.mode == AlarmMode.normal
              ? () async {
                  await widget.viewModel.snoozeActiveAlarm(minutes: 5);
                  if (!mounted) return;
                  setState(() {
                    _todayBanner = widget.viewModel.lastSchedulerMessage;
                    _stage = _GuestFlowStage.mainTabs;
                    _selectedTabIndex = 0;
                    _morningPopupOpen = false;
                  });
                }
              : null,
          onEmergencyStop: () async {
            await widget.viewModel.triggerEmergencyStop(
              alarmId: activeRing.alarmId,
              activeSessionId:
                  widget.personalViewModel.activeSession?.sessionId,
            );
            if (!mounted) return;
            widget.personalViewModel.clearFinishedSession();
            setState(() {
              _todayBanner = 'Đã dừng chuông báo thức.';
              _stage = _GuestFlowStage.mainTabs;
              _selectedTabIndex = 0;
              _morningPopupOpen = false;
              _morningPopupSubjectHint = null;
            });
          },
        ),
      );
    }

    switch (_stage) {
      case _GuestFlowStage.welcome:
        return Scaffold(
          backgroundColor: mc.paper,
          body: WelcomeScreen(
            workspaceViewModel: widget.viewModel,
            onStartAuth: () {
              setState(() => _stage = _GuestFlowStage.auth);
            },
            onAlarmOnly: () async {
              await widget.viewModel.completeOnboardingAsLater(alarmOnly: true);
              if (!mounted) return;
              setState(() {
                _stage = _GuestFlowStage.mainTabs;
                _selectedTabIndex = 0;
              });
            },
          ),
        );

      case _GuestFlowStage.auth:
        return Scaffold(
          backgroundColor: mc.paper,
          body: AuthScreen(
            personalViewModel: widget.personalViewModel,
            preferLoginTab: widget.viewModel.workspace.onboardingCompleted,
            onUseAlarmOnly: () async {
              await widget.viewModel.completeOnboardingAsLater(alarmOnly: true);
              if (!mounted) return;
              setState(() {
                _stage = _GuestFlowStage.mainTabs;
                _selectedTabIndex = 0;
              });
            },
            onAuthenticated: (String? alias) async {
              final bool isSignedIn =
                  widget.personalViewModel.authSession.isAuthenticated;
              if (isSignedIn) {
                await widget.personalViewModel.recordConsent(
                  scope: 'terms_and_privacy',
                  version: '2026-11',
                  granted: true,
                );
              }
              if (alias != null && alias.isNotEmpty) {
                final StudyProfile updatedProfile =
                    widget.viewModel.profile.copyWith(alias: alias);
                await widget.viewModel.saveStudyProfile(updatedProfile);
                if (isSignedIn) {
                  await widget.personalViewModel.syncProfileToServer(
                    updatedProfile,
                  );
                }
                if (!mounted) return;
                setState(() {
                  _stage = _GuestFlowStage.onboardingSetup;
                });
                return;
              }

              await _hydrateRemoteProfileAndTimetable(
                widget.personalViewModel.authSession.ownerScopeKey,
              );

              final StudyProfile effectiveProfile = widget.viewModel.profile;
              final bool hasCompletedSetup =
                  effectiveProfile.selectedSubjectCodes.isNotEmpty;
              if (hasCompletedSetup) {
                await widget.viewModel.completeOnboardingAsLater(
                  alarmOnly: false,
                );
              }
              if (!mounted) return;
              setState(() {
                if (hasCompletedSetup) {
                  _todayBanner =
                      'Chào mừng ${effectiveProfile.alias.isNotEmpty ? effectiveProfile.alias : 'bạn'} quay lại!';
                  _stage = _GuestFlowStage.mainTabs;
                  _selectedTabIndex = 0;
                } else {
                  _stage = _GuestFlowStage.onboardingSetup;
                }
              });
            },
            onBackToWelcome: () {
              setState(() => _stage = _GuestFlowStage.welcome);
            },
          ),
        );

      case _GuestFlowStage.onboardingSetup:
        return Scaffold(
          backgroundColor: mc.paper,
          body: OnboardingSetupScreen(
            initialProfile: widget.viewModel.profile,
            mediaPickerGateway:
                widget.mediaPickerGateway ?? MethodChannelMediaPickerGateway(),
            workspaceViewModel: widget.viewModel,
            onSaveProfile: (StudyProfile nextProfile) async {
              await widget.viewModel.saveStudyProfile(nextProfile);
              if (widget.personalViewModel.authSession.isAuthenticated) {
                await widget.personalViewModel.syncProfileToServer(nextProfile);
                await widget.personalViewModel.syncTimetableToServer(
                  widget.viewModel.timetable,
                );
              }
              if (!mounted) return;
              setState(() {
                _todayBanner =
                    'Chào mừng ${nextProfile.alias.isNotEmpty ? nextProfile.alias : 'bạn'}! Kế hoạch học tập đã được thiết lập.';
                _stage = _GuestFlowStage.mainTabs;
                _selectedTabIndex = 0;
              });
            },
            onSkipLater: () async {},
            onAlarmOnly: () async {},
          ),
        );

      case _GuestFlowStage.alarmConfig:
        return AlarmConfigScreen(
          viewModel: widget.viewModel,
          editingAlarm: _editingAlarm,
          mediaPickerGateway:
              widget.mediaPickerGateway ?? MethodChannelMediaPickerGateway(),
          studyAiGateway: widget.studyViewModel?.aiGateway,
          onSaved: (String message) {
            setState(() {
              _editingAlarm = null;
              _todayBanner = message;
              _stage = _GuestFlowStage.mainTabs;
              _selectedTabIndex = 0;
            });
          },
          onCancel: () {
            setState(() {
              _editingAlarm = null;
              _stage = _GuestFlowStage.mainTabs;
            });
          },
        );

      case _GuestFlowStage.timetableProfile:
        return TimetableProfileScreen(
          viewModel: widget.viewModel,
          personalViewModel: widget.personalViewModel,
          mediaPickerGateway:
              widget.mediaPickerGateway ?? MethodChannelMediaPickerGateway(),
          onClose: () {
            setState(() => _stage = _GuestFlowStage.mainTabs);
          },
        );

      case _GuestFlowStage.mainTabs:
        final int safeTabIndex = _selectedTabIndex.clamp(0, 2);
        final Widget body;
        switch (safeTabIndex) {
          case 1:
            body = CafeHubScreen(
              cafeSettings: widget.viewModel.cafeSettings,
              workspaceViewModel: widget.viewModel,
              personalViewModel: widget.personalViewModel,
              studyViewModel: widget.studyViewModel,
              gradeLevel: widget.viewModel.profile.gradeLevel,
              initialSubjectCode: _activeStudySubjectCode,
              isAuthenticated:
                  widget.personalViewModel.authSession.isAuthenticated,
              onRequireOnlineAuth: () {
                setState(() => _stage = _GuestFlowStage.auth);
              },
              onUpdateCafeSettings: widget.viewModel.saveCafeSettings,
              onOpenFriendRooms: widget.studyViewModel != null
                  ? () async {
                      final StudyRoomDetail? joined =
                          await showStudyCommunityHub(
                        context: context,
                        repository: widget.communityRepository ??
                            DebugFixtureCommunityRepository(),
                        currentProfile: widget.viewModel.profile,
                      );
                      if (joined != null && mounted) {
                        setState(() => _joinedCommunityRoom = joined);
                      }
                    }
                  : null,
              onOpenSettingsTab: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AppSettingsScreen(
                    viewModel: widget.viewModel,
                    personalViewModel: widget.personalViewModel,
                    communityRepository: widget.communityRepository,
                    onEditProfileAndTimetable: () {
                      setState(() => _stage = _GuestFlowStage.timetableProfile);
                    },
                    onOpenFocusCafeShortcut: () {
                      setState(() => _selectedTabIndex = 1);
                    },
                    onOpenMorningShortcut: () {
                      setState(() {
                        _selectedTabIndex = 0;
                        _morningPopupOpen = true;
                      });
                    },
                    onResetGuestData: () async {
                      await widget.viewModel.resetLocalWorkspace();
                      if (!mounted) return;
                      setState(() {
                        _todayBanner = null;
                        _selectedTabIndex = 0;
                        _morningPopupOpen = false;
                        _stage = _GuestFlowStage.welcome;
                      });
                    },
                  ),
                ),
              ),
            );
          case 2:
            body = MeGuestScreen(
              viewModel: widget.viewModel,
              personalViewModel: widget.personalViewModel,
              communityRepository: widget.communityRepository,
              onRoomJoined: (room) {
                setState(() {
                  _joinedCommunityRoom = room;
                  _selectedTabIndex = 1;
                });
              },
              mediaPickerGateway: widget.mediaPickerGateway ??
                  MethodChannelMediaPickerGateway(),
              onEditProfileAndTimetable: () {
                setState(() => _stage = _GuestFlowStage.timetableProfile);
              },
              onOpenFocusCafeShortcut: () {
                setState(() => _selectedTabIndex = 1);
              },
              onOpenMorningShortcut: () {
                setState(() {
                  _selectedTabIndex = 0;
                  _morningPopupOpen = true;
                });
              },
              onResetGuestData: () async {
                await widget.viewModel.resetLocalWorkspace();
                if (!mounted) return;
                setState(() {
                  _todayBanner = null;
                  _selectedTabIndex = 0;
                  _morningPopupOpen = false;
                  _stage = _GuestFlowStage.welcome;
                });
              },
              onDeleteAccount: () async {
                final String scopeToDelete =
                    widget.personalViewModel.authSession.ownerScopeKey;
                final bool deleted =
                    await widget.personalViewModel.deleteAccount();
                if (!deleted) return;
                await widget.viewModel.clearDeletedAccountWorkspace(
                  scopeToDelete,
                );
                if (!mounted) return;
                setState(() {
                  _todayBanner = null;
                  _selectedTabIndex = 0;
                  _morningPopupOpen = false;
                  _stage = _GuestFlowStage.welcome;
                });
              },
            );
          case 0:
          default:
            body = TodayScreen(
              viewModel: widget.viewModel,
              personalViewModel: widget.personalViewModel,
              studyViewModel: widget.studyViewModel,
              communityRepository: widget.communityRepository,
              mediaPickerGateway: widget.mediaPickerGateway ??
                  MethodChannelMediaPickerGateway(),
              lastActionBanner: _todayBanner,
              onSelectTab: (int tabIdx) {
                setState(() => _selectedTabIndex = tabIdx.clamp(0, 2));
              },
              onOpenMorningQuestionPopup: () {
                final AlarmOccurrenceRecord? occ =
                    widget.viewModel.activeOpenOccurrenceToday;
                if (occ != null &&
                    widget.personalViewModel.currentQuestion == null) {
                  unawaited(
                    widget.personalViewModel.resumeOrOpenAlarmQuestion(
                      alarmId: occ.alarmId,
                      subjectCode: occ.subjectCode,
                      gradeLevel: widget.viewModel.profile.gradeLevel,
                      challengeMode: true,
                    ),
                  );
                }
                setState(() {
                  _selectedTabIndex = 0;
                  _morningPopupSubjectHint = occ?.subjectCode;
                  _morningPopupOpen = true;
                });
              },
              onCreateAlarm: () {
                setState(() {
                  _editingAlarm = null;
                  _stage = _GuestFlowStage.alarmConfig;
                });
              },
              onEditAlarm: (AlarmConfig alarm) {
                setState(() {
                  _editingAlarm = alarm;
                  _stage = _GuestFlowStage.alarmConfig;
                });
              },
              onOpenTimetableAndProfile: () {
                setState(() => _stage = _GuestFlowStage.timetableProfile);
              },
              onOpenStudySpace: () {
                setState(() => _selectedTabIndex = 1);
              },
            );
        }

        final AlarmOccurrenceRecord? openAlarmOcc =
            widget.viewModel.activeOpenOccurrenceToday;
        final bool showPopupNow = _morningPopupOpen &&
            (openAlarmOcc != null ||
                widget.personalViewModel.currentQuestion != null ||
                widget.personalViewModel.isBusy);

        return Scaffold(
          backgroundColor: mc.paper,
          body: SafeArea(
            child: Column(
              children: <Widget>[
                if (openAlarmOcc != null && !showPopupNow)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: mc.space16,
                      vertical: mc.space8,
                    ),
                    color: mc.night,
                    child: Wrap(
                      spacing: mc.space8,
                      runSpacing: mc.space8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          'Câu hỏi Báo thức Sáng Chính đang mở — giải xong để tắt hẳn chuông và +1 Chuỗi.',
                          style: mc.captionStyle.copyWith(color: mc.nightText),
                        ),
                        MindClockButton(
                          key: const ValueKey<String>(
                            'shell-reopen-morning-question-bar',
                          ),
                          label: 'Mở lại câu hỏi',
                          icon: MindClockIconKind.book,
                          variant: MindClockButtonVariant.secondary,
                          expand: false,
                          onPressed: () {
                            setState(() {
                              _selectedTabIndex = 0;
                              _morningPopupSubjectHint =
                                  openAlarmOcc.subjectCode;
                              _morningPopupOpen = true;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Stack(
                    children: <Widget>[
                      body,
                      if (widget.communityRepository != null &&
                          safeTabIndex == 0 &&
                          !showPopupNow &&
                          widget.personalViewModel.authSession.isAuthenticated)
                        FloatingMiniPetOverlay(
                          repository: widget.communityRepository!,
                          onOpenGroupScreen: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => CommitmentGroupScreen(
                                  repository: widget.communityRepository!,
                                  workspaceViewModel: widget.viewModel,
                                ),
                              ),
                            );
                          },
                        ),
                      if (showPopupNow)
                        MorningQuestionPopupModal(
                          personalViewModel: widget.personalViewModel,
                          subjectCodeHint: _morningPopupSubjectHint ??
                              openAlarmOcc?.subjectCode,
                          gradeLevelLabel: widget.viewModel.profile.gradeLevel,
                          breakTickets:
                              widget.viewModel.cafeEconomy.breakTickets,
                          cafeCoins: widget.viewModel.cafeEconomy.cafeCoins,
                          onCountdownExpired: () {
                            final String alarmId = openAlarmOcc?.alarmId ??
                                widget.personalViewModel.activeAlarmId ??
                                'primary_morning';
                            unawaited(
                              widget.viewModel
                                  .retriggerChallengeAlarmOnTimeout(alarmId),
                            );
                          },
                          onRerollQuestion: () async {
                            final String alarmId = openAlarmOcc?.alarmId ??
                                widget.personalViewModel.activeAlarmId ??
                                'primary_morning';
                            final bool ok = await widget.personalViewModel
                                .rerollCurrentAlarmQuestion(
                              subjectCode: _morningPopupSubjectHint ??
                                  openAlarmOcc?.subjectCode,
                              gradeLevel: widget.viewModel.profile.gradeLevel,
                            );
                            if (ok) {
                              await widget.viewModel
                                  .refreshChallengeWatchdog(alarmId);
                            }
                          },
                          onUseBreakTicketOrCoins: () async {
                            final String alarmId = openAlarmOcc?.alarmId ??
                                widget.personalViewModel.activeAlarmId ??
                                'primary_morning';
                            final String? sid = widget
                                .personalViewModel.activeSession?.sessionId;
                            final bool hadTicket =
                                widget.viewModel.cafeEconomy.breakTickets > 0;
                            final bool ok = await widget.viewModel
                                .consumeBreakTicketOrCoinsForAlarm(
                              alarmId: alarmId,
                              sessionId: sid,
                            );
                            if (!ok || !mounted) return;
                            final Map<String, dynamic>? remoteWallet = await widget
                                .personalViewModel
                                .useRemoteBreakTicketIfSignedIn(
                              sessionId: sid,
                              useCoinsDirectly: !hadTicket,
                            );
                            if (remoteWallet != null && mounted) {
                              await widget.viewModel
                                  .applyRemoteWalletSnapshot(remoteWallet);
                            }
                            widget.personalViewModel.clearFinishedSession();
                            if (!mounted) return;
                            setState(() {
                              _todayBanner = hadTicket
                                  ? 'Đã dùng 1 Vé Phá Chuông để tắt báo thức (0 Chuỗi · 0 EXP hôm nay).'
                                  : 'Đã trừ 100 Xu phá chuông khẩn cấp (0 Chuỗi · 0 EXP hôm nay).';
                              _morningPopupOpen = false;
                              _morningPopupSubjectHint = null;
                            });
                          },
                          onEmergencyStop: () async {
                            final String alarmId = openAlarmOcc?.alarmId ??
                                widget.personalViewModel.activeAlarmId ??
                                'alarm-popup';
                            await widget.viewModel.triggerEmergencyStop(
                              alarmId: alarmId,
                              activeSessionId: widget
                                  .personalViewModel.activeSession?.sessionId,
                            );
                            if (!mounted) return;
                            widget.personalViewModel.clearFinishedSession();
                            setState(() {
                              _todayBanner = 'Đã dừng chuông báo thức.';
                              _morningPopupOpen = false;
                              _morningPopupSubjectHint = null;
                            });
                          },
                          onDismissAbandoned: () {
                            widget.personalViewModel.clearFinishedSession();
                            setState(() {
                              _todayBanner =
                                  'Đã bỏ lượt câu hỏi buổi sáng hôm nay (0 EXP).';
                              _morningPopupOpen = false;
                              _morningPopupSubjectHint = null;
                            });
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _MindClockThreeTabBar(
            selectedIndex: safeTabIndex,
            onSelect: (int idx) => setState(() => _selectedTabIndex = idx),
          ),
        );
    }
  }
}

class _MindClockThreeTabBar extends StatelessWidget {
  const _MindClockThreeTabBar({
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: mc.surface,
        border: Border(top: BorderSide(color: mc.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: <Widget>[
            Expanded(
              child: _TabItem(
                key: const ValueKey<String>('nav-today'),
                label: AppStrings.navToday,
                icon: MindClockIconKind.clock,
                selected: selectedIndex == 0,
                onTap: () => onSelect(0),
              ),
            ),
            Expanded(
              child: _TabItem(
                key: const ValueKey<String>('nav-cafe'),
                label: AppStrings.navCafe,
                icon: MindClockIconKind.book,
                selected: selectedIndex == 1,
                onTap: () => onSelect(1),
              ),
            ),
            Expanded(
              child: _TabItem(
                key: const ValueKey<String>('nav-me'),
                label: AppStrings.navMe,
                icon: MindClockIconKind.user,
                selected: selectedIndex == 2,
                onTap: () => onSelect(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final MindClockIconKind icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final Color color = selected ? mc.primary : mc.inkMuted;
    return MindClockPressable(
      onPressed: onTap,
      selected: selected,
      semanticLabel: 'Tab $label',
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: mc.space8,
          horizontal: mc.space4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            MindClockIcon(icon, color: color, size: 22),
            SizedBox(height: mc.space4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              softWrap: true,
              style: mc.chipLabelStyle.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
