import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/guest_workspace_repository.dart';
import '../../../../data/services/local_id_generator.dart';
import '../../../../data/services/pending_alarm_event_store.dart';
import '../../../../domain/models/alarm_config.dart';
import '../../../../domain/models/alarm_occurrence.dart';
import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/daily_todo_task.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/models/learning_progress_models.dart';
import '../../../../domain/models/personal_flow_models.dart';
import '../../../../domain/models/study_profile.dart';
import '../../../../domain/models/subject_catalog.dart';
import '../../../../domain/models/timetable.dart';
import '../../../../domain/models/wake_suggestion.dart';
import '../../../../domain/services/alarm_scheduler_service.dart';
import '../../../../domain/services/alarm_sync_gateway.dart';
import '../../../../domain/services/schedule_widget_bridge.dart';
import '../../../core/strings/app_strings.dart';

class GuestWorkspaceViewModel extends ChangeNotifier {
  GuestWorkspaceViewModel({
    required GuestWorkspaceRepository repository,
    required AlarmSchedulerService alarmScheduler,
    AlarmSyncGateway? alarmSyncGateway,
    PendingAlarmEventStore? pendingAlarmEventStore,
    ScheduleWidgetBridge? scheduleWidgetBridge,
    DateTime Function()? nowProvider,
  })  : _repository = repository,
        _alarmScheduler = alarmScheduler,
        _alarmSyncGateway = alarmSyncGateway,
        _pendingAlarmEventStore = pendingAlarmEventStore,
        _scheduleWidgetBridge =
            scheduleWidgetBridge ?? const UnboundScheduleWidgetBridge(),
        _nowProvider = nowProvider ?? DateTime.now;

  final GuestWorkspaceRepository _repository;
  final AlarmSchedulerService _alarmScheduler;
  final AlarmSyncGateway? _alarmSyncGateway;
  final PendingAlarmEventStore? _pendingAlarmEventStore;
  final ScheduleWidgetBridge _scheduleWidgetBridge;
  final DateTime Function() _nowProvider;

  GuestWorkspace _workspace = GuestWorkspace.initial();
  AlarmServiceCapabilities? _capabilities;
  AlarmPermissionSnapshot _permissionSnapshot =
      const AlarmPermissionSnapshot.unbound();
  AlarmRingPayload? _activeRingPayload;
  String _lastSchedulerMessage = AppStrings.alarmOsUnboundExplain;
  bool _isLoaded = false;
  bool _scheduleChangedSinceAlarmSave = false;

  String _ownerScopeKey = 'guest';
  bool _isAuthenticated = false;
  int _pendingEventCount = 0;
  String? _serverSyncMessageVi;
  Future<void>? _pendingServerSync;

  GuestWorkspaceRepository get repository => _repository;
  GuestWorkspace get workspace => _workspace;
  StudyProfile get profile => _workspace.profile;
  WeeklyTimetable get timetable => _workspace.timetable;
  List<AlarmConfig> get alarms => _workspace.alarms;
  List<AlarmOccurrenceRecord> get alarmOccurrences =>
      _workspace.alarmOccurrences;
  AlarmConfig? get primaryAlarm => _workspace.primaryAlarm;

  AlarmConfig? alarmById(String alarmId) {
    for (final AlarmConfig alarm in _workspace.alarms) {
      if (alarm.id == alarmId) return alarm;
    }
    return null;
  }

  bool isExtraChallengeAlarm(String alarmId) =>
      alarmById(alarmId)?.isExtraChallenge ?? alarmId.startsWith('extra:');

  CafeGraphicsSettings get cafeSettings => _workspace.cafeSettings;
  CafeEconomyState get cafeEconomy =>
      _workspace.cafeEconomy.normalizedForDate(_nowProvider());
  LearningProgressLedger get learningLedger => _workspace.learningLedger;
  List<CafeQuestViewItem> get cafeQuests =>
      _workspace.cafeEconomy.questItemsAt(_nowProvider());

  String get todayDateIso => formatDateIso(_nowProvider());

  AlarmOccurrenceRecord? occurrenceForDate(String alarmId, String dateIso) {
    for (final AlarmOccurrenceRecord occ in _workspace.alarmOccurrences) {
      if (occ.alarmId == alarmId && occ.occurrenceDate == dateIso) {
        return occ;
      }
    }
    return null;
  }

  AlarmOccurrenceRecord? occurrenceForToday(String alarmId) =>
      occurrenceForDate(alarmId, todayDateIso);

  AlarmOccurrenceRecord? get activeOpenOccurrenceToday {
    final String today = todayDateIso;
    for (final AlarmOccurrenceRecord occ in _workspace.alarmOccurrences) {
      if (occ.occurrenceDate == today && occ.isWaitingQuestion) {
        return occ;
      }
    }
    return null;
  }

  bool get hasOpenAlarmQuestionToday => activeOpenOccurrenceToday != null;

  bool get hasCompletedAlarmToday {
    final String today = todayDateIso;
    return _workspace.alarmOccurrences.any(
      (AlarmOccurrenceRecord occ) =>
          occ.occurrenceDate == today &&
          occ.state == AlarmOccurrenceState.completed &&
          !isExtraChallengeAlarm(occ.alarmId),
    );
  }

  /// Mỗi ngày chỉ tính tối đa 1 báo thức hoàn thành (kể cả khi đặt nhiều chuông).
  int get completedAlarmCountToday => hasCompletedAlarmToday ? 1 : 0;
  WakeSuggestionInput get wakePreferences => _workspace.wakePreferences;
  AlarmServiceCapabilities? get capabilities => _capabilities;
  AlarmPermissionSnapshot get permissionSnapshot => _permissionSnapshot;
  AlarmRingPayload? get activeRingPayload => _activeRingPayload;
  String get lastSchedulerMessage => _lastSchedulerMessage;
  bool get isLoaded => _isLoaded;
  bool get isOsBridgeConnected => _alarmScheduler.isOsBridgeConnected;
  bool get scheduleChangedSinceAlarmSave => _scheduleChangedSinceAlarmSave;
  String get ownerScopeKey => _ownerScopeKey;
  bool get isAuthenticated => _isAuthenticated;
  int get pendingEventCount => _pendingEventCount;
  String? get serverSyncMessageVi => _serverSyncMessageVi;
  bool get isAlarmSyncDebugFixture => _alarmSyncGateway?.isDebugFixture ?? false;

  List<AlarmPermissionAction> get missingPermissionActions =>
      _permissionSnapshot.missingActions();

  bool get needsOsPermissions =>
      isOsBridgeConnected && !_permissionSnapshot.allGranted;

  Future<void> initialize() async {
    _workspace = await _repository.load();
    await refreshOsStatus();
    _isLoaded = true;
    notifyListeners();
    unawaited(syncScheduleWidget());
  }

  Future<void> waitForPendingServerSync() async {
    await _pendingServerSync;
  }

  /// Cập nhật ngữ cảnh tài khoản cho đồng bộ server, cô lập hồ sơ/TKB theo tài khoản (ON-06)
  /// mà KHÔNG xóa báo thức local trên máy.
  Future<void> setAccountContext({
    required String ownerScopeKey,
    required bool isAuthenticated,
  }) async {
    final String normalizedScope =
        ownerScopeKey.trim().isEmpty ? 'guest' : ownerScopeKey.trim();
    final bool scopeChanged = normalizedScope != _ownerScopeKey;
    final bool authChanged = isAuthenticated != _isAuthenticated;
    if (!scopeChanged && !authChanged) return;

    final String previousScope = _ownerScopeKey;
    if (scopeChanged) {
      await _repository.saveScopedAccountData(
        previousScope,
        profile: _workspace.profile,
        timetable: _workspace.timetable,
      );
    }

    _ownerScopeKey = normalizedScope;
    _isAuthenticated = isAuthenticated;
    _serverSyncMessageVi = null;

    if (scopeChanged) {
      bool workspaceDirty = false;
      List<AlarmConfig> nextAlarms = _workspace.alarms;
      if (_workspace.alarms.isNotEmpty) {
        bool updatedAny = false;
        final List<AlarmConfig> resetSync =
            _workspace.alarms.map((AlarmConfig a) {
          if (a.serverSyncedOwnerScope != null &&
              a.serverSyncedOwnerScope != normalizedScope) {
            updatedAny = true;
            return a.copyWith(
              serverSyncStatus: AlarmServerSyncStatus.localOnly,
              clearServerAlarmId: true,
              clearServerRevision: true,
              clearServerSyncedOwnerScope: true,
              clearLastServerSyncError: true,
            );
          }
          return a;
        }).toList(growable: false);
        if (updatedAny) {
          nextAlarms = resetSync;
          workspaceDirty = true;
        }
      }

      final ScopedAccountWorkspaceData? nextScoped =
          await _repository.loadScopedAccountData(normalizedScope);
      if (nextScoped != null) {
        _workspace = _workspace.copyWith(
          alarms: nextAlarms,
          profile: nextScoped.profile,
          timetable: nextScoped.timetable,
        );
        workspaceDirty = true;
      } else if (previousScope != 'guest') {
        // Đổi từ tài khoản A sang tài khoản B hoặc đăng xuất về khách:
        // cô lập hoàn toàn hồ sơ/TKB của A nhưng giữ nguyên báo thức local trên máy.
        _workspace = _workspace.copyWith(
          alarms: nextAlarms,
          profile: const StudyProfile(),
          timetable: WeeklyTimetable(),
        );
        workspaceDirty = true;
      } else if (workspaceDirty) {
        _workspace = _workspace.copyWith(alarms: nextAlarms);
      }

      if (workspaceDirty) {
        _workspace = await _repository.save(_workspace);
      }
    }

    await _refreshPendingEventCount();
    notifyListeners();

    if (_isAuthenticated && _alarmSyncGateway != null && _isLoaded) {
      _trackSync(syncAllAlarmsAndEvents());
    }
  }

  Future<void> _refreshPendingEventCount() async {
    final PendingAlarmEventStore? store = _pendingAlarmEventStore;
    if (store == null) {
      _pendingEventCount = 0;
      return;
    }
    final List<PendingAlarmServerEvent> pending =
        await store.loadEvents(_ownerScopeKey);
    _pendingEventCount = pending.length;
  }

  void _trackSync(Future<void> work) {
    _pendingServerSync = work;
  }

  String serverStatusLabelForAlarm(AlarmConfig alarm) {
    switch (alarm.serverSyncStatus) {
      case AlarmServerSyncStatus.synced:
        return isAlarmSyncDebugFixture ? 'Đã lưu trên máy' : 'Đã đồng bộ';
      case AlarmServerSyncStatus.syncing:
        return 'Đang đồng bộ';
      case AlarmServerSyncStatus.syncFailed:
        return 'Chưa đồng bộ';
      case AlarmServerSyncStatus.localOnly:
        return 'Chưa đồng bộ';
    }
  }

  /// Đồng bộ lại năng lực bridge, quyền OS và trạng thái chuông vừa mở từ màn khóa.
  Future<void> refreshOsStatus() async {
    _capabilities = await _alarmScheduler.checkCapabilities();
    _permissionSnapshot = await _alarmScheduler.getPermissionStatus();
    final AlarmRingPayload? pendingRing =
        await _alarmScheduler.consumePendingRingLaunch();
    if (pendingRing != null) {
      final String today = todayDateIso;
      final int? ringTs = pendingRing.triggeredAtEpochMillis;
      final String ringDateIso = (ringTs != null && ringTs > 0)
          ? formatDateIso(DateTime.fromMillisecondsSinceEpoch(ringTs))
          : today;
      final AlarmOccurrenceRecord? existingToday =
          occurrenceForDate(pendingRing.alarmId, today);
      final AlarmOccurrenceRecord? existingRingDate =
          occurrenceForDate(pendingRing.alarmId, ringDateIso);
      final bool isStalePreviousDayOrExpired = ringTs != null &&
          ringTs > 0 &&
          (ringDateIso != today ||
              (_nowProvider().millisecondsSinceEpoch - ringTs) >
                  const Duration(hours: 2).inMilliseconds);
      final bool resolvedOnRingDate = existingRingDate != null &&
          existingRingDate.isTerminal &&
          (ringTs == null || ringTs <= existingRingDate.updatedAtEpochMs);
      final bool resolvedToday = existingToday != null &&
          existingToday.isTerminal &&
          (ringTs == null || ringTs <= existingToday.updatedAtEpochMs);
      final bool alreadyResolvedForThisLaunch =
          isStalePreviousDayOrExpired || resolvedOnRingDate || resolvedToday;
      if (!alreadyResolvedForThisLaunch) {
        _activeRingPayload = pendingRing;
        await _upsertOccurrence(
          AlarmOccurrenceRecord(
            alarmId: pendingRing.alarmId,
            occurrenceDate: today,
            state: AlarmOccurrenceState.ringing,
            updatedAtEpochMs: _nowProvider().millisecondsSinceEpoch,
            subjectCode:
                pendingRing.subjectCode ?? existingToday?.subjectCode,
            triggeredAtEpochMs: ringTs ?? existingToday?.triggeredAtEpochMs,
          ),
          notify: false,
        );
      } else {
        if (_activeRingPayload?.alarmId == pendingRing.alarmId) {
          _activeRingPayload = null;
        }
        await _alarmScheduler.triggerEmergencyStop(pendingRing.alarmId);
      }
    }

    if (isOsBridgeConnected && !_permissionSnapshot.allGranted) {
      _lastSchedulerMessage = AppStrings.alarmPermissionMissingExplain;
      await _downgradeStaleReadyAlarmsIfMissingPermissions();
    } else if (_capabilities != null) {
      _lastSchedulerMessage = _capabilities!.statusSummaryVi;
    }
    notifyListeners();
  }

  Future<void> _downgradeStaleReadyAlarmsIfMissingPermissions() async {
    bool changed = false;
    final List<AlarmConfig> updated = _workspace.alarms.map((AlarmConfig a) {
      if (a.enabled && a.syncStatus == AlarmSyncStatus.scheduledReady) {
        changed = true;
        return a.copyWith(syncStatus: AlarmSyncStatus.osPermissionMissing);
      }
      return a;
    }).toList(growable: false);

    if (changed) {
      _workspace = _workspace.copyWith(alarms: updated);
      _workspace = await _repository.save(_workspace);
    }
  }

  /// Trạng thái hiển thị chuẩn cho mỗi báo thức.
  ///
  /// CHỈ báo `Đã sẵn sàng` khi bridge nối thành công, tất cả quyền OS đã cấp,
  /// và Android OS xác nhận đặt lịch thành công (`scheduledReady`).
  String statusLabelForAlarm(AlarmConfig alarm) {
    if (!isOsBridgeConnected) {
      return AppStrings.alarmSavedConfigOnly;
    }
    if (!alarm.enabled) {
      return AppStrings.alarmSavedConfigOnly;
    }
    switch (alarm.syncStatus) {
      case AlarmSyncStatus.scheduledReady:
        if (!_permissionSnapshot.allGranted) {
          return AppStrings.alarmPermissionMissingLabel;
        }
        return AppStrings.alarmReadyOs;
      case AlarmSyncStatus.pendingOsSync:
        return 'Đang đồng bộ hệ thống';
      case AlarmSyncStatus.osPermissionMissing:
        return AppStrings.alarmPermissionMissingLabel;
      case AlarmSyncStatus.osFailed:
        return 'Chưa đặt được lịch chuông';
      case AlarmSyncStatus.savedConfigOnly:
        return AppStrings.alarmSavedConfigOnly;
    }
  }

  String explainAlarmModeAndSubject(AlarmConfig alarm) {
    final StringBuffer buffer = StringBuffer();
    if (alarm.mode == AlarmMode.challenge) {
      final String scopeTag =
          alarm.isExtraChallenge ? ' · Ngoài giờ dậy' : ' · Giữ chuỗi ngày';
      buffer.write(
        '${alarm.challengeStyle.labelVi} (${alarm.challengeStyle.xpHintVi})$scopeTag',
      );
    } else {
      buffer.write('${AppStrings.normalModeTitle}: ${AppStrings.normalModeDesc}');
    }
    buffer.write(' · ');
    switch (alarm.subjectRule) {
      case AlarmSubjectRule.todaySchedule:
        buffer.write('Môn ôn: Theo lịch học hôm nay');
        break;
      case AlarmSubjectRule.priorityWeak:
        buffer.write('Môn ôn: Ưu tiên môn yếu / thi');
        break;
      case AlarmSubjectRule.fixedSubject:
        final String name = alarm.subjectCode != null
            ? SubjectCatalog.nameFor(alarm.subjectCode!)
            : 'Toán';
        buffer.write('Môn cố định: $name');
        if (alarm.subjectCode != null && !SubjectCatalog.isApproved(alarm.subjectCode!)) {
          buffer.write(' (chưa có câu duyệt)');
        }
        break;
      case AlarmSubjectRule.none:
        buffer.write('Chỉ báo thức');
        break;
    }
    return buffer.toString();
  }

  String labelForPermissionAction(AlarmPermissionAction action) {
    switch (action) {
      case AlarmPermissionAction.exactAlarmSettings:
        return 'Cấp quyền Báo thức chính xác';
      case AlarmPermissionAction.notificationSettings:
        return 'Bật quyền Thông báo';
      case AlarmPermissionAction.fullScreenIntentSettings:
        return 'Cho phép hiện trên màn khóa';
      case AlarmPermissionAction.batteryOptimizationSettings:
        return 'Kiểm tra Tiết kiệm pin';
    }
  }

  Future<bool> openPermissionSettings(AlarmPermissionAction action) {
    return _alarmScheduler.openPermissionSettings(action);
  }

  /// Dừng âm và rung NGAY TRÊN MÁY; ghi nhận sự kiện server thực hiện sau và
  /// tuyệt đối không đặt lịch lại hay phát lại chuông.
  Future<AlarmScheduleResult> triggerEmergencyStop({
    String? alarmId,
    String? activeSessionId,
  }) async {
    final String targetAlarmId =
        alarmId ?? _activeRingPayload?.alarmId ?? 'primary_morning';
    final AlarmScheduleResult result =
        await _alarmScheduler.triggerEmergencyStop(targetAlarmId);
    _activeRingPayload = null;
    _permissionSnapshot = result.permissionSnapshot;
    _lastSchedulerMessage = result.messageVi;
    final AlarmOccurrenceRecord? existing = occurrenceForToday(targetAlarmId);
    await _upsertOccurrence(
      AlarmOccurrenceRecord(
        alarmId: targetAlarmId,
        occurrenceDate: todayDateIso,
        state: AlarmOccurrenceState.dismissed,
        updatedAtEpochMs: _nowProvider().millisecondsSinceEpoch,
        subjectCode: existing?.subjectCode,
        sessionId: activeSessionId ?? existing?.sessionId,
        questionId: existing?.questionId,
        triggeredAtEpochMs: existing?.triggeredAtEpochMs,
      ),
      notify: false,
    );
    notifyListeners();

    if (activeSessionId != null && activeSessionId.isNotEmpty) {
      final DateTime now = _nowProvider();
      final PendingAlarmServerEvent event = PendingAlarmServerEvent(
        idempotencyKey: LocalIdGenerator.nextUuidV4(),
        ownerScopeKey: _ownerScopeKey,
        sessionId: activeSessionId,
        alarmId: targetAlarmId,
        eventType: 'dismiss',
        version: 1,
        occurredAtUtcIso: now.toUtc().toIso8601String(),
        createdAtEpochMs: now.millisecondsSinceEpoch,
      );
      await _dispatchOrQueueEmergencyEvent(event);
    }
    return result;
  }

  Future<void> _dispatchOrQueueEmergencyEvent(
    PendingAlarmServerEvent event,
  ) async {
    final AlarmSyncGateway? gateway = _alarmSyncGateway;
    final PendingAlarmEventStore? eventStore = _pendingAlarmEventStore;
    if (eventStore != null) {
      await eventStore.enqueue(event);
      await _refreshPendingEventCount();
      notifyListeners();
    }

    if (!_isAuthenticated || gateway == null) return;

    try {
      await gateway.sendSessionLifecycleEvent(event);
      if (eventStore != null) {
        await eventStore.removeByIdempotencyKey(
          ownerScopeKey: event.ownerScopeKey,
          idempotencyKey: event.idempotencyKey,
        );
        await _refreshPendingEventCount();
      }
      _serverSyncMessageVi = 'Đã lưu trạng thái Dừng khẩn cấp (không phát lại chuông).';
      notifyListeners();
    } catch (_) {
      // Lỗi mạng/token/server không ảnh hưởng đến việc chuông đã tắt an toàn trên máy.
      _serverSyncMessageVi =
          'Chuông đã tắt trên máy; sự kiện sẽ đồng bộ lại sau khi đăng nhập và có mạng.';
      notifyListeners();
    }
  }

  Future<AlarmScheduleResult> snoozeActiveAlarm({int minutes = 5}) async {
    final AlarmRingPayload? ring = _activeRingPayload;
    final AlarmConfig target = _findAlarmForRing(ring);
    final AlarmScheduleResult result =
        await _alarmScheduler.snoozeAlarm(target, minutes: minutes);
    _permissionSnapshot = result.permissionSnapshot;
    _lastSchedulerMessage = result.messageVi;
    if (result.errorCode == AlarmBridgeErrorCode.ok) {
      _activeRingPayload = null;
    }
    notifyListeners();
    return result;
  }

  void dismissActiveRingUi() {
    _activeRingPayload = null;
    notifyListeners();
  }

  Future<AlarmOccurrenceRecord> _upsertOccurrence(
    AlarmOccurrenceRecord nextRecord, {
    bool notify = true,
  }) async {
    final List<AlarmOccurrenceRecord> list =
        List<AlarmOccurrenceRecord>.from(_workspace.alarmOccurrences);
    final int idx = list.indexWhere(
      (AlarmOccurrenceRecord o) => o.occurrenceKey == nextRecord.occurrenceKey,
    );
    if (idx >= 0) {
      list[idx] = nextRecord;
    } else {
      list.add(nextRecord);
    }
    // Giữ tối đa 30 bản ghi gần nhất để tránh phình bộ nhớ cục bộ
    if (list.length > 30) {
      list.sort(
        (AlarmOccurrenceRecord a, AlarmOccurrenceRecord b) =>
            a.updatedAtEpochMs.compareTo(b.updatedAtEpochMs),
      );
      list.removeRange(0, list.length - 30);
    }
    _workspace = _workspace.copyWith(alarmOccurrences: list);
    _workspace = await _repository.save(_workspace);
    if (notify) {
      notifyListeners();
    }
    return nextRecord;
  }

  Future<AlarmOccurrenceRecord> markAlarmQuestionOpened({
    required String alarmId,
    String? subjectCode,
    String? sessionId,
    String? questionId,
    bool hasSyncError = false,
  }) async {
    _activeRingPayload = null;
    final AlarmConfig? targetAlarm = alarmById(alarmId);
    if (targetAlarm == null || targetAlarm.mode == AlarmMode.challenge) {
      await _alarmScheduler.armChallengeWatchdog(alarmId);
    }
    final AlarmOccurrenceRecord? prev = occurrenceForToday(alarmId);
    return _upsertOccurrence(
      AlarmOccurrenceRecord(
        alarmId: alarmId,
        occurrenceDate: todayDateIso,
        state: AlarmOccurrenceState.questionOpen,
        updatedAtEpochMs: _nowProvider().millisecondsSinceEpoch,
        subjectCode: subjectCode ?? prev?.subjectCode,
        sessionId: sessionId ?? prev?.sessionId,
        questionId: questionId ?? prev?.questionId,
        hasSyncError: hasSyncError,
        triggeredAtEpochMs: prev?.triggeredAtEpochMs,
      ),
    );
  }

  /// Hết giờ `02:00` mà chưa giải xong câu hỏi báo thức chính -> bật chuông nổ lại ngay lập tức (`T130`).
  Future<void> retriggerChallengeAlarmOnTimeout(String alarmId) async {
    final AlarmOccurrenceRecord? occ = occurrenceForToday(alarmId);
    final AlarmConfig cfg = alarmById(alarmId) ??
        _workspace.primaryAlarm ??
        AlarmConfig(
          id: alarmId,
          hour: 6,
          minute: 0,
          mode: AlarmMode.challenge,
          subjectCode: occ?.subjectCode,
        );
    _activeRingPayload = AlarmRingPayload(
      alarmId: alarmId,
      mode: AlarmMode.challenge,
      formattedTime: cfg.formattedTime,
      triggeredAtEpochMillis: _nowProvider().millisecondsSinceEpoch,
      subjectCode: occ?.subjectCode ?? cfg.subjectCode,
      label: cfg.label.isNotEmpty
          ? cfg.label
          : 'Hết giờ 02:00 — Giải câu hỏi để tắt chuông!',
    );
    await _alarmScheduler.retriggerChallengeAlarm(alarmId);
    notifyListeners();
  }

  /// Gia hạn thêm 120s watchdog trên OS khi học sinh bấm `Đổi câu khác` (`T130`).
  Future<void> refreshChallengeWatchdog(String alarmId) async {
    await _alarmScheduler.armChallengeWatchdog(alarmId);
  }

  Future<void> markAlarmOccurrenceSubmitted({
    required String alarmId,
    String? sessionId,
    String? questionId,
    bool hasSyncError = false,
  }) async {
    final AlarmOccurrenceRecord? prev = occurrenceForToday(alarmId);
    if (prev != null && prev.isTerminal) return;
    await _upsertOccurrence(
      AlarmOccurrenceRecord(
        alarmId: alarmId,
        occurrenceDate: todayDateIso,
        state: AlarmOccurrenceState.submitted,
        updatedAtEpochMs: _nowProvider().millisecondsSinceEpoch,
        subjectCode: prev?.subjectCode,
        sessionId: sessionId ?? prev?.sessionId,
        questionId: questionId ?? prev?.questionId,
        hasSyncError: hasSyncError,
        triggeredAtEpochMs: prev?.triggeredAtEpochMs,
      ),
    );
  }

  Future<void> markAlarmOccurrenceSyncError({
    required String alarmId,
    String? sessionId,
    String? questionId,
  }) async {
    final AlarmOccurrenceRecord? prev = occurrenceForToday(alarmId);
    if (prev == null || prev.isTerminal) return;
    await _upsertOccurrence(
      prev.copyWith(
        updatedAtEpochMs: _nowProvider().millisecondsSinceEpoch,
        sessionId: sessionId ?? prev.sessionId,
        questionId: questionId ?? prev.questionId,
        hasSyncError: true,
      ),
    );
  }

  Future<void> markAlarmOccurrenceCompleted({
    required String alarmId,
    String? sessionId,
    String? questionId,
    bool hasSyncError = false,
  }) async {
    final AlarmOccurrenceRecord? prev = occurrenceForToday(alarmId);
    final bool isExtra = isExtraChallengeAlarm(alarmId);
    final bool alreadyCompletedAnother = !isExtra &&
        hasCompletedAlarmToday &&
        prev?.state != AlarmOccurrenceState.completed;
    await _upsertOccurrence(
      AlarmOccurrenceRecord(
        alarmId: alarmId,
        occurrenceDate: todayDateIso,
        state: alreadyCompletedAnother
            ? AlarmOccurrenceState.dismissed
            : AlarmOccurrenceState.completed,
        updatedAtEpochMs: _nowProvider().millisecondsSinceEpoch,
        subjectCode: prev?.subjectCode,
        sessionId: sessionId ?? prev?.sessionId,
        questionId: questionId ?? prev?.questionId,
        hasSyncError: hasSyncError,
        triggeredAtEpochMs: prev?.triggeredAtEpochMs,
      ),
    );
    if (_activeRingPayload?.alarmId == alarmId) {
      _activeRingPayload = null;
    }
    await _alarmScheduler.triggerEmergencyStop(alarmId);
    if (!alreadyCompletedAnother && !isExtra) {
      await awardWakeOnTimeIfEligible(isChallenge: true);
    }
  }

  Future<void> markAlarmOccurrenceSkipped({
    required String alarmId,
    String? sessionId,
    String? questionId,
    bool hasSyncError = false,
  }) async {
    final AlarmOccurrenceRecord? prev = occurrenceForToday(alarmId);
    await _upsertOccurrence(
      AlarmOccurrenceRecord(
        alarmId: alarmId,
        occurrenceDate: todayDateIso,
        state: AlarmOccurrenceState.skipped,
        updatedAtEpochMs: _nowProvider().millisecondsSinceEpoch,
        subjectCode: prev?.subjectCode,
        sessionId: sessionId ?? prev?.sessionId,
        questionId: questionId ?? prev?.questionId,
        hasSyncError: hasSyncError,
        triggeredAtEpochMs: prev?.triggeredAtEpochMs,
      ),
    );
    if (_activeRingPayload?.alarmId == alarmId) {
      _activeRingPayload = null;
    }
    await _alarmScheduler.triggerEmergencyStop(alarmId);
  }

  AlarmConfig _findAlarmForRing(AlarmRingPayload? ring) {
    if (ring != null) {
      for (final AlarmConfig alarm in _workspace.alarms) {
        if (alarm.id == ring.alarmId) {
          return alarm;
        }
      }
      final List<String> parts = ring.formattedTime.split(':');
      final int hour = parts.length == 2 ? (int.tryParse(parts[0]) ?? 6) : 6;
      final int minute = parts.length == 2 ? (int.tryParse(parts[1]) ?? 0) : 0;
      return AlarmConfig(
        id: ring.alarmId,
        hour: hour,
        minute: minute,
        mode: ring.mode,
        subjectCode: ring.subjectCode,
        label: ring.label,
      );
    }
    return _workspace.primaryAlarm ??
        const AlarmConfig(id: 'primary_morning', hour: 6, minute: 0);
  }

  Future<void> completeOnboardingAsLater({required bool alarmOnly}) async {
    _workspace = _workspace.copyWith(
      onboardingCompleted: true,
      profile: _workspace.profile.copyWith(alarmOnlyMode: alarmOnly),
    );
    _workspace = await _repository.save(_workspace);
    notifyListeners();
  }

  Future<void> saveStudyProfile(StudyProfile nextProfile) async {
    final Set<String> selectedSet = nextProfile.selectedSubjectCodes.toSet();
    final List<PrioritySubject> cleanPriorities = nextProfile.prioritySubjects
        .where((PrioritySubject p) => selectedSet.contains(p.subjectCode))
        .take(StudyProfile.maxPrioritySubjects)
        .toList(growable: false);

    final StudyProfile normalized = nextProfile.copyWith(
      prioritySubjects: cleanPriorities,
      goalLabel: nextProfile.goalLabel.trim(),
    );

    _workspace = _workspace.copyWith(
      onboardingCompleted: true,
      profile: normalized,
    );
    _workspace = await _repository.save(_workspace);
    await _repository.saveScopedAccountData(
      _ownerScopeKey,
      profile: _workspace.profile,
      timetable: _workspace.timetable,
    );
    notifyListeners();
    unawaited(syncScheduleWidget());
  }

  Future<void> toggleRestDay(int weekday, bool isRestDay) async {
    final DaySchedule current = _workspace.timetable.dayFor(weekday);
    final WeeklyTimetable nextTimetable = _workspace.timetable.updateDay(
      current.copyWith(isRestDay: isRestDay),
    );
    await _commitTimetable(nextTimetable);
  }

  Future<void> addTimetableEntry({
    required int weekday,
    required String subjectCode,
    required int startMinutes,
    String note = '',
  }) async {
    final DaySchedule day = _workspace.timetable.dayFor(weekday);
    final String id =
        'w${weekday}_${DateTime.now().microsecondsSinceEpoch}_${day.entries.length}';
    final TimetableEntry entry = TimetableEntry(
      id: id,
      subjectCode: subjectCode,
      startMinutes: startMinutes,
      note: note.trim(),
    );
    final List<TimetableEntry> nextEntries = <TimetableEntry>[
      ...day.entries,
      entry,
    ];
    final WeeklyTimetable nextTimetable = _workspace.timetable.updateDay(
      day.copyWith(isRestDay: false, entries: nextEntries),
    );
    await _commitTimetable(nextTimetable);
  }

  Future<void> updateTimetableEntry({
    required int weekday,
    required TimetableEntry updated,
  }) async {
    final DaySchedule day = _workspace.timetable.dayFor(weekday);
    final List<TimetableEntry> nextEntries = day.entries
        .map((TimetableEntry e) => e.id == updated.id ? updated : e)
        .toList(growable: false);
    final WeeklyTimetable nextTimetable = _workspace.timetable.updateDay(
      day.copyWith(entries: nextEntries),
    );
    await _commitTimetable(nextTimetable);
  }

  Future<void> deleteTimetableEntry({
    required int weekday,
    required String entryId,
  }) async {
    final DaySchedule day = _workspace.timetable.dayFor(weekday);
    final List<TimetableEntry> nextEntries = day.entries
        .where((TimetableEntry e) => e.id != entryId)
        .toList(growable: false);
    final WeeklyTimetable nextTimetable = _workspace.timetable.updateDay(
      day.copyWith(entries: nextEntries),
    );
    await _commitTimetable(nextTimetable);
  }

  Future<void> replaceEntireTimetable(WeeklyTimetable nextTimetable) async {
    await _commitTimetable(nextTimetable);
  }

  /// Lưu thời khóa biểu mới nhưng TUYỆT ĐỐI không tự thay đổi giờ báo thức đã chọn.
  Future<void> _commitTimetable(WeeklyTimetable nextTimetable) async {
    _workspace = _workspace.copyWith(timetable: nextTimetable);
    if (_workspace.alarms.isNotEmpty) {
      _scheduleChangedSinceAlarmSave = true;
    }
    _workspace = await _repository.save(_workspace);
    await _repository.saveScopedAccountData(
      _ownerScopeKey,
      profile: _workspace.profile,
      timetable: _workspace.timetable,
    );
    notifyListeners();
    unawaited(syncScheduleWidget());
  }

  WakeSuggestionResult previewWakeSuggestion(WakeSuggestionInput input) {
    return WakeSuggestionCalculator.calculate(input);
  }

  Future<void> updateWakePreferences(WakeSuggestionInput input) async {
    _workspace = _workspace.copyWith(wakePreferences: input);
    _workspace = await _repository.save(_workspace);
    notifyListeners();
  }

  Future<AlarmScheduleResult> saveAlarm(
    AlarmConfig draft, {
    WakeSuggestionInput? usedWakePreferences,
  }) async {
    // 1. Lưu và lập lịch local TRƯỚC, tuyệt đối không chờ backend.
    final AlarmScheduleResult result =
        await _alarmScheduler.scheduleAlarm(draft);
    _permissionSnapshot = result.permissionSnapshot;
    _lastSchedulerMessage = result.messageVi;

    final bool shouldSyncServer =
        _isAuthenticated && _alarmSyncGateway != null;
    final AlarmConfig persistedAlarm = draft.copyWith(
      syncStatus: result.status,
      serverSyncStatus: shouldSyncServer
          ? AlarmServerSyncStatus.syncing
          : AlarmServerSyncStatus.localOnly,
      clearLastServerSyncError: true,
    );

    final int existingIndex =
        _workspace.alarms.indexWhere((AlarmConfig a) => a.id == draft.id);
    final AlarmConfig? previousAlarm =
        existingIndex >= 0 ? _workspace.alarms[existingIndex] : null;
    final List<AlarmConfig> nextAlarms = List<AlarmConfig>.from(_workspace.alarms);
    if (existingIndex >= 0) {
      nextAlarms[existingIndex] = persistedAlarm;
    } else {
      nextAlarms.add(persistedAlarm);
    }

    List<AlarmOccurrenceRecord> nextOccurrences = _workspace.alarmOccurrences;
    if (persistedAlarm.enabled) {
      final String today = todayDateIso;
      final AlarmOccurrenceRecord? existingOcc =
          occurrenceForDate(persistedAlarm.id, today);
      final bool timeChanged = previousAlarm != null &&
          (previousAlarm.hour != persistedAlarm.hour ||
              previousAlarm.minute != persistedAlarm.minute);
      if (existingOcc == null || (timeChanged && !existingOcc.isWaitingQuestion)) {
        final List<AlarmOccurrenceRecord> mutable =
            List<AlarmOccurrenceRecord>.from(nextOccurrences);
        mutable.removeWhere(
          (AlarmOccurrenceRecord o) =>
              o.alarmId == persistedAlarm.id && o.occurrenceDate == today,
        );
        mutable.add(
          AlarmOccurrenceRecord(
            alarmId: persistedAlarm.id,
            occurrenceDate: today,
            state: AlarmOccurrenceState.scheduled,
            updatedAtEpochMs: _nowProvider().millisecondsSinceEpoch,
            subjectCode: persistedAlarm.subjectCode,
          ),
        );
        nextOccurrences = mutable;
      }
    }

    _workspace = _workspace.copyWith(
      onboardingCompleted: true,
      alarms: nextAlarms,
      alarmOccurrences: nextOccurrences,
      wakePreferences: usedWakePreferences ?? _workspace.wakePreferences,
    );
    _scheduleChangedSinceAlarmSave = false;
    _workspace = await _repository.save(_workspace);
    notifyListeners();
    unawaited(syncScheduleWidget());

    if (shouldSyncServer) {
      _trackSync(_syncSingleAlarmToServer(persistedAlarm.id));
    }
    return result;
  }

  Future<void> toggleAlarmEnabled(String alarmId, bool enabled) async {
    final int idx =
        _workspace.alarms.indexWhere((AlarmConfig a) => a.id == alarmId);
    if (idx < 0) return;

    final AlarmConfig updated = _workspace.alarms[idx].copyWith(enabled: enabled);
    final AlarmScheduleResult result = enabled
        ? await _alarmScheduler.scheduleAlarm(updated)
        : await _alarmScheduler.cancelAlarm(alarmId);

    _permissionSnapshot = result.permissionSnapshot;
    _lastSchedulerMessage = result.messageVi;

    final bool shouldSyncServer =
        _isAuthenticated && _alarmSyncGateway != null;
    final List<AlarmConfig> nextAlarms = List<AlarmConfig>.from(_workspace.alarms);
    nextAlarms[idx] = updated.copyWith(
      syncStatus: result.status,
      serverSyncStatus: shouldSyncServer
          ? AlarmServerSyncStatus.syncing
          : AlarmServerSyncStatus.localOnly,
      clearLastServerSyncError: true,
    );
    _workspace = _workspace.copyWith(alarms: nextAlarms);
    _workspace = await _repository.save(_workspace);
    notifyListeners();
    unawaited(syncScheduleWidget());

    if (shouldSyncServer) {
      _trackSync(_syncSingleAlarmToServer(alarmId));
    }
  }

  Future<void> deleteAlarm(String alarmId) async {
    final int idx =
        _workspace.alarms.indexWhere((AlarmConfig a) => a.id == alarmId);
    final String? serverIdToDelete =
        idx >= 0 ? _workspace.alarms[idx].serverAlarmId : null;
    final String? syncedScope =
        idx >= 0 ? _workspace.alarms[idx].serverSyncedOwnerScope : null;

    await _alarmScheduler.cancelAlarm(alarmId);
    final List<AlarmConfig> nextAlarms = _workspace.alarms
        .where((AlarmConfig a) => a.id != alarmId)
        .toList(growable: false);
    _workspace = _workspace.copyWith(alarms: nextAlarms);
    _workspace = await _repository.save(_workspace);
    notifyListeners();

    final AlarmSyncGateway? gateway = _alarmSyncGateway;
    if (_isAuthenticated &&
        gateway != null &&
        serverIdToDelete != null &&
        serverIdToDelete.isNotEmpty &&
        syncedScope == _ownerScopeKey) {
      _trackSync(_deleteRemoteAlarmBestEffort(gateway, serverIdToDelete));
    }
  }

  Future<void> _deleteRemoteAlarmBestEffort(
    AlarmSyncGateway gateway,
    String serverAlarmId,
  ) async {
    try {
      await gateway.deleteRemoteAlarm(serverAlarmId: serverAlarmId);
    } catch (_) {
      // Lỗi xóa trên server không khôi phục chuông đã tắt/xóa cục bộ.
    }
  }

  Future<void> syncAllAlarmsAndEvents() async {
    if (!_isAuthenticated || _alarmSyncGateway == null) return;
    for (final AlarmConfig alarm in List<AlarmConfig>.from(_workspace.alarms)) {
      if (alarm.serverSyncStatus != AlarmServerSyncStatus.synced ||
          alarm.serverSyncedOwnerScope != _ownerScopeKey) {
        await _syncSingleAlarmToServer(alarm.id);
      }
    }
    await _flushPendingAlarmEvents();
  }

  Future<void> _flushPendingAlarmEvents() async {
    final AlarmSyncGateway? gateway = _alarmSyncGateway;
    final PendingAlarmEventStore? eventStore = _pendingAlarmEventStore;
    if (!_isAuthenticated || gateway == null || eventStore == null) return;

    final List<PendingAlarmServerEvent> pending =
        await eventStore.loadEvents(_ownerScopeKey);
    for (final PendingAlarmServerEvent event in pending) {
      try {
        await gateway.sendSessionLifecycleEvent(event);
        await eventStore.removeByIdempotencyKey(
          ownerScopeKey: event.ownerScopeKey,
          idempotencyKey: event.idempotencyKey,
        );
      } catch (_) {
        // Dừng flush khi server chưa sẵn sàng, giữ nguyên hàng đợi.
        break;
      }
    }
    await _refreshPendingEventCount();
    notifyListeners();
  }

  Future<void> _syncSingleAlarmToServer(String alarmId) async {
    final AlarmSyncGateway? gateway = _alarmSyncGateway;
    if (!_isAuthenticated || gateway == null) return;

    final int idx =
        _workspace.alarms.indexWhere((AlarmConfig a) => a.id == alarmId);
    if (idx < 0) return;

    final AlarmConfig target = _workspace.alarms[idx];
    final String scopeAtStart = _ownerScopeKey;
    try {
      final RemoteAlarmRecord remote = await gateway.upsertRemoteAlarm(
        localAlarm: target,
        timeZone: 'Asia/Ho_Chi_Minh',
        idempotencyKey: LocalIdGenerator.nextUuidV4(),
      );
      if (_ownerScopeKey != scopeAtStart) return;
      final int currentIdx =
          _workspace.alarms.indexWhere((AlarmConfig a) => a.id == alarmId);
      if (currentIdx < 0) return;
      final List<AlarmConfig> next = List<AlarmConfig>.from(_workspace.alarms);
      // Tuyệt đối giữ nguyên local syncStatus (OS) khi cập nhật server metadata.
      next[currentIdx] = next[currentIdx].copyWith(
        serverSyncStatus: AlarmServerSyncStatus.synced,
        serverAlarmId: remote.serverAlarmId,
        serverRevision: remote.revision,
        serverSyncedOwnerScope: scopeAtStart,
        clearLastServerSyncError: true,
      );
      _workspace = _workspace.copyWith(alarms: next);
      _workspace = await _repository.save(_workspace);
      _serverSyncMessageVi = gateway.isDebugFixture
          ? 'Đã lưu cấu hình báo thức trên máy.'
          : 'Đã lưu cấu hình báo thức.';
      notifyListeners();
    } on PersonalApiException catch (error) {
      if (_ownerScopeKey != scopeAtStart) return;
      await _markAlarmSyncFailed(alarmId, error.messageVi);
    } catch (_) {
      if (_ownerScopeKey != scopeAtStart) return;
      await _markAlarmSyncFailed(
        alarmId,
        'Mạng hơi chập chờn — báo thức trên máy vẫn hoạt động bình thường.',
      );
    }
  }

  Future<void> _markAlarmSyncFailed(String alarmId, String messageVi) async {
    final int currentIdx =
        _workspace.alarms.indexWhere((AlarmConfig a) => a.id == alarmId);
    if (currentIdx < 0) return;
    final List<AlarmConfig> next = List<AlarmConfig>.from(_workspace.alarms);
    next[currentIdx] = next[currentIdx].copyWith(
      serverSyncStatus: AlarmServerSyncStatus.syncFailed,
      lastServerSyncErrorVi: messageVi,
    );
    _workspace = _workspace.copyWith(alarms: next);
    _workspace = await _repository.save(_workspace);
    _serverSyncMessageVi = messageVi;
    notifyListeners();
  }

  Future<void> resetLocalWorkspace() async {
    await _repository.clear();
    _workspace = GuestWorkspace.initial();
    _activeRingPayload = null;
    _scheduleChangedSinceAlarmSave = false;
    await refreshOsStatus();
  }

  /// Xóa dữ liệu hồ sơ/TKB của tài khoản vừa xóa (`ON-06`), nhưng vẫn giữ nguyên báo thức local trên máy.
  Future<void> clearDeletedAccountWorkspace(String deletedScopeKey) async {
    await _repository.clearScopedAccountData(deletedScopeKey);
    _ownerScopeKey = 'guest';
    _isAuthenticated = false;
    _serverSyncMessageVi = null;
    _workspace = _workspace.copyWith(
      onboardingCompleted: false,
      profile: const StudyProfile(),
      timetable: WeeklyTimetable(),
    );
    _workspace = await _repository.save(_workspace);
    notifyListeners();
    unawaited(syncScheduleWidget());
  }

  List<DailyTodoTask> get dailyTasks => _workspace.dailyTasks;

  List<DayScheduleBlock> timelineForDate(DateTime date) {
    return DayScheduleBlock.buildForDate(
      date: date,
      timetable: _workspace.timetable,
      tasks: _workspace.dailyTasks,
      doneScheduleKeys: _workspace.doneScheduleKeys.toSet(),
    );
  }

  Future<void> addDailyTodoTask({
    required String title,
    required DateTime date,
    required int startMinutes,
    int durationMinutes = 45,
    String? subjectCode,
    DailyTodoCategory category = DailyTodoCategory.selfStudy,
    bool remindOnTime = true,
    String note = '',
  }) async {
    final String cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return;
    final DailyTodoTask task = DailyTodoTask(
      id: 'todo_${LocalIdGenerator.nextUuidV4()}',
      title: cleanTitle,
      dateIso: formatDateIso(date),
      startMinutes: startMinutes.clamp(0, 1439),
      durationMinutes: durationMinutes.clamp(15, 240),
      subjectCode: subjectCode,
      category: category,
      isDone: false,
      remindOnTime: remindOnTime,
      note: note.trim(),
    );
    final List<DailyTodoTask> nextTasks = <DailyTodoTask>[
      ..._workspace.dailyTasks,
      task,
    ];
    _workspace = _workspace.copyWith(dailyTasks: nextTasks);
    _workspace = await _repository.save(_workspace);
    notifyListeners();
    if (task.remindOnTime) {
      await _scheduleWidgetBridge.scheduleTaskReminder(task);
    }
    await syncScheduleWidget();
  }

  Future<void> toggleBlockDone(DayScheduleBlock block, DateTime date) async {
    if (block.isFromTimetable) {
      final String? key = block.timetableDoneKey;
      if (key == null) return;
      final Set<String> nextDone = _workspace.doneScheduleKeys.toSet();
      if (nextDone.contains(key)) {
        nextDone.remove(key);
      } else {
        nextDone.add(key);
      }
      _workspace = _workspace.copyWith(
        doneScheduleKeys: nextDone.toList(growable: false),
      );
      _workspace = await _repository.save(_workspace);
      notifyListeners();
      await syncScheduleWidget();
      return;
    }

    final List<DailyTodoTask> nextTasks = <DailyTodoTask>[];
    DailyTodoTask? toggledTask;
    final String nowIso = _nowProvider().toIso8601String();
    for (final DailyTodoTask item in _workspace.dailyTasks) {
      if (item.id == block.id) {
        final bool nextDone = !item.isDone;
        toggledTask = item.copyWith(
          isDone: nextDone,
          doneAtIso: nextDone ? nowIso : null,
          clearDoneAt: !nextDone,
        );
        nextTasks.add(toggledTask);
      } else {
        nextTasks.add(item);
      }
    }
    _workspace = _workspace.copyWith(dailyTasks: nextTasks);
    _workspace = await _repository.save(_workspace);
    notifyListeners();

    if (toggledTask != null) {
      if (toggledTask.isDone) {
        await _scheduleWidgetBridge.cancelTaskReminder(toggledTask.id);
      } else if (toggledTask.remindOnTime) {
        await _scheduleWidgetBridge.scheduleTaskReminder(toggledTask);
      }
    }
    await syncScheduleWidget();
  }

  Future<void> deleteDailyTodoTask(String taskId) async {
    final List<DailyTodoTask> nextTasks = _workspace.dailyTasks
        .where((DailyTodoTask t) => t.id != taskId)
        .toList(growable: false);
    _workspace = _workspace.copyWith(dailyTasks: nextTasks);
    _workspace = await _repository.save(_workspace);
    notifyListeners();
    await _scheduleWidgetBridge.cancelTaskReminder(taskId);
    await syncScheduleWidget();
  }

  ScheduleWidgetSnapshot buildWidgetSnapshotForDate(DateTime date) {
    final List<DayScheduleBlock> blocks = timelineForDate(date);
    final int doneCount =
        blocks.where((DayScheduleBlock b) => b.isDone).length;
    final List<DayScheduleBlock> prioritized = <DayScheduleBlock>[
      ...blocks.where((DayScheduleBlock b) => !b.isDone),
      ...blocks.where((DayScheduleBlock b) => b.isDone),
    ].take(4).toList(growable: false);

    final AlarmConfig? nextAlarm = _workspace.alarms
        .where((AlarmConfig a) => a.enabled)
        .cast<AlarmConfig?>()
        .firstWhere((AlarmConfig? _) => true, orElse: () => null);
    final String alarmLabel = nextAlarm != null
        ? 'Chuông ${nextAlarm.formattedTime}'
        : 'Chưa bật chuông';

    const List<String> shortWeekdays = <String>[
      'TH 2',
      'TH 3',
      'TH 4',
      'TH 5',
      'TH 6',
      'TH 7',
      'CN',
    ];
    final String weekdayShort = shortWeekdays[(date.weekday - 1).clamp(0, 6)];

    return ScheduleWidgetSnapshot(
      dateIso: formatDateIso(date),
      weekdayShortVi: weekdayShort,
      dayNumberLabel: date.day.toString(),
      monthLabelVi: '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}',
      doneCount: doneCount,
      totalCount: blocks.length,
      nextAlarmLabelVi: alarmLabel,
      items: prioritized
          .map(
            (DayScheduleBlock b) => ScheduleWidgetItem(
              timeLabel: b.formattedStart,
              title: b.title,
              categoryLabelVi: b.category.labelVi,
              isDone: b.isDone,
            ),
          )
          .toList(growable: false),
    );
  }

  Future<void> syncScheduleWidget() async {
    final ScheduleWidgetSnapshot snapshot =
        buildWidgetSnapshotForDate(_nowProvider());
    await _scheduleWidgetBridge.syncWidgetSnapshot(snapshot);
  }

  Future<void> saveCafeSettings(CafeGraphicsSettings next) async {
    _workspace = _workspace.copyWith(
      cafeSettings: next,
      lastSavedIso: _nowProvider().toIso8601String(),
    );
    _workspace = await _repository.save(_workspace);
    notifyListeners();
  }

  Future<void> _saveCafeEconomy(CafeEconomyState next) async {
    _workspace = _workspace.copyWith(
      cafeEconomy: next,
      lastSavedIso: _nowProvider().toIso8601String(),
    );
    _workspace = await _repository.save(_workspace);
    notifyListeners();
  }

  /// Thưởng Xu & Sao vào Ví chung cho hành vi **Dậy đúng giờ** (`+20 Xu`, thêm `+10 Xu` nếu vượt thử thách = `+30 Xu`; `+5 Sao` ở mốc Chuỗi chia hết cho 7).
  Future<int> awardWakeOnTimeIfEligible({
    bool isChallenge = false,
    int currentStreak = 1,
  }) async {
    final DateTime now = _nowProvider();
    final CafeEconomyState current =
        _workspace.cafeEconomy.normalizedForDate(now);
    final String dayKey = CafeEconomyState.formatDayKey(now);
    final String eventKey = 'wake:$dayKey';
    if (current.awardedEventKeys.contains(eventKey)) {
      return 0;
    }
    final int reward = CafeEconomyState.wakeBaseRewardCoins +
        (isChallenge ? CafeEconomyState.wakeChallengeBonusCoins : 0);
    final int milestoneStars =
        (isChallenge && currentStreak > 0 && currentStreak % 7 == 0)
            ? CafeEconomyState.streakMilestoneStars
            : 0;
    final CafeEconomyState updated = current
        .copyWith(
          cafeCoins: current.cafeCoins + reward,
          stars: current.stars + milestoneStars,
          currentEmotion: CafeCharacterEmotion.happy,
          wakeOnTimeCountToday: current.wakeOnTimeCountToday + 1,
          awardedEventKeys: <String>[...current.awardedEventKeys, eventKey],
        )
        .appendTransaction(
          CafeCoinTransaction(
            id: eventKey,
            delta: reward,
            reasonVi: isChallenge
                ? 'Giải Báo thức Sáng Chính (+$reward Xu${milestoneStars > 0 ? ' · +$milestoneStars Sao' : ''})'
                : 'Dậy đúng giờ buổi sáng',
            category: 'wake',
            createdAtIso: now.toIso8601String(),
          ),
        );
    await _saveCafeEconomy(updated);
    return reward;
  }

  /// Mua trước **1 Vé Phá Chuông** (`100 Xu`, tối đa giữ `1/1` vé trong túi để chống tích trữ ngủ nướng — `T130`).
  /// Trả về `null` nếu thành công, hoặc thông báo lỗi tiếng Việt rõ ràng.
  Future<String?> buyBreakTicketWithCoins() async {
    final DateTime now = _nowProvider();
    final CafeEconomyState current =
        _workspace.cafeEconomy.normalizedForDate(now);
    if (current.breakTickets >= CafeEconomyState.maxBreakTickets) {
      return 'Túi chỉ chứa tối đa 1 Vé Phá Chuông — hãy dùng hết trước khi mua mới.';
    }
    if (current.cafeCoins < CafeEconomyState.breakTicketCostCoins) {
      return 'Cần ${CafeEconomyState.breakTicketCostCoins} Xu để mua 1 Vé Phá Chuông.';
    }
    final CafeEconomyState updated = current
        .copyWith(
          cafeCoins: current.cafeCoins - CafeEconomyState.breakTicketCostCoins,
          breakTickets: current.breakTickets + 1,
          currentEmotion: CafeCharacterEmotion.relieved,
        )
        .appendTransaction(
          CafeCoinTransaction(
            id: 'buy-break-${now.microsecondsSinceEpoch}',
            delta: -CafeEconomyState.breakTicketCostCoins,
            reasonVi: 'Mua 1 Vé Phá Chuông (tối đa 1/1 trong túi)',
            category: 'bribe',
            createdAtIso: now.toIso8601String(),
          ),
        );
    await _saveCafeEconomy(updated);
    return null;
  }

  /// Mua **1 Thẻ Bảo Lưu Chuỗi (Khiên Chuỗi)** bằng `45 Xu` (`T147`).
  Future<String?> buyStreakShieldWithCoins() async {
    final DateTime now = _nowProvider();
    final CafeEconomyState current =
        _workspace.cafeEconomy.normalizedForDate(now);
    const int cost = CafeEconomyState.streakShieldCostCoins;
    if (current.cafeCoins < cost) {
      return 'Cần $cost Xu để mua 1 Thẻ Bảo Lưu Chuỗi (hiện có ${current.cafeCoins} Xu).';
    }
    final CafeEconomyState updated = current
        .copyWith(
          cafeCoins: current.cafeCoins - cost,
          streakShields: current.streakShields + 1,
          currentEmotion: CafeCharacterEmotion.proud,
        )
        .appendTransaction(
          CafeCoinTransaction(
            id: 'buy-shield-${now.microsecondsSinceEpoch}',
            delta: -cost,
            reasonVi: 'Mua 1 Thẻ Bảo Lưu Chuỗi',
            category: 'shield',
            createdAtIso: now.toIso8601String(),
          ),
        );
    await _saveCafeEconomy(updated);
    return null;
  }

  /// Mua (nếu chưa sở hữu) hoặc Bật/Tắt trang bị vật phẩm Decor Phòng Solo (`T147`).
  Future<String?> buyOrToggleDecorWithCoins({
    required String decorId,
    required String itemNameVi,
    required int cost,
  }) async {
    final String cleanId = decorId.trim();
    if (cleanId.isEmpty) return 'Mã vật phẩm không hợp lệ.';
    final DateTime now = _nowProvider();
    final CafeEconomyState current =
        _workspace.cafeEconomy.normalizedForDate(now);
    final List<String> owned = List<String>.from(current.ownedDecorIds);
    final List<String> equipped = List<String>.from(current.equippedDecorIds);

    if (owned.contains(cleanId)) {
      if (equipped.contains(cleanId)) {
        equipped.remove(cleanId);
      } else {
        equipped.add(cleanId);
      }
      await _saveCafeEconomy(current.copyWith(equippedDecorIds: equipped));
      return null;
    }

    if (current.cafeCoins < cost) {
      return 'Cần $cost Xu để mở khóa $itemNameVi (hiện có ${current.cafeCoins} Xu).';
    }
    owned.add(cleanId);
    equipped.add(cleanId);
    final CafeEconomyState updated = current
        .copyWith(
          cafeCoins: current.cafeCoins - cost,
          ownedDecorIds: owned,
          equippedDecorIds: equipped,
          currentEmotion: CafeCharacterEmotion.happy,
        )
        .appendTransaction(
          CafeCoinTransaction(
            id: 'buy-decor-${now.microsecondsSinceEpoch}',
            delta: -cost,
            reasonVi: 'Decor Phòng Solo: $itemNameVi',
            category: 'cafe_decor',
            createdAtIso: now.toIso8601String(),
          ),
        );
    await _saveCafeEconomy(updated);
    return null;
  }

  /// Tiêu **1 Vé Phá Chuông** (hoặc trừ trực tiếp **100 Xu** tích lũy từ hôm trước) để tắt Báo thức Sáng Chính
  /// mà không giải câu hỏi (`0 Chuỗi · 0 EXP` hôm nay — `T130`).
  Future<bool> consumeBreakTicketOrCoinsForAlarm({
    required String alarmId,
    String? sessionId,
  }) async {
    final DateTime now = _nowProvider();
    final CafeEconomyState current =
        _workspace.cafeEconomy.normalizedForDate(now);
    CafeEconomyState? updated;
    if (current.breakTickets > 0) {
      updated = current
          .copyWith(
            breakTickets: current.breakTickets - 1,
            currentEmotion: CafeCharacterEmotion.relieved,
          )
          .appendTransaction(
            CafeCoinTransaction(
              id: 'use-ticket-${now.microsecondsSinceEpoch}',
              delta: 0,
              reasonVi: 'Dùng 1 Vé Phá Chuông tắt báo thức sáng (0 Chuỗi)',
              category: 'bribe',
              createdAtIso: now.toIso8601String(),
            ),
          );
    } else if (current.cafeCoins >= CafeEconomyState.breakTicketCostCoins) {
      updated = current
          .copyWith(
            cafeCoins:
                current.cafeCoins - CafeEconomyState.breakTicketCostCoins,
            currentEmotion: CafeCharacterEmotion.relieved,
          )
          .appendTransaction(
            CafeCoinTransaction(
              id: 'break-coins-${now.microsecondsSinceEpoch}',
              delta: -CafeEconomyState.breakTicketCostCoins,
              reasonVi:
                  'Phá chuông khẩn cấp (-${CafeEconomyState.breakTicketCostCoins} Xu · 0 Chuỗi)',
              category: 'bribe',
              createdAtIso: now.toIso8601String(),
            ),
          );
    }
    if (updated == null) return false;
    await _saveCafeEconomy(updated);
    await markAlarmOccurrenceSkipped(alarmId: alarmId, sessionId: sessionId);
    return true;
  }

  /// Đồng bộ Ví chung từ `/v1/wallet` khi đăng nhập tài khoản thật (`T130`).
  Future<void> applyRemoteWalletSnapshot(Map<String, dynamic> wire) async {
    final DateTime now = _nowProvider();
    final CafeEconomyState current =
        _workspace.cafeEconomy.normalizedForDate(now);
    final int? coins = (wire['coins'] as num?)?.toInt();
    final int? stars = (wire['stars'] as num?)?.toInt();
    final int? tickets = (wire['breakTickets'] as num?)?.toInt();
    final int? shields = (wire['streakShields'] as num?)?.toInt();
    await _saveCafeEconomy(
      current.copyWith(
        cafeCoins: coins ?? current.cafeCoins,
        stars: stars ?? current.stars,
        breakTickets: tickets ?? current.breakTickets,
        streakShields: shields ?? current.streakShields,
      ),
    );
  }

  /// Thưởng Xu Cafe khi **Chăm vào phòng học** (`+8 Xu/phiên`, tối đa 4 lần/ngày).
  Future<int> recordStudyRoomCheckin({
    required String sessionId,
    int durationMinutes = 25,
  }) async {
    final DateTime now = _nowProvider();
    final CafeEconomyState current =
        _workspace.cafeEconomy.normalizedForDate(now);
    final String dayKey = CafeEconomyState.formatDayKey(now);
    final String cleanId = sessionId.trim().isEmpty ? 'manual' : sessionId.trim();
    final String eventKey = 'study:$dayKey:$cleanId';
    if (current.awardedEventKeys.contains(eventKey)) {
      return 0;
    }
    final bool canPayCoins =
        current.studyCheckinCountToday < CafeEconomyState.maxStudyCheckinsRewardedPerDay;
    final int reward =
        canPayCoins ? CafeEconomyState.studyCheckinRewardCoins : 0;

    CafeEconomyState updated = current.copyWith(
      cafeCoins: current.cafeCoins + reward,
      currentEmotion: CafeCharacterEmotion.happy,
      studyCheckinCountToday: current.studyCheckinCountToday + 1,
      awardedEventKeys: <String>[...current.awardedEventKeys, eventKey],
    );
    if (reward > 0) {
      updated = updated.appendTransaction(
        CafeCoinTransaction(
          id: eventKey,
          delta: reward,
          reasonVi: 'Chăm vào phòng học (${durationMinutes}p)',
          category: 'study',
          createdAtIso: now.toIso8601String(),
        ),
      );
    }
    await _saveCafeEconomy(updated);
    return reward;
  }

  Future<void> setPactEnabled({
    required CafePactMode mode,
    required bool enabled,
  }) async {
    final CafeEconomyState current =
        _workspace.cafeEconomy.normalizedForDate(_nowProvider());
    final CafeEconomyState updated = switch (mode) {
      CafePactMode.deep60 => current.copyWith(deep60PactEnabled: enabled),
      CafePactMode.intervalBreak5m =>
        current.copyWith(interval5mPactEnabled: enabled),
      CafePactMode.milkTeaGroupFund =>
        current.copyWith(milkTeaGroupPactEnabled: enabled),
    };
    await _saveCafeEconomy(updated);
  }

  Future<void> setCharacterEmotion(CafeCharacterEmotion emotion) async {
    final CafeEconomyState current =
        _workspace.cafeEconomy.normalizedForDate(_nowProvider());
    if (current.currentEmotion == emotion) return;
    await _saveCafeEconomy(current.copyWith(currentEmotion: emotion));
  }

  Future<bool> spendCafeCoins({
    required int cost,
    required String reasonVi,
    CafeCharacterEmotion nextEmotion = CafeCharacterEmotion.relieved,
    String category = 'bribe',
  }) async {
    final DateTime now = _nowProvider();
    final CafeEconomyState current =
        _workspace.cafeEconomy.normalizedForDate(now);
    if (cost <= 0 || current.cafeCoins < cost) {
      return false;
    }
    final CafeEconomyState updated = current
        .copyWith(
          cafeCoins: current.cafeCoins - cost,
          currentEmotion: nextEmotion,
        )
        .appendTransaction(
          CafeCoinTransaction(
            id: 'spend-${now.microsecondsSinceEpoch}',
            delta: -cost,
            reasonVi: reasonVi,
            category: category,
            createdAtIso: now.toIso8601String(),
          ),
        );
    await _saveCafeEconomy(updated);
    return true;
  }

  Future<void> recordPactOutcome({
    required CafePactMode mode,
    required int rewardCoins,
    required String reasonVi,
    required CafeCharacterEmotion nextEmotion,
    bool countDailyPact = true,
    bool countGroupHero = false,
  }) async {
    final DateTime now = _nowProvider();
    final CafeEconomyState current =
        _workspace.cafeEconomy.normalizedForDate(now);
    CafeEconomyState updated = current.copyWith(
      cafeCoins: current.cafeCoins + (rewardCoins > 0 ? rewardCoins : 0),
      currentEmotion: nextEmotion,
      pactSuccessCountToday:
          current.pactSuccessCountToday + (countDailyPact ? 1 : 0),
      groupHeroCountWeek:
          current.groupHeroCountWeek + (countGroupHero ? 1 : 0),
    );
    if (rewardCoins > 0) {
      updated = updated.appendTransaction(
        CafeCoinTransaction(
          id: 'pact-${mode.wireValue}-${now.microsecondsSinceEpoch}',
          delta: rewardCoins,
          reasonVi: reasonVi,
          category: 'pact',
          createdAtIso: now.toIso8601String(),
        ),
      );
    }
    await _saveCafeEconomy(updated);
  }

  Future<int> claimCafeQuest(String questId) async {
    final DateTime now = _nowProvider();
    final CafeEconomyState current =
        _workspace.cafeEconomy.normalizedForDate(now);
    final List<CafeQuestViewItem> items = current.questItemsAt(now);
    CafeQuestViewItem? target;
    for (final CafeQuestViewItem item in items) {
      if (item.definition.id == questId) {
        target = item;
        break;
      }
    }
    if (target == null || !target.canClaim) {
      return 0;
    }
    final int reward = target.definition.rewardCoins;
    final CafeEconomyState updated = current
        .copyWith(
          cafeCoins: current.cafeCoins + reward,
          currentEmotion: CafeCharacterEmotion.proud,
          claimedQuestKeys: <String>[...current.claimedQuestKeys, target.claimKey],
        )
        .appendTransaction(
          CafeCoinTransaction(
            id: target.claimKey,
            delta: reward,
            reasonVi: 'Nhiệm vụ: ${target.definition.titleVi}',
            category: 'quest',
            createdAtIso: now.toIso8601String(),
          ),
        );
    await _saveCafeEconomy(updated);
    return reward;
  }

  /// Ghi nhận 1 lần làm câu hỏi rèn luyện có chẩn đoán lỗi sai (`T133`).
  /// Nếu sửa thành công 1 lỗi từng sai trước đó -> thưởng ngay `+5 Xu` khích lệ học tập.
  Future<int> recordLearningQuestionOutcome({
    required String questionId,
    required String subjectCode,
    required String gradeBand,
    required String topicId,
    required String topicTitleVi,
    required String prompt,
    required bool isCorrect,
    required String studentAnswerText,
    required String correctAnswerText,
    required String detectedMisconceptionVi,
    required String stepByStepFixVi,
  }) async {
    final DateTime now = _nowProvider();
    final bool wasUnresolvedMistake = _workspace.learningLedger.mistakes.any(
      (MistakeNotebookEntry m) => m.questionId == questionId && !m.resolved,
    );
    final LearningProgressLedger nextLedger =
        _workspace.learningLedger.recordQuestionOutcome(
      questionId: questionId,
      subjectCode: subjectCode,
      gradeBand: gradeBand,
      topicId: topicId,
      topicTitleVi: topicTitleVi,
      prompt: prompt,
      isCorrect: isCorrect,
      studentAnswerText: studentAnswerText,
      correctAnswerText: correctAnswerText,
      detectedMisconceptionVi: detectedMisconceptionVi,
      stepByStepFixVi: stepByStepFixVi,
      nowIso: now.toIso8601String(),
    );

    int bonusCoins = 0;
    CafeEconomyState nextEcon = _workspace.cafeEconomy.normalizedForDate(now);
    if (isCorrect && wasUnresolvedMistake) {
      bonusCoins = 5;
      nextEcon = nextEcon
          .copyWith(
            cafeCoins: nextEcon.cafeCoins + bonusCoins,
            currentEmotion: CafeCharacterEmotion.proud,
          )
          .appendTransaction(
            CafeCoinTransaction(
              id: 'fix-mistake-$questionId-${now.microsecondsSinceEpoch}',
              delta: bonusCoins,
              reasonVi: 'Khắc phục lỗi sai chuyên đề $topicTitleVi (+5 Xu)',
              category: 'learning_fix',
              createdAtIso: now.toIso8601String(),
            ),
          );
    }

    _workspace = _workspace.copyWith(
      learningLedger: nextLedger,
      cafeEconomy: nextEcon,
      lastSavedIso: now.toIso8601String(),
    );
    await _repository.save(_workspace);
    notifyListeners();
    return bonusCoins;
  }

  /// Ghi nhận số phút tập trung thực tế trên Đồng hồ MindClock (`T133`).
  Future<void> addMindClockFocusMinutes(int minutes) async {
    if (minutes <= 0) return;
    final DateTime now = _nowProvider();
    _workspace = _workspace.copyWith(
      learningLedger: _workspace.learningLedger.addFocusMinutes(minutes),
      lastSavedIso: now.toIso8601String(),
    );
    await _repository.save(_workspace);
    notifyListeners();
  }
}
