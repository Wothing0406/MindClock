import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/debug/debug_fixture_cafe_npc_gateway.dart';
import '../../../../data/repositories/local_study_focus_repository.dart';
import '../../../../data/services/local_key_value_store.dart';
import '../../../../domain/cafe/cafe_asset_cache_service.dart';
import '../../../../domain/cafe/cafe_map_spec.dart';
import '../../../../domain/cafe/cafe_movement_engine.dart';
import '../../../../domain/cafe/cafe_playable_roster.dart' hide CafeBossSpec;
import '../../../../domain/models/cafe_npc_models.dart';
import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/models/study_focus_models.dart';
import '../../../../domain/models/subject_catalog.dart';
import '../../../../domain/services/cafe_npc_gateway.dart';
import '../../../../domain/services/cafe_realtime_dialogue_service.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../../domain/services/study_focus_bridge.dart';
import '../../../../domain/services/study_speech_gateway.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../guest_shell/view_models/guest_workspace_view_model.dart';
import '../../study_focus/view_models/study_focus_view_model.dart';
import '../cafe_palette.dart';
import 'cafe_in_game_overlays.dart';
import 'cafe_npc_dialogue_sheet.dart';

/// Sân chơi Quán Cafe 2D chạy logic va chạm chống cấn góc (`CafeMovementEngine`)
/// với điều khiển chạm điểm đến (`Tap-to-Walk`), chạm NPC mở thoại (`Tap-to-Talk`),
/// kéo tay, D-pad, bàn phím (`WASD`/mũi tên) & tích hợp hỏi 14 NPC Gemini.
class CafePlayableStageCard extends StatefulWidget {
  const CafePlayableStageCard({
    super.key,
    required this.cafeSettings,
    required this.npcGateway,
    this.workspaceViewModel,
    this.studyViewModel,
    this.mediaPickerGateway,
    this.speechGateway,
    this.gradeLevel,
    this.isAuthenticated = false,
    this.onInteractZone,
    this.immersiveLandscape = false,
    this.coins,
    this.onOpenQuests,
    this.onOpenFriendRooms,
    this.onOpenArena,
    this.onOpenGameSettings,
    this.onExitLandscape,
    this.bossBatchFetcher,
  });

  final CafeGraphicsSettings cafeSettings;
  final CafeNpcGateway npcGateway;
  final GuestWorkspaceViewModel? workspaceViewModel;
  final StudyFocusViewModel? studyViewModel;
  final MediaPickerGateway? mediaPickerGateway;
  final StudySpeechGateway? speechGateway;
  final String? gradeLevel;
  final bool isAuthenticated;
  final ValueChanged<CafeInteractionZone>? onInteractZone;
  final bool immersiveLandscape;
  final int? coins;
  final VoidCallback? onOpenQuests;
  final VoidCallback? onOpenFriendRooms;
  final VoidCallback? onOpenArena;
  final VoidCallback? onOpenGameSettings;
  final VoidCallback? onExitLandscape;
  final BossBatchFetcher? bossBatchFetcher;

  @override
  State<CafePlayableStageCard> createState() => _CafePlayableStageCardState();
}

class _CafePlayableStageCardState extends State<CafePlayableStageCard> {
  final CafeMovementEngine _engine = const CafeMovementEngine();
  final FocusNode _keyboardFocusNode = FocusNode(debugLabel: 'cafe-stage-focus');
  CafeMapSpec _currentMap = CafeMapsCatalog.cafeMain;
  late CafeActorState _actor;
  CafeMoveOutcome _lastOutcome =
      const CafeMoveOutcome(nextState: CafeActorState(x: 112, y: 278));
  bool _showHitboxes = false;
  List<CafeNpcProfile> _npcCatalog = DebugFixtureCafeNpcGateway.catalog;
  String? _portalBannerVi;
  Timer? _holdTimer;
  Timer? _autoWalkTimer;
  Offset? _autoWalkTarget;
  CafeNpcActor? _pendingTalkTargetNpc;
  int _stalledTicks = 0;
  int _walkTick = 0;
  int _npcIdleTick = 0;
  Timer? _npcIdleTimer;
  String _roomClockTheme = 'alarm_teal';
  String _roomSubjectCode = 'TOAN';
  String _roomGoalVi = 'Hoàn thành bài trọng tâm';
  int _roomDurationMins = 25;
  late final StudyFocusViewModel _fallbackStudyVm;
  bool _showMiniPadOverlay = false;
  int _groupEventWave = 0;
  int _groupCheers = 0;

  StudyFocusViewModel get _studyVm => widget.studyViewModel ?? _fallbackStudyVm;

  bool get _hasActiveBurnSession => _studyVm.activeSnapshot != null;

  bool get _isBurnClockTicking {
    final StudyFocusSessionSnapshot? s = _studyVm.activeSnapshot;
    return s != null &&
        s.status == StudyFocusStatus.running &&
        !s.commitmentAwaitingResume;
  }

  int get _effectiveBurnSeconds => _studyVm.displayClockSeconds;

  // RPG Engine state (parity with Web portal.js)
  bool _followCamEnabled = false;
  bool _isSitting = false;
  String _servedDrinkId = 'ca-phe-sua-da';
  int _localCoins = 60;
  String? _fxKind;
  int _fxFrame = 0;
  double _fxNormX = 0.5;
  double _fxNormY = 0.5;
  Timer? _fxTimer;

  // In-game Boss Arena state
  bool _vsLoadingActive = false;
  Timer? _vsLoadingTimer;
  String _bossSubjectCode = 'TOAN';
  int _bossStageLevel = 1;
  final double _bossDifficulty = 1.0;
  int _bossHp = 100;
  int _bossMaxHp = 100;
  int _playerHp = 100;
  int _playerArmor = 50;
  int _playerQi = 0;
  int _bonusAtk = 0;
  int _selectedSkillIdx = 0; // 0: basic, 1: skill1, 2: skill2
  late final BossQuestionPoolController _bossPool;
  String? _bossFeedbackVi;
  bool? _stageVictoryResult; // null: fighting, true: win, false: defeat
  double _hazardNormX = 0.36;
  double _hazardNormY = 0.62;
  int _hazardTicksLeft = 4;
  double _shakeDx = 0;

  static const List<({String id, String label})> _clockItems =
      <({String id, String label})>[
    (id: 'alarm_teal', label: 'Bình Minh'),
    (id: 'pomodoro_rose', label: 'Pomodoro'),
    (id: 'deep_gold', label: 'Chuyên Sâu'),
  ];

  static const List<({String code, String label})> _studySubjects =
      <({String code, String label})>[
    (code: 'TOAN', label: 'Toán'),
    (code: 'NGU_VAN', label: 'Ngữ Văn'),
    (code: 'TIENG_ANH', label: 'Tiếng Anh'),
    (code: 'VAT_LY', label: 'Vật Lý'),
    (code: 'HOA_HOC', label: 'Hóa Học'),
    (code: 'SINH_HOC', label: 'Sinh Học'),
    (code: 'LICH_SU', label: 'Lịch Sử'),
    (code: 'DIA_LY', label: 'Địa Lý'),
    (code: 'GDCD', label: 'GDCD'),
  ];

  void _advanceWalkStep() {
    _walkTick = (_walkTick + 1) % 4;
  }
  double _holdDx = 0;
  double _holdDy = 0;

  @override
  void initState() {
    super.initState();
    _bossPool = BossQuestionPoolController(
      subjectCode: _bossSubjectCode,
      bossLevel: _bossStageLevel,
      batchFetcher: widget.bossBatchFetcher,
    );
    _fallbackStudyVm = StudyFocusViewModel(
      repository: LocalStudyFocusRepository(store: InMemoryKeyValueStore()),
      bridge: const UnboundStudyFocusBridge(),
      enablePeriodicTicker: !widget.cafeSettings.reduceMotion,
    );
    unawaited(_fallbackStudyVm.initialize());
    _followCamEnabled = widget.immersiveLandscape;
    _localCoins = widget.coins ?? 60;
    _spawnAt('cafe-main', 'cafe-entrance');
    if (_hasActiveBurnSession) {
      _isSitting = true;
      _seatActorAtStudyDesk();
    }
    unawaited(_loadNpcs());
    if (!widget.cafeSettings.reduceMotion) {
      _npcIdleTimer = Timer.periodic(
        const Duration(milliseconds: 360),
        (_) {
          if (!mounted) return;
          setState(() {
            _npcIdleTick = (_npcIdleTick + 1) % 16;
            if (_currentMap.id == 'boss-arena' &&
                !_vsLoadingActive &&
                _stageVictoryResult == null) {
              _tickBossHazard();
            }
          });
        },
      );
    }
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _autoWalkTimer?.cancel();
    _npcIdleTimer?.cancel();
    _fxTimer?.cancel();
    _vsLoadingTimer?.cancel();
    _fallbackStudyVm.dispose();
    _keyboardFocusNode.dispose();
    CafeAssetCacheService.instance
        .cleanSessionCache(tag: CafeAssetCacheService.tagCafeMap);
    super.dispose();
  }

  void _triggerFxBurst(String kind, {double? normX, double? normY}) {
    _fxTimer?.cancel();
    setState(() {
      _fxKind = kind;
      _fxFrame = 0;
      _fxNormX = normX ?? (_actor.x / _currentMap.width);
      _fxNormY = normY ?? (_actor.y / _currentMap.height);
    });
    if (widget.cafeSettings.reduceMotion) {
      _fxTimer = Timer(const Duration(milliseconds: 180), () {
        if (mounted) setState(() => _fxKind = null);
      });
      return;
    }
    _fxTimer = Timer.periodic(const Duration(milliseconds: 95), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_fxFrame >= 3) {
        t.cancel();
        setState(() {
          _fxKind = null;
          _shakeDx = 0;
        });
      } else {
        setState(() => _fxFrame += 1);
      }
    });
  }

  void _tickBossHazard() {
    _hazardTicksLeft -= 1;
    if (_hazardTicksLeft > 0) return;
    final double px = _actor.x / _currentMap.width;
    final double py = _actor.y / _currentMap.height;
    final double dist =
        math.sqrt((px - _hazardNormX) * (px - _hazardNormX) + (py - _hazardNormY) * (py - _hazardNormY));
    if (dist < 0.12) {
      final int dmg = (12 * _bossDifficulty).round();
      final int absorbed = math.min(_playerArmor, dmg);
      _playerArmor -= absorbed;
      _playerHp = math.max(0, _playerHp - (dmg - absorbed));
      _bossFeedbackVi = 'Trúng vùng chấn động của Boss (-$dmg)! Di chuyển né vòng đỏ!';
      _triggerFxBurst('counter_amber');
      if (_playerHp <= 0) {
        _stageVictoryResult = false;
      }
    } else {
      _bonusAtk = math.min(30, _bonusAtk + 4);
      _bossFeedbackVi = 'Né chiêu chuẩn xác (+4 Sát thương dồn)!';
    }
    _hazardNormX = 0.24 + ((_npcIdleTick * 17) % 52) / 100.0;
    _hazardNormY = 0.44 + ((_npcIdleTick * 23) % 38) / 100.0;
    _hazardTicksLeft = 5;
  }

  void _startBossStage({int? stage, String? subjectCode}) {
    final int nextStage = stage ?? _bossStageLevel;
    final String subj = subjectCode ?? _bossSubjectCode;
    final int maxHp = ((100 + (nextStage - 1) * 25) * _bossDifficulty).round();
    _vsLoadingTimer?.cancel();
    _bossPool.switchSubject(
      subj,
      bossLevel: nextStage,
      onBatchArrived: () {
        if (mounted) setState(() {});
      },
    );
    setState(() {
      _bossSubjectCode = subj;
      _bossStageLevel = nextStage;
      _bossMaxHp = maxHp;
      _bossHp = maxHp;
      _playerHp = math.max(_playerHp, 100);
      _playerArmor = math.max(_playerArmor, 50);
      _playerQi = 0;
      _selectedSkillIdx = 0;
      _stageVictoryResult = null;
      _bossFeedbackVi =
          'Chọn thế chiêu [1/2/3] rồi bấm đáp án đúng để tung đòn!';
      _vsLoadingActive = !widget.cafeSettings.reduceMotion;
    });
    if (_vsLoadingActive) {
      _vsLoadingTimer = Timer(const Duration(milliseconds: 850), () {
        if (mounted) setState(() => _vsLoadingActive = false);
      });
    }
  }

  void _submitBossAnswer(int optionIdx) {
    if (_stageVictoryResult != null) return;
    final CafeBossSpec boss = CafeGameCatalog.bossForSubject(_bossSubjectCode);
    final CafeBossQuestionSpec q = _bossPool.currentQuestion;
    final bool correct = optionIdx == q.correctIndex;
    setState(() {
      _bossPool.advanceToNextQuestion(onBatchArrived: () {
        if (mounted) setState(() {});
      });
      if (correct) {
        int dmg = 28 + _bonusAtk;
        if (_selectedSkillIdx == 2 && _playerQi >= 2) {
          dmg = 52 + _bonusAtk;
          _playerQi -= 2;
        } else if (_selectedSkillIdx == 1 && _playerQi >= 1) {
          dmg = 36 + _bonusAtk;
          _playerQi -= 1;
          _playerArmor = math.min(80, _playerArmor + 12);
        } else {
          _playerQi = math.min(3, _playerQi + 1);
          _selectedSkillIdx = 0;
        }
        _bossHp = math.max(0, _bossHp - dmg);
        _shakeDx = 6;
        _bossFeedbackVi = 'Trúng đích! -$dmg HP Boss · Khí: $_playerQi/3 Qi';
        _triggerFxBurst('slash_teal', normX: 0.72, normY: 0.48);
        if (_bossHp <= 0) {
          _stageVictoryResult = true;
          final int reward = 16 + _bossStageLevel * 4;
          _localCoins += reward;
          if (widget.workspaceViewModel != null) {
            unawaited(
              widget.workspaceViewModel!.recordPactOutcome(
                mode: CafePactMode.deep60,
                rewardCoins: reward,
                reasonVi: 'Vượt Ải Boss $_bossStageLevel (${boss.bossNameVi})',
                nextEmotion: CafeCharacterEmotion.happy,
                countDailyPact: false,
              ),
            );
          }
          _triggerFxBurst('victory_burst', normX: 0.72, normY: 0.45);
        }
      } else {
        final int bossDmg = (22 * _bossDifficulty).round();
        final int absorbed = math.min(_playerArmor, bossDmg);
        _playerArmor -= absorbed;
        _playerHp = math.max(0, _playerHp - (bossDmg - absorbed));
        _shakeDx = -6;
        _bossFeedbackVi =
            'Sai đáp án! Boss phản kích -$bossDmg (Giáp đỡ $absorbed).';
        _triggerFxBurst('counter_amber');
        if (_playerHp <= 0) {
          _stageVictoryResult = false;
        }
      }
    });
  }

  void _openBaristaOrderModal() {
    final int availableCoins =
        widget.workspaceViewModel?.cafeEconomy.cafeCoins ??
            widget.coins ??
            _localCoins;
    showCafeBaristaMenuModal(
      context: context,
      currentCoins: availableCoins,
      onOrderItem: (CafeMenuItemSpec item) {
        if (widget.workspaceViewModel != null) {
          unawaited(
            widget.workspaceViewModel!.spendCafeCoins(
              cost: item.priceCoins,
              reasonVi: 'Gọi món ${item.nameVi} tại Quầy Barista',
              nextEmotion: CafeCharacterEmotion.happy,
              category: 'barista',
            ),
          );
        }
        setState(() {
          _servedDrinkId = item.id;
          _localCoins = math.max(0, _localCoins - item.priceCoins);
          _playerHp = math.min(130, _playerHp + item.healHp);
          _playerArmor = math.min(90, _playerArmor + item.bonusArmor);
          _bonusAtk = math.min(40, _bonusAtk + item.bonusAtk);
          _portalBannerVi =
              'Đã gọi ${item.nameVi} (${item.effectVi}) đặt lên bàn học!';
        });
        _triggerFxBurst('heal_emerald');
      },
    );
  }

  String _formatClockMmSs(int sec) {
    final int m = sec ~/ 60;
    final int s = sec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _deskClockFrameName() {
    final int secs = _effectiveBurnSeconds;
    final bool running = _isBurnClockTicking;
    if (running && secs <= 10) {
      return secs.isEven ? 'ring-l' : 'ring-r';
    }
    if (running) {
      return secs.isEven ? 'tick-12' : 'tick-3';
    }
    return 'tick-12';
  }

  Future<void> _startRealBurnClock({
    int? minutes,
    String? subjectCode,
    String? goalVi,
  }) async {
    final int resolvedMins = minutes ?? _roomDurationMins;
    final String resolvedSubj = subjectCode ?? _roomSubjectCode;
    final String resolvedGoal = (goalVi != null && goalVi.trim().isNotEmpty)
        ? goalVi.trim()
        : '${SubjectCatalog.nameFor(resolvedSubj)} · $_roomGoalVi';
    _studyVm.setDurationMinutes(resolvedMins);
    _studyVm.setDraftSubjectCode(resolvedSubj);
    await _studyVm.startSession(
      overrideTaskTitle: resolvedGoal,
      overrideSubjectCode: resolvedSubj,
    );
    final StudyFocusSessionSnapshot? started = _studyVm.activeSnapshot;
    if (started != null && widget.workspaceViewModel != null) {
      unawaited(
        widget.workspaceViewModel!.recordStudyRoomCheckin(
          sessionId: started.sessionId,
          durationMinutes: resolvedMins,
        ),
      );
    }
    if (!mounted) return;
    setState(() {
      _roomDurationMins = resolvedMins;
      _roomSubjectCode = resolvedSubj;
      _isSitting = true;
      _seatActorAtStudyDesk();
      _portalBannerVi =
          'Đang ngồi bàn đốt đồng hồ ${resolvedMins}p (${SubjectCatalog.nameFor(resolvedSubj)})!';
    });
    _triggerFxBurst('focus_halo');
  }

  void _seatActorAtStudyDesk() {
    if (_currentMap.id == 'solo-study-room') {
      _actor = _actor.copyWith(
        x: _currentMap.width * 0.50,
        y: _currentMap.height * 0.49,
        facing: 'south',
        animState: 'idle',
      );
    } else if (_currentMap.id == 'group-study-room') {
      _actor = _actor.copyWith(
        x: _currentMap.width * 0.44,
        y: _currentMap.height * 0.56,
        facing: 'south',
        animState: 'idle',
      );
    } else if (_currentMap.id == 'cafe-main' &&
        (_actor.y > 240 || _actor.x < 145)) {
      _actor = _actor.copyWith(
        x: 214,
        y: 204,
        facing: 'south',
        animState: 'idle',
      );
    }
  }

  Future<void> _toggleRealBurnClockPauseResume() async {
    if (!_hasActiveBurnSession) {
      await _startRealBurnClock();
      return;
    }
    if (_isBurnClockTicking) {
      await _studyVm.pauseSession();
    } else {
      await _studyVm.resumeSession();
    }
    if (mounted) setState(() {});
  }

  Future<void> _finishRealBurnClockAndClaimCoins() async {
    final StudyFocusSessionSnapshot? snap = _studyVm.activeSnapshot;
    if (snap == null) return;
    final int secsLeft = _effectiveBurnSeconds;
    final bool completedFull =
        secsLeft <= 0 || snap.status == StudyFocusStatus.completed;
    final int focusedSec = snap.inAppFocusSecondsAt(_studyVm.currentTime);
    if (snap.status.isOngoing) {
      await _studyVm.finishSession(early: !completedFull);
    }
    final StudyFocusRecord? saved = await _studyVm.saveFinishedSession();
    final int effectiveFocusSec = saved?.inAppFocusSeconds ?? focusedSec;
    final int rewardCoins = completedFull
        ? snap.durationMinutes
        : (effectiveFocusSec >= 60 ? math.max(2, effectiveFocusSec ~/ 60) : 0);
    if (rewardCoins > 0 && widget.workspaceViewModel != null) {
      await widget.workspaceViewModel!.recordPactOutcome(
        mode: CafePactMode.deep60,
        rewardCoins: rewardCoins,
        reasonVi:
            'Đốt giờ tại bàn học (${snap.subjectCode ?? _roomSubjectCode})',
        nextEmotion: CafeCharacterEmotion.happy,
      );
    }
    if (!mounted) return;
    setState(() {
      _isSitting = false;
      if (rewardCoins > 0) {
        _localCoins += rewardCoins;
        _portalBannerVi =
            'Hoàn thành phiên đốt giờ! +$rewardCoins Xu Cafe · Ghé Quầy Barista hoặc Sân Boss nhé!';
      } else {
        _portalBannerVi =
            'Đã dừng đồng hồ (cần ngồi học tối thiểu 1 phút để tích Xu Cafe).';
      }
    });
    if (rewardCoins > 0) {
      _triggerFxBurst('victory_burst');
    }
  }

  Future<void> _enterMapWithSetup(
    String mapId, {
    String? spawnId,
    String? portalLatchId,
    String? bannerVi,
  }) async {
    _holdTimer?.cancel();
    _holdTimer = null;
    _cancelAutoWalk();
    final CafeMapSpec target = CafeMapsCatalog.byId(mapId);
    final String resolvedSpawn = spawnId ?? target.spawns.first.id;
    final bool isStudyRoom =
        mapId == 'solo-study-room' || mapId == 'group-study-room';

    if (isStudyRoom && _currentMap.id != mapId && !_hasActiveBurnSession) {
      final bool? startImmediately =
          await _showStudyRoomSetupSheet(targetMapId: mapId);
      if (!mounted || startImmediately == null) return;
      setState(() {
        _portalBannerVi = bannerVi ?? 'Đã vào bàn học · Bắt đầu tập trung!';
        _spawnAt(mapId, resolvedSpawn, portalLatchId: portalLatchId);
        _isSitting = startImmediately;
      });
      if (startImmediately) {
        await _startRealBurnClock(
          minutes: _roomDurationMins,
          subjectCode: _roomSubjectCode,
          goalVi: _roomGoalVi,
        );
      } else {
        _studyVm.setDurationMinutes(_roomDurationMins);
        _studyVm.setDraftSubjectCode(_roomSubjectCode);
      }
      return;
    }

    setState(() {
      _isSitting = _hasActiveBurnSession && mapId != 'boss-arena';
      _portalBannerVi = bannerVi;
      _spawnAt(mapId, resolvedSpawn, portalLatchId: portalLatchId);
      if (mapId == 'boss-arena') {
        _actor = _actor.copyWith(
          x: _currentMap.width * 0.30,
          y: _currentMap.height * 0.54,
          facing: 'east',
          animState: 'idle',
        );
      } else if (_isSitting) {
        _seatActorAtStudyDesk();
      }
    });
    if (mapId == 'boss-arena') {
      _startBossStage(stage: _bossStageLevel, subjectCode: _bossSubjectCode);
    }
  }

  String _clockThemeForMinutes(int minutes) {
    if (minutes <= 25) return 'pomodoro_rose';
    if (minutes >= 60) return 'deep_gold';
    return 'alarm_teal';
  }

  Color _bossAuraColorForSubject(String code) {
    switch (code.trim().toUpperCase()) {
      case 'TOAN':
        return const Color(0xFF2DD4BF);
      case 'VAT_LY':
        return const Color(0xFF38BDF8);
      case 'HOA_HOC':
        return const Color(0xFFC084FC);
      case 'SINH_HOC':
        return const Color(0xFF4ADE80);
      case 'NGU_VAN':
        return const Color(0xFFFBBF24);
      case 'LICH_SU':
        return const Color(0xFFFB7185);
      case 'DIA_LY':
        return const Color(0xFF22D3EE);
      case 'TIN_HOC':
        return const Color(0xFF34D399);
      case 'TIENG_ANH':
        return const Color(0xFFFB923C);
      default:
        return const Color(0xFFF4B95F);
    }
  }

  Future<bool?> _showStudyRoomSetupSheet({required String targetMapId}) {
    String pickedRoomMode =
        targetMapId == 'group-study-room' ? 'group' : 'solo_spaced';
    String pickedSubject = _roomSubjectCode;
    int pickedMinutes = <int>[25, 45, 60].contains(_roomDurationMins)
        ? _roomDurationMins
        : 25;
    final TextEditingController goalCtrl =
        TextEditingController(text: _roomGoalVi);

    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CafeStudyPalette.studyPaper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: CafeStudyPalette.studyTeal, width: 1.4),
      ),
      builder: (BuildContext sheetCtx) {
        final MindClockTheme mc = sheetCtx.mc;
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  key: const ValueKey<String>('cafe-room-setup-sheet'),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 44,
                            height: 44,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: CafeStudyPalette.studyCard,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: CafeStudyPalette.studyOutline,
                                  width: 1.2),
                            ),
                            child: Image.asset(
                              CafePlayableRoster.spriteAssetForNpcOrActor(
                                pickedRoomMode == 'group'
                                    ? 'anh-khoa-it'
                                    : 'linh-ban-hoc',
                                pose: 'talk',
                              ),
                              filterQuality: FilterQuality.none,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.menu_book_rounded,
                                color: CafeStudyPalette.studyTeal,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Tạo phòng học MindClock',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: mc.sectionTitleStyle.copyWith(
                                    color: CafeStudyPalette.studyInk,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Chốt 3 bước gọn gàng rồi bắt đầu ngay.',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: mc.captionStyle.copyWith(
                                    color: CafeStudyPalette.studyInkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Trường 1: [Chế độ phòng] + [Môn học]
                      const Text(
                        '1. Chế độ phòng & Môn học',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: CafeStudyPalette.studyTeal,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: <Widget>[
                          for (final (String modeId, String modeLabel)
                              in const <(String, String)>[
                            ('solo_spaced', 'Solo · Ngắt quãng (25p/5p)'),
                            ('solo_deep', 'Solo · Chuyên sâu'),
                            ('group', 'Phòng Nhóm'),
                          ])
                            ChoiceChip(
                              key: ValueKey<String>(
                                  'cafe-room-mode-choice-$modeId'),
                              label: Text(
                                modeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: pickedRoomMode == modeId
                                      ? Colors.white
                                      : CafeStudyPalette.studyInk,
                                ),
                              ),
                              selected: pickedRoomMode == modeId,
                              backgroundColor: CafeStudyPalette.studyCard,
                              selectedColor: CafeStudyPalette.studyTeal,
                              side: BorderSide(
                                color: pickedRoomMode == modeId
                                    ? CafeStudyPalette.studyTeal
                                    : CafeStudyPalette.studyOutline,
                              ),
                              onSelected: (_) => setSheetState(() {
                                pickedRoomMode = modeId;
                                if (modeId == 'solo_spaced') {
                                  pickedMinutes = 25;
                                } else if (modeId == 'solo_deep' &&
                                    pickedMinutes < 45) {
                                  pickedMinutes = 45;
                                }
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: <Widget>[
                          for (final s in _studySubjects)
                            ChoiceChip(
                              key: ValueKey<String>(
                                  'cafe-room-subject-${s.code}'),
                              label: Text(
                                s.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: pickedSubject == s.code
                                      ? Colors.white
                                      : CafeStudyPalette.studyInk,
                                ),
                              ),
                              selected: pickedSubject == s.code,
                              backgroundColor: CafeStudyPalette.studyCard,
                              selectedColor: CafeStudyPalette.studyTeal,
                              side: BorderSide(
                                color: pickedSubject == s.code
                                    ? CafeStudyPalette.studyTeal
                                    : CafeStudyPalette.studyOutline,
                              ),
                              onSelected: (_) => setSheetState(
                                () => pickedSubject = s.code,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Trường 2: [Thời lượng (25p / 45p / 60p)] (gộp chọn đồng hồ)
                      const Text(
                        '2. Thời lượng (25p / 45p / 60p)',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: CafeStudyPalette.studyTeal,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          for (final int m in const <int>[25, 45, 60]) ...<Widget>[
                            Expanded(
                              child: OutlinedButton(
                                key: ValueKey<String>('cafe-room-dur-$m'),
                                onPressed: () =>
                                    setSheetState(() => pickedMinutes = m),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48),
                                  backgroundColor: pickedMinutes == m
                                      ? CafeStudyPalette.studyTeal
                                      : CafeStudyPalette.studyCard,
                                  foregroundColor: pickedMinutes == m
                                      ? Colors.white
                                      : CafeStudyPalette.studyInk,
                                  side: BorderSide(
                                    color: pickedMinutes == m
                                        ? CafeStudyPalette.studyTeal
                                        : CafeStudyPalette.studyOutline,
                                    width: 1.4,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  '$m phút',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                            if (m != 60) const SizedBox(width: 10),
                          ],
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Trường 3: [Mục tiêu buổi học]
                      const Text(
                        '3. Mục tiêu hôm nay',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: CafeStudyPalette.studyTeal,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        key: const ValueKey<String>('cafe-room-setup-goal'),
                        controller: goalCtrl,
                        style: const TextStyle(color: CafeStudyPalette.studyInk),
                        decoration: InputDecoration(
                          hintText: 'VD: Làm xong 10 câu Hóa, Ôn chương 2',
                          hintStyle: const TextStyle(
                            color: CafeStudyPalette.studyInkMuted,
                          ),
                          filled: true,
                          fillColor: CafeStudyPalette.studyCard,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: CafeStudyPalette.studyOutline,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: CafeStudyPalette.studyTeal,
                              width: 1.6,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: <Widget>[
                          Expanded(
                            child: ElevatedButton(
                              key: const ValueKey<String>(
                                  'cafe-room-setup-start'),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                backgroundColor: CafeStudyPalette.studyTeal,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                setState(() {
                                  _roomSubjectCode = pickedSubject;
                                  _roomDurationMins = pickedMinutes;
                                  _roomClockTheme =
                                      _clockThemeForMinutes(pickedMinutes);
                                  _roomGoalVi = goalCtrl.text.trim().isEmpty
                                      ? 'Tập trung trọn phiên'
                                      : goalCtrl.text.trim();
                                });
                                _bossPool.switchSubject(pickedSubject);
                                Navigator.of(sheetCtx).pop(true);
                              },
                              child: const Text(
                                'Vào & Chạy ngay',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              key: const ValueKey<String>(
                                  'cafe-room-setup-prep'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                backgroundColor: CafeStudyPalette.studyCard,
                                foregroundColor: CafeStudyPalette.studyInk,
                                side: const BorderSide(
                                  color: CafeStudyPalette.studyOutline,
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                setState(() {
                                  _roomSubjectCode = pickedSubject;
                                  _bossSubjectCode = pickedSubject;
                                  _roomDurationMins = pickedMinutes;
                                  _roomClockTheme =
                                      _clockThemeForMinutes(pickedMinutes);
                                  _roomGoalVi = goalCtrl.text.trim().isEmpty
                                      ? 'Tập trung trọn phiên'
                                      : goalCtrl.text.trim();
                                });
                                _bossPool.switchSubject(pickedSubject);
                                Navigator.of(sheetCtx).pop(false);
                              },
                              child: const Text(
                                'Vào Chuẩn bị',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showGroupMiniEventSheet() {
    final bool solvedQuick = _groupEventWave >= 3;
    final String subjLabel = _studySubjects
        .firstWhere(
          (s) => s.code == _roomSubjectCode,
          orElse: () => _studySubjects.first,
        )
        .label;
    String? feedbackVi;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetCtx) {
        final MindClockTheme mc = sheetCtx.mc;
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            void bumpWave({required bool isAnswer}) {
              setState(() {
                _groupCheers += 1;
                _groupEventWave = (_groupEventWave + 1).clamp(0, 3);
              });
              setSheetState(() {
                if (_groupEventWave >= 3) {
                  feedbackVi =
                      'Hoàn thành Sóng Đồng Đội 3/3! +12 Xu Cafe & +1 Ấm Trà Sữa Nhóm.';
                } else {
                  feedbackVi = isAnswer
                      ? 'Chuẩn xác! Đã đẩy Sóng Đồng Đội lên $_groupEventWave/3.'
                      : 'Cả nhóm đã cùng cổ vũ! Tiến độ $_groupEventWave/3.';
                }
              });
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.all(mc.space16),
                child: Column(
                  key: const ValueKey<String>('cafe-group-mini-event-sheet'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Image.asset(
                          'assets/cafe_v2/items/milk-tea-group-pot.png',
                          width: 44,
                          height: 44,
                          filterQuality: FilterQuality.none,
                        ),
                        SizedBox(width: mc.space8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Mini-Event Phòng Nhóm · Trà Sữa Đồng Đội',
                                style: mc.sectionTitleStyle,
                              ),
                              Text(
                                'Sóng $_groupEventWave / 3 · Cổ vũ: $_groupCheers lần · Không phạt nếu bỏ qua.',
                                style: mc.captionStyle,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: mc.space12),
                    Text(
                      solvedQuick
                          ? 'Nhóm đã đủ 3/3 Sóng Đồng Đội trong phiên này! Bạn có thể tiếp tục tập trung hoặc cổ vũ thêm.'
                          : 'Thử thách nhanh ($subjLabel): Trước khi chốt đáp án trắc nghiệm THPT, bước nào giúp giảm sai sót nhất?',
                      style: mc.bodyStyle,
                    ),
                    if (!solvedQuick) ...<Widget>[
                      SizedBox(height: mc.space8),
                      MindClockButton(
                        key: const ValueKey<String>(
                            'cafe-group-event-answer-btn'),
                        label: 'Kiểm tra lại ĐKXĐ / đơn vị & gạch từ khóa đề',
                        onPressed: () => bumpWave(isAnswer: true),
                      ),
                    ],
                    SizedBox(height: mc.space8),
                    MindClockButton(
                      key: const ValueKey<String>('cafe-group-event-cheer-btn'),
                      label: 'Cổ vũ Bạn bàn (+1 Sóng Đồng Đội)',
                      icon: MindClockIconKind.sunrise,
                      variant: MindClockButtonVariant.secondary,
                      onPressed: () => bumpWave(isAnswer: false),
                    ),
                    if (feedbackVi != null) ...<Widget>[
                      SizedBox(height: mc.space8),
                      MindClockNoticeBanner(message: feedbackVi!),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _loadNpcs() async {
    final List<CafeNpcProfile> fetched = await widget.npcGateway.listNpcs();
    if (!mounted) return;
    if (fetched.isNotEmpty) {
      setState(() => _npcCatalog = fetched);
    }
    if (widget.npcGateway is CafeDynamicLineGateway) {
      unawaited(
        CafeRealtimeDialogueService.instance.prewarmScenarios(
          gateway: widget.npcGateway,
          npcId: 'minh-barista',
          gradeLevel: widget.gradeLevel,
        ),
      );
      unawaited(
        CafeRealtimeDialogueService.instance.prewarmScenarios(
          gateway: widget.npcGateway,
          npcId: 'linh-ban-hoc',
          gradeLevel: widget.gradeLevel,
        ),
      );
    }
  }

  void _spawnAt(String mapId, String spawnId, {String? portalLatchId}) {
    if (_currentMap.id != mapId) {
      CafeAssetCacheService.instance.cleanSessionCache(
        tag: CafeAssetCacheService.tagCafeMap,
        trimDialogue: false,
      );
    }
    CafeAssetCacheService.instance.trackAsset(
      tag: CafeAssetCacheService.tagCafeMap,
      assetIdOrPath: 'map:$mapId',
    );
    final CafeMapSpec map = CafeMapsCatalog.byId(mapId);
    final CafeSpawn spawn = map.spawnById(spawnId);
    _currentMap = map;
    _actor = CafeActorState(
      x: spawn.x,
      y: spawn.y,
      facing: spawn.facing,
      animState: 'idle',
      portalLatchId: portalLatchId,
    );
    _lastOutcome = CafeMoveOutcome(
      nextState: _actor,
      nearbyNpc: _engine.findNearestNpc(_actor.x, _actor.y, _currentMap),
      nearbyInteraction:
          _engine.findNearestInteraction(_actor.x, _actor.y, _currentMap),
    );
  }

  void _cancelAutoWalk({bool resetIdle = false}) {
    _autoWalkTimer?.cancel();
    _autoWalkTimer = null;
    _autoWalkTarget = null;
    _pendingTalkTargetNpc = null;
    _stalledTicks = 0;
    if (resetIdle && mounted) {
      setState(() {
        _actor = _actor.copyWith(animState: 'idle');
      });
    }
  }

  void _stepMove(double inputX, double inputY, {double dtSeconds = 0.22}) {
    _cancelAutoWalk();
    if (_isSitting) _isSitting = false;
    final CafeMoveOutcome outcome = _engine.step(
      current: _actor,
      inputX: inputX,
      inputY: inputY,
      dtSeconds: dtSeconds,
      map: _currentMap,
    );
    if (outcome.triggeredPortal != null) {
      final CafePortal portal = outcome.triggeredPortal!;
      unawaited(
        _enterMapWithSetup(
          portal.toMapId,
          spawnId: portal.toSpawnId,
          portalLatchId: 'arrived-from-${portal.id}',
          bannerVi: 'Đã qua cổng: ${portal.labelVi}',
        ),
      );
      return;
    }
    setState(() {
      _advanceWalkStep();
      _actor = outcome.nextState;
      _lastOutcome = outcome;
    });
    if (_walkTick == 1 && !widget.cafeSettings.reduceMotion && _fxKind == null) {
      _triggerFxBurst('walk_dust');
    }
  }

  void _startAutoWalk({
    required double targetX,
    required double targetY,
    CafeNpcActor? targetNpc,
  }) {
    _holdTimer?.cancel();
    _cancelAutoWalk();
    _autoWalkTarget = Offset(
      targetX.clamp(_currentMap.actorRadius, _currentMap.width - _currentMap.actorRadius),
      targetY.clamp(_currentMap.actorRadius, _currentMap.height - _currentMap.actorRadius),
    );
    _pendingTalkTargetNpc = targetNpc;
    _stalledTicks = 0;
    _portalBannerVi = targetNpc != null
        ? 'Đang đi tới ${targetNpc.name}...'
        : 'Đang đi tới (${targetX.round()}, ${targetY.round()})';

    void tick() {
      if (!mounted || _autoWalkTarget == null) {
        _cancelAutoWalk();
        return;
      }
      final double prevX = _actor.x;
      final double prevY = _actor.y;
      final CafeMoveOutcome outcome = _engine.stepTowards(
        current: _actor,
        targetX: _autoWalkTarget!.dx,
        targetY: _autoWalkTarget!.dy,
        dtSeconds: 0.08,
        map: _currentMap,
      );

      if (outcome.triggeredPortal != null) {
        final CafePortal portal = outcome.triggeredPortal!;
        _cancelAutoWalk();
        unawaited(
          _enterMapWithSetup(
            portal.toMapId,
            spawnId: portal.toSpawnId,
            portalLatchId: 'arrived-from-${portal.id}',
            bannerVi: 'Đã qua cổng: ${portal.labelVi}',
          ),
        );
        return;
      }

      setState(() {
        _actor = outcome.nextState;
        _lastOutcome = outcome;
      });

      final CafeNpcActor? talkTarget = _pendingTalkTargetNpc;
      if (talkTarget != null &&
          (outcome.nearbyNpc?.npcId == talkTarget.npcId ||
              ((_actor.x - talkTarget.x) * (_actor.x - talkTarget.x) +
                      (_actor.y - talkTarget.y) * (_actor.y - talkTarget.y)) <=
                  talkTarget.talkReach * talkTarget.talkReach)) {
        _cancelAutoWalk();
        setState(() {
          _actor = _actor.copyWith(
            facing: _engine.facingTowards(
              fromX: _actor.x,
              fromY: _actor.y,
              toX: talkTarget.x,
              toY: talkTarget.y,
            ),
            animState: 'talk',
          );
          _portalBannerVi = null;
        });
        unawaited(_openNpcDialogue(talkTarget.npcId));
        return;
      }

      final double movedDist =
          (_actor.x - prevX).abs() + (_actor.y - prevY).abs();
      final double remDist =
          (_actor.x - _autoWalkTarget!.dx).abs() + (_actor.y - _autoWalkTarget!.dy).abs();
      if (remDist <= 3.0) {
        _cancelAutoWalk(resetIdle: true);
        return;
      }
      if (movedDist < 0.25 && outcome.isBlocked) {
        _stalledTicks += 1;
        if (_stalledTicks >= 3) {
          _cancelAutoWalk(resetIdle: true);
        }
      } else {
        _stalledTicks = 0;
      }
    }

    tick();
    if (_autoWalkTarget != null) {
      _autoWalkTimer = Timer.periodic(const Duration(milliseconds: 60), (_) => tick());
    }
  }

  void _handleCanvasTap(Offset localPosition, Size stageSize) {
    if (stageSize.width <= 0 || stageSize.height <= 0) return;
    _keyboardFocusNode.requestFocus();
    final double worldX = (localPosition.dx / stageSize.width) * _currentMap.width;
    final double worldY = (localPosition.dy / stageSize.height) * _currentMap.height;
    final CafeNpcActor? tappedNpc =
        _engine.findNpcNearPoint(worldX, worldY, _currentMap);

    if (tappedNpc != null) {
      final double dx = _actor.x - tappedNpc.x;
      final double dy = _actor.y - tappedNpc.y;
      final bool alreadyInReach =
          (dx * dx + dy * dy) <= (tappedNpc.talkReach * tappedNpc.talkReach);
      if (alreadyInReach) {
        _cancelAutoWalk();
        setState(() {
          _actor = _actor.copyWith(
            facing: _engine.facingTowards(
              fromX: _actor.x,
              fromY: _actor.y,
              toX: tappedNpc.x,
              toY: tappedNpc.y,
            ),
            animState: 'talk',
          );
        });
        unawaited(_openNpcDialogue(tappedNpc.npcId));
        return;
      }
      _startAutoWalk(
        targetX: tappedNpc.x,
        targetY: tappedNpc.y,
        targetNpc: tappedNpc,
      );
      return;
    }
    _startAutoWalk(targetX: worldX, targetY: worldY);
  }

  KeyEventResult _handleKeyEvent(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final LogicalKeyboardKey key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      _stepMove(-1, 0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.keyD) {
      _stepMove(1, 0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.keyW) {
      _stepMove(0, -1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.keyS) {
      _stepMove(0, 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyF) {
      setState(() => _isSitting = !_isSitting);
      if (_isSitting) _triggerFxBurst('focus_halo');
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) &&
        _lastOutcome.nearbyNpc != null) {
      unawaited(_openNpcDialogue(_lastOutcome.nearbyNpc!.npcId));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _startHoldMove(double dx, double dy) {
    _holdTimer?.cancel();
    _cancelAutoWalk();
    _holdDx = dx;
    _holdDy = dy;
    _stepMove(dx, dy, dtSeconds: 0.16);
    _holdTimer = Timer.periodic(
      const Duration(milliseconds: 64),
      (_) {
        if (!mounted) return;
        final CafeMoveOutcome outcome = _engine.step(
          current: _actor,
          inputX: _holdDx,
          inputY: _holdDy,
          dtSeconds: 0.064,
          map: _currentMap,
        );
        if (outcome.triggeredPortal != null) {
          final CafePortal portal = outcome.triggeredPortal!;
          unawaited(
            _enterMapWithSetup(
              portal.toMapId,
              spawnId: portal.toSpawnId,
              portalLatchId: 'arrived-from-${portal.id}',
              bannerVi: 'Đã qua cổng: ${portal.labelVi}',
            ),
          );
          return;
        }
        setState(() {
          _actor = outcome.nextState;
          _lastOutcome = outcome;
        });
      },
    );
  }

  void _stopHoldMove() {
    _holdTimer?.cancel();
    _holdTimer = null;
    if (mounted) {
      setState(() {
        _actor = _actor.copyWith(animState: 'idle');
      });
    }
  }

  CafeNpcProfile _profileForId(String npcId) {
    for (final CafeNpcProfile p in _npcCatalog) {
      if (p.npcId == npcId) return p;
    }
    return DebugFixtureCafeNpcGateway.findById(npcId);
  }

  Future<void> _openNpcDialogue(String npcId) {
    _cancelAutoWalk();
    final CafeNpcProfile npc = _profileForId(npcId);
    return showCafeNpcDialogueDialog(
      context: context,
      npc: npc,
      gateway: widget.npcGateway,
      mediaPickerGateway: widget.mediaPickerGateway,
      speechGateway: widget.speechGateway,
      gradeLevel: widget.gradeLevel,
      isAuthenticated: widget.isAuthenticated,
      reduceMotion: widget.cafeSettings.reduceMotion,
    );
  }

  String _movementDiagnosticMessage() {
    if (_lastOutcome.isBlocked && _lastOutcome.blockedByLabels.isNotEmpty) {
      final String suffix = _lastOutcome.slidAlongWall
          ? ' (đã tự trượt theo tường)'
          : '';
      return 'Bị chặn bởi: ${_lastOutcome.blockedByLabels.join(', ')}$suffix';
    }
    if (_lastOutcome.cornerNudgeApplied) {
      return 'Vượt mép góc bàn mượt (${_actor.x.round()}, ${_actor.y.round()})';
    }
    if (_lastOutcome.nearbyNpc != null) {
      return 'Đứng gần ${_lastOutcome.nearbyNpc!.name} — chạm nút "Hỏi NPC" bên dưới';
    }
    if (_lastOutcome.nearbyInteraction != null) {
      return 'Vùng tương tác: ${_lastOutcome.nearbyInteraction!.labelVi}';
    }
    return _portalBannerVi ??
        'Vị trí (${_actor.x.round()}, ${_actor.y.round()}) · Hướng ${_actor.facing}';
  }

  List<CafeNpcActor> _visibleMapNpcs() {
    if (_currentMap.id != 'solo-study-room') {
      return _currentMap.npcs;
    }
    final CafeNpcProfile matched = _npcCatalog.firstWhere(
      (CafeNpcProfile p) => p.subjectCode == _roomSubjectCode,
      orElse: () => _npcCatalog.firstWhere(
        (CafeNpcProfile p) => p.npcId == 'linh-ban-hoc',
        orElse: () => _npcCatalog.first,
      ),
    );
    return <CafeNpcActor>[
      CafeNpcActor(
        npcId: matched.npcId,
        name: matched.name,
        subjectLabelVi: SubjectCatalog.nameFor(_roomSubjectCode),
        x: 268,
        y: 164,
        category: 'mentor',
      ),
    ];
  }

  List<Widget> _buildYSortedStageLayers(
    Size stageSize,
    CafePlayableCharacter activeHero,
  ) {
    final CafeNpcActor? nearbyNpc = _lastOutcome.nearbyNpc;
    final List<CafeNpcActor> activeNpcs = _visibleMapNpcs();
    final List<({String slug, double fx, double fy, double fw, double fh})> props =
        switch (_currentMap.id) {
      'cafe-main' => const <({String slug, double fx, double fy, double fw, double fh})>[
          (slug: 'espresso-machine', fx: 0.195, fy: 0.63, fw: 0.13, fh: 0.17),
          (slug: 'retro-jukebox', fx: 0.055, fy: 0.82, fw: 0.075, fh: 0.17),
          (slug: 'monstera-pot', fx: 0.052, fy: 0.51, fw: 0.062, fh: 0.13),
          (slug: 'monstera-pot', fx: 0.745, fy: 0.94, fw: 0.058, fh: 0.125),
          (slug: 'round-study-table', fx: 0.416, fy: 0.57, fw: 0.10, fh: 0.135),
          (slug: 'round-study-table', fx: 0.585, fy: 0.57, fw: 0.10, fh: 0.135),
          (slug: 'round-study-table', fx: 0.416, fy: 0.85, fw: 0.10, fh: 0.135),
          (slug: 'round-study-table', fx: 0.585, fy: 0.85, fw: 0.10, fh: 0.135),
        ],
      // solo-study-room.png đã vẽ sẵn bàn học chữ nhật, kệ sách, jukebox & cây xanh; tránh đặt bàn tròn đè lên bàn gốc.
      'solo-study-room' => const <({String slug, double fx, double fy, double fw, double fh})>[],
      'group-study-room' => const <({String slug, double fx, double fy, double fw, double fh})>[
          (slug: 'retro-jukebox', fx: 0.15, fy: 0.41, fw: 0.075, fh: 0.16),
          (slug: 'rolling-whiteboard', fx: 0.70, fy: 0.36, fw: 0.135, fh: 0.18),
          (slug: 'round-study-table', fx: 0.505, fy: 0.66, fw: 0.14, fh: 0.17),
        ],
      _ => const <({String slug, double fx, double fy, double fw, double fh})>[
          (slug: 'chalkboard-parabola', fx: 0.50, fy: 0.27, fw: 0.175, fh: 0.17),
        ],
    };

    final List<({double depthY, Widget widget})> entries =
        <({double depthY, Widget widget})>[
      for (final p in props)
        (
          depthY: p.fy,
          widget: Positioned(
            left: (p.fx - p.fw / 2) * stageSize.width,
            top: (p.fy - p.fh) * stageSize.height,
            width: p.fw * stageSize.width,
            height: p.fh * stageSize.height,
            child: IgnorePointer(
              child: Image.asset(
                'assets/cafe_v2/props/${p.slug}.png',
                fit: BoxFit.contain,
                filterQuality: FilterQuality.none,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      for (int nIdx = 0; nIdx < activeNpcs.length; nIdx++)
        () {
          final CafeNpcActor npc = activeNpcs[nIdx];
          final double patrolDx = widget.cafeSettings.reduceMotion
              ? 0.0
              : math.sin((_npcIdleTick + nIdx * 3) * 0.65) * 6.0;
          final double patrolDy = widget.cafeSettings.reduceMotion
              ? 0.0
              : math.cos((_npcIdleTick + nIdx * 2) * 0.55) * 3.5;
          final double drawX =
              ((npc.x + patrolDx) / _currentMap.width) * stageSize.width;
          final double drawY =
              ((npc.y + patrolDy) / _currentMap.height) * stageSize.height;
          final bool isMoving = patrolDx.abs() > 3.2;
          final bool isNearPlayer = nearbyNpc?.npcId == npc.npcId;
          final String frameName = widget.cafeSettings.reduceMotion
              ? 'idle-0'
              : (isMoving
                  ? 'walk-${_npcIdleTick % 4}'
                  : 'idle-${_npcIdleTick % 4}');
          return (
            depthY: (npc.y + patrolDy) / _currentMap.height,
            widget: Positioned(
              key: ValueKey<String>('cafe-npc-sprite-${npc.npcId}'),
              left: drawX - 18,
              top: drawY - 30,
              width: 36,
              height: 40,
              child: Semantics(
                label: '${npc.name} (${npc.subjectLabelVi})',
                child: IgnorePointer(
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomCenter,
                  children: <Widget>[
                    if (isNearPlayer)
                      Positioned(
                        top: -8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: CafeStudyPalette.sunriseGold,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            '!',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: CafeStudyPalette.hudOnAccent,
                            ),
                          ),
                        ),
                      ),
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: Image.asset(
                        'assets/cafe_v2/characters/${npc.npcId}/$frameName.png',
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.none,
                        errorBuilder: (_, __, ___) => Image.asset(
                          CafePlayableRoster.spriteAssetForNpcOrActor(npc.npcId),
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.none,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ),
          );
        }(),
      (
        depthY: _actor.y / _currentMap.height,
        widget: Positioned(
          left: (_actor.x / _currentMap.width) * stageSize.width - 20,
          top: (_actor.y / _currentMap.height) * stageSize.height - 26,
          width: 40,
          height: 40,
          child: IgnorePointer(
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: <Widget>[
                if (_isSitting)
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.85,
                      child: Image.asset(
                        'assets/cafe_v2/fx/focus_halo/fx-${_npcIdleTick % 4}.png',
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.none,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                Transform.flip(
                  flipX: _actor.facing == 'west',
                  child: Image.asset(
                    _isSitting
                        ? 'assets/cafe_v2/characters/${activeHero.id}/sit-${_npcIdleTick % 2}.png'
                        : (_actor.animState == 'walk'
                            ? CafePlayableRoster.spriteAssetForNpcOrActor(
                                activeHero.id,
                                walkStep: _walkTick,
                              )
                            : 'assets/cafe_v2/characters/${activeHero.id}/idle-${widget.cafeSettings.reduceMotion ? 0 : _npcIdleTick % 4}.png'),
                    width: 36,
                    height: 36,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.none,
                    errorBuilder: (_, __, ___) => Image.asset(
                      CafePlayableRoster.spriteAssetForNpcOrActor(activeHero.id),
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.none,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                if (_isSitting)
                  Positioned(
                    right: -10,
                    bottom: 2,
                    width: 18,
                    height: 18,
                    child: Image.asset(
                      'assets/cafe_v2/items/$_servedDrinkId.png',
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.none,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ];

    entries.sort((a, b) => a.depthY.compareTo(b.depthY));
    final List<Widget> widgets = entries.map((e) => e.widget).toList();
    if (_currentMap.id == 'solo-study-room' ||
        _currentMap.id == 'group-study-room' ||
        (_currentMap.id == 'cafe-main' && (_hasActiveBurnSession || _isSitting))) {
      final double cx = (_currentMap.id == 'solo-study-room'
              ? 0.50
              : (_currentMap.id == 'group-study-room'
                  ? 0.505
                  : (_actor.x / _currentMap.width + 0.05).clamp(0.15, 0.85))) *
          stageSize.width;
      final double cy = (_currentMap.id == 'solo-study-room'
              ? 0.39
              : (_currentMap.id == 'group-study-room'
                  ? 0.56
                  : (_actor.y / _currentMap.height - 0.04).clamp(0.20, 0.85))) *
          stageSize.height;
      widgets.add(
        Positioned(
          left: cx - 14,
          top: cy - 22,
          width: 28,
          height: 28,
          child: IgnorePointer(
            child: Image.asset(
              'assets/cafe_v2/clocks/$_roomClockTheme/${_deskClockFrameName()}.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.none,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
    }
    if (_currentMap.id == 'boss-arena') {
      final CafeBossSpec boss = CafeGameCatalog.bossForSubject(_bossSubjectCode);
      final Color auraColor = _bossAuraColorForSubject(_bossSubjectCode);
      final bool reduceMotion = widget.cafeSettings.reduceMotion;
      final double bobDy =
          reduceMotion ? 0.0 : math.sin(_npcIdleTick * 0.65) * 6.0;
      final double lungeDx = _fxKind == 'counter_amber' ? -16.0 : 0.0;
      // Vòng cảnh báo đỏ dưới chân (Real-Time Hazard Zone)
      widgets.add(
        Positioned(
          left: _hazardNormX * stageSize.width - 24,
          top: _hazardNormY * stageSize.height - 14,
          width: 48,
          height: 28,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0x55FF3B30),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: const Color(0xFFFF5E57),
                  width: 2,
                ),
              ),
            ),
          ),
        ),
      );
      // Hào quang nguyên tố riêng theo môn + Boss chuyển động sống động
      widgets.add(
        AnimatedPositioned(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          left: 0.72 * stageSize.width - 42 + lungeDx,
          top: 0.48 * stageSize.height - 46 + bobDy,
          width: 84,
          height: 84,
          child: IgnorePointer(
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Container(
                  key: ValueKey<String>('stage-boss-aura-$_bossSubjectCode'),
                  width: 78 + (reduceMotion ? 0.0 : (_npcIdleTick % 2) * 5.0),
                  height: 78 + (reduceMotion ? 0.0 : (_npcIdleTick % 2) * 5.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: auraColor.withValues(alpha: 0.22),
                    border: Border.all(
                      color: auraColor.withValues(alpha: 0.85),
                      width: 2.2,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: auraColor.withValues(alpha: 0.45),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
                Image.asset(
                  boss.spritePath(
                    reduceMotion
                        ? 'idle-0'
                        : (_npcIdleTick % 5 == 0
                            ? 'cast-${_npcIdleTick % 2}'
                            : 'idle-${_npcIdleTick % 4}'),
                  ),
                  width: 68,
                  height: 68,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_fxKind != null) {
      widgets.add(
        Positioned(
          left: _fxNormX * stageSize.width - 28,
          top: _fxNormY * stageSize.height - 32,
          width: 56,
          height: 56,
          child: IgnorePointer(
            child: Image.asset(
              'assets/cafe_v2/fx/$_fxKind/fx-${_fxFrame.clamp(0, 3)}.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.none,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
    }
    return widgets.toList(growable: false);
  }

  Widget _buildInteractiveStageCanvas(
    MindClockTheme mc,
    CafePlayableCharacter activeHero,
    String avatarName,
    CafeNpcActor? nearbyNpc,
  ) {
    return Focus(
      focusNode: _keyboardFocusNode,
      onKeyEvent: _handleKeyEvent,
      child: AspectRatio(
        aspectRatio: _currentMap.width / _currentMap.height,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
            final Size stageSize = Size(box.maxWidth, box.maxHeight);
            return GestureDetector(
              key: const ValueKey<String>('cafe-stage-gesture'),
              onTapUp: (TapUpDetails details) =>
                  _handleCanvasTap(details.localPosition, stageSize),
              onPanUpdate: (DragUpdateDetails details) {
                if (details.delta.distance > 0.5) {
                  _stepMove(details.delta.dx, details.delta.dy,
                      dtSeconds: 0.045);
                }
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  widget.immersiveLandscape ? 0 : mc.radiusControl,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: mc.paper,
                    border: widget.immersiveLandscape
                        ? null
                        : Border.all(color: mc.outline, width: 1.5),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Transform.translate(
                        offset: Offset(_shakeDx, 0),
                        child: Transform.scale(
                          scale: (_followCamEnabled &&
                                  !widget.cafeSettings.reduceMotion)
                              ? 1.18
                              : 1.0,
                          alignment: Alignment(
                            ((_actor.x / _currentMap.width) * 2 - 1)
                                .clamp(-0.65, 0.65),
                            ((_actor.y / _currentMap.height) * 2 - 1)
                                .clamp(-0.65, 0.65),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: <Widget>[
                              Positioned.fill(
                                child: Image.asset(
                                  CafePlayableRoster.mapAssetFor(
                                      _currentMap.id),
                                  fit: BoxFit.cover,
                                  filterQuality: FilterQuality.none,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                              CustomPaint(
                                painter: _CafeStagePainter(
                                  map: _currentMap,
                                  visibleNpcs: _visibleMapNpcs(),
                                  actor: _actor,
                                  avatarName: avatarName,
                                  nearbyNpcId: nearbyNpc?.npcId,
                                  autoWalkTarget: _autoWalkTarget,
                                  showHitboxes: _showHitboxes,
                                  theme: mc,
                                  defaultFontFamily: DefaultTextStyle.of(
                                    context,
                                  ).style.fontFamily,
                                ),
                                child: const SizedBox.expand(),
                              ),
                              ..._buildYSortedStageLayers(
                                  stageSize, activeHero),
                            ],
                          ),
                        ),
                      ),
                      if (_currentMap.id == 'boss-arena' && _vsLoadingActive)
                        Positioned.fill(
                          child: CafeVsLoadingBanner(
                            hero: activeHero,
                            boss: CafeGameCatalog.bossForSubject(
                                _bossSubjectCode),
                            stageLevel: _bossStageLevel,
                            onSkip: () =>
                                setState(() => _vsLoadingActive = false),
                          ),
                        ),
                      if (_currentMap.id == 'boss-arena' &&
                          _stageVictoryResult != null)
                        Positioned.fill(
                          child: CafeStageResultOverlay(
                            victory: _stageVictoryResult == true,
                            stageLevel: _bossStageLevel,
                            stars: _playerHp >= 80
                                ? 3
                                : (_playerHp >= 45 ? 2 : 1),
                            rewardCoins: 16 + _bossStageLevel * 4,
                            bossNameVi: CafeGameCatalog.bossForSubject(
                                    _bossSubjectCode)
                                .bossNameVi,
                            onNextStage: () => _startBossStage(
                              stage: _stageVictoryResult == true
                                  ? _bossStageLevel + 1
                                  : _bossStageLevel,
                            ),
                            onCloseToCafe: () =>
                                unawaited(_enterMapWithSetup('cafe-main')),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildImmersiveLandscape(
    BuildContext context,
    MindClockTheme mc,
    CafePlayableCharacter activeHero,
    String avatarName,
    CafeNpcActor? nearbyNpc,
  ) {
    final CafeInteractionZone? nearbyZone = _lastOutcome.nearbyInteraction;
    return ColoredBox(
      key: const ValueKey<String>('cafe-landscape-stage'),
      color: CafeStudyPalette.backdropNight,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Center(
            child: _buildInteractiveStageCanvas(
              mc,
              activeHero,
              avatarName,
              nearbyNpc,
            ),
          ),
          // HUD trên đỉnh gọn sạch tông Midnight Study Indigo
          Positioned(
            top: 8,
            left: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: CafeStudyPalette.hudSurfaceTranslucent,
                borderRadius: BorderRadius.circular(mc.radiusControl),
                border: Border.all(color: CafeStudyPalette.hudBorderSubtle),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: <Widget>[
                          ClipOval(
                            child: Image.asset(
                              activeHero.portraitAssetPath,
                              width: 26,
                              height: 26,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.none,
                              errorBuilder: (_, __, ___) => MindClockIcon(
                                MindClockIconKind.user,
                                color: mc.sunrise,
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            avatarName,
                            style: mc.chipLabelStyle.copyWith(
                              color: CafeStudyPalette.hudText,
                              fontSize: 12,
                            ),
                          ),
                          if (widget.coins != null) ...<Widget>[
                            const SizedBox(width: 6),
                            MindClockStatusPill(
                              label: '${widget.coins} Xu',
                              accentWarm: true,
                            ),
                          ],
                          const SizedBox(width: 6),
                          ActionChip(
                            key: const ValueKey<String>('cafe-open-barista-btn'),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                            backgroundColor: CafeStudyPalette.hudSurfaceElevated,
                            side: BorderSide(color: mc.sunrise),
                            label: const Text(
                              'Menu Order',
                              style: TextStyle(
                                color: CafeStudyPalette.hudText,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: _openBaristaOrderModal,
                          ),
                          const SizedBox(width: 4),
                          ActionChip(
                            key: const ValueKey<String>('cafe-sit-toggle-btn'),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                            backgroundColor: _isSitting
                                ? mc.sunrise
                                : CafeStudyPalette.hudSurfaceElevated,
                            side: const BorderSide(
                              color: CafeStudyPalette.hudBorderSubtle,
                            ),
                            label: Text(
                              _isSitting ? 'Đứng dậy' : 'Ngồi bàn',
                              style: TextStyle(
                                color: _isSitting
                                    ? CafeStudyPalette.hudOnAccent
                                    : CafeStudyPalette.hudText,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () {
                              setState(() => _isSitting = !_isSitting);
                              if (_isSitting) _triggerFxBurst('focus_halo');
                            },
                          ),
                          const SizedBox(width: 6),
                          for (final CafeMapSpec map
                              in CafeMapsCatalog.all.values)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: ChoiceChip(
                                key: ValueKey<String>('cafe-map-tab-${map.id}'),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                selected: _currentMap.id == map.id,
                                backgroundColor:
                                    CafeStudyPalette.hudSurfaceElevated,
                                selectedColor: mc.sunrise,
                                label: Text(
                                  switch (map.id) {
                                    'cafe-main' => 'Sảnh',
                                    'solo-study-room' => 'Bàn Đơn',
                                    'group-study-room' => 'Bàn Nhóm',
                                    'boss-arena' => 'Sân Boss',
                                    _ => map.titleVi,
                                  },
                                  style: TextStyle(
                                    color: _currentMap.id == map.id
                                        ? CafeStudyPalette.hudOnAccent
                                        : CafeStudyPalette.hudText,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                onSelected: (_) =>
                                    unawaited(_enterMapWithSetup(map.id)),
                              ),
                            ),
                          if (_hasActiveBurnSession ||
                              _currentMap.id == 'solo-study-room' ||
                              _currentMap.id == 'group-study-room') ...<Widget>[
                            const SizedBox(width: 4),
                            ActionChip(
                              key: const ValueKey<String>(
                                  'cafe-inroom-timer-toggle'),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                              backgroundColor: mc.primary,
                              label: Text(
                                '${_formatClockMmSs(_effectiveBurnSeconds)} · ${_isBurnClockTicking ? "Dừng" : "Chạy"}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              onPressed: () =>
                                  unawaited(_toggleRealBurnClockPauseResume()),
                            ),
                            if (_hasActiveBurnSession) ...<Widget>[
                              const SizedBox(width: 4),
                              ActionChip(
                                key: const ValueKey<String>(
                                    'cafe-burn-finish-btn'),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                backgroundColor: mc.sunrise,
                                label: const Text(
                                  'Chốt Xu',
                                  style: TextStyle(
                                    color: CafeStudyPalette.hudOnAccent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                onPressed: () => unawaited(
                                    _finishRealBurnClockAndClaimCoins()),
                              ),
                            ],
                            if (_currentMap.id == 'group-study-room') ...<Widget>[
                              const SizedBox(width: 4),
                              ActionChip(
                                key: const ValueKey<String>(
                                    'cafe-group-mini-event-btn'),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                backgroundColor:
                                    CafeStudyPalette.hudSurfaceElevated,
                                label: Text(
                                  'Trà Sữa $_groupEventWave/3',
                                  style: const TextStyle(
                                    color: CafeStudyPalette.hudText,
                                    fontSize: 11,
                                  ),
                                ),
                                onPressed: _showGroupMiniEventSheet,
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (widget.onExitLandscape != null) ...<Widget>[
                    const SizedBox(width: 6),
                    ActionChip(
                      key: const ValueKey<String>('cafe-exit-landscape-btn'),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      backgroundColor: CafeStudyPalette.hudSurfaceElevated,
                      side: const BorderSide(
                        color: CafeStudyPalette.hudBorderSubtle,
                      ),
                      label: const Text(
                        'Về App dọc',
                        style: TextStyle(
                          color: CafeStudyPalette.hudText,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: widget.onExitLandscape,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_currentMap.id == 'boss-arena' &&
              !_vsLoadingActive &&
              _stageVictoryResult == null)
            Positioned(
              right: 12,
              bottom: 10,
              width: 330,
              child: _buildBossCombatDock(mc),
            ),
          // Cụm D-pad góc trái dưới Midnight Study Indigo
          Positioned(
            left: 12,
            bottom: 10,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: CafeStudyPalette.hudSurfaceTranslucent,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: CafeStudyPalette.hudBorderSubtle),
              ),
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _DirectionPadButton(
                      key: const ValueKey<String>('cafe-move-up'),
                      label: '↑',
                      onTap: () => _stepMove(0, -1),
                      onHoldStart: () => _startHoldMove(0, -1),
                      onHoldEnd: _stopHoldMove,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        _DirectionPadButton(
                          key: const ValueKey<String>('cafe-move-left'),
                          label: '←',
                          onTap: () => _stepMove(-1, 0),
                          onHoldStart: () => _startHoldMove(-1, 0),
                          onHoldEnd: _stopHoldMove,
                        ),
                        const SizedBox(width: 14),
                        _DirectionPadButton(
                          key: const ValueKey<String>('cafe-move-right'),
                          label: '→',
                          onTap: () => _stepMove(1, 0),
                          onHoldStart: () => _startHoldMove(1, 0),
                          onHoldEnd: _stopHoldMove,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    _DirectionPadButton(
                      key: const ValueKey<String>('cafe-move-down'),
                      label: '↓',
                      onTap: () => _stepMove(0, 1),
                      onHoldStart: () => _startHoldMove(0, 1),
                      onHoldEnd: _stopHoldMove,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Cụm nút tương tác góc phải dưới
          if (nearbyNpc != null || nearbyZone != null)
            Positioned(
              right: 14,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (nearbyNpc != null)
                    MindClockButton(
                      key: const ValueKey<String>('cafe-ask-nearby-npc'),
                      label: 'Trò chuyện: ${nearbyNpc.name}',
                      expand: false,
                      onPressed: () => _openNpcDialogue(nearbyNpc.npcId),
                    ),
                  if (nearbyZone != null && widget.onInteractZone != null) ...<Widget>[
                    const SizedBox(height: 8),
                    MindClockButton(
                      key: const ValueKey<String>('cafe-interact-zone-btn'),
                      label: nearbyZone.labelVi,
                      variant: MindClockButtonVariant.secondary,
                      expand: false,
                      onPressed: () => widget.onInteractZone!(nearbyZone),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBossCombatDock(MindClockTheme mc) {
    final CafeBossSpec boss = CafeGameCatalog.bossForSubject(_bossSubjectCode);
    final CafeBossQuestionSpec q = _bossPool.currentQuestion;
    return Container(
      key: const ValueKey<String>('cafe-boss-combat-dock'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: CafeStudyPalette.hudSurfaceTranslucent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CafeStudyPalette.hudBorderWarm, width: 1.4),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: CafeStudyPalette.alertCoral,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Ải $_bossStageLevel · ${boss.bossNameVi}: $_bossHp/$_bossMaxHp',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                key: const ValueKey<String>('boss-question-scope-badge'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: CafeStudyPalette.studyTeal,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                      color: CafeStudyPalette.studyTealBright, width: 1.0),
                ),
                child: Text(
                  q.scopeBadgeVi.isNotEmpty
                      ? q.scopeBadgeVi
                      : '${boss.subjectNameVi} 12',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                'Bạn: $_playerHp HP · $_playerArmor Giáp · $_playerQi/3 Qi · Đã hỏi ${_bossPool.askedQuestionIds.length}',
                style: const TextStyle(
                  color: CafeStudyPalette.sunriseGold,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final (String code, String label)
                    in CafeGameCatalog.bossesBySubject.entries
                        .map((e) => (e.key, e.value.subjectNameVi)))
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      selected: _bossSubjectCode == code,
                      selectedColor: mc.sunriseSoft,
                      backgroundColor: CafeStudyPalette.hudSurfaceElevated,
                      side: const BorderSide(
                        color: CafeStudyPalette.hudBorderSubtle,
                      ),
                      label: Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _bossSubjectCode == code
                              ? CafeStudyPalette.hudOnAccent
                              : CafeStudyPalette.hudText,
                        ),
                      ),
                      onSelected: (_) => _startBossStage(
                        stage: _bossStageLevel,
                        subjectCode: code,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  selected: _selectedSkillIdx == 0,
                  selectedColor: CafeStudyPalette.studyTealSoft,
                  backgroundColor: CafeStudyPalette.hudSurfaceElevated,
                  label: Text(
                    '[1] Đánh thường (+1 Qi)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _selectedSkillIdx == 0
                          ? CafeStudyPalette.hudOnAccent
                          : CafeStudyPalette.hudText,
                    ),
                  ),
                  onSelected: (_) => setState(() => _selectedSkillIdx = 0),
                ),
                const SizedBox(width: 4),
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  selected: _selectedSkillIdx == 1,
                  selectedColor: CafeStudyPalette.studyTealSoft,
                  backgroundColor: CafeStudyPalette.hudSurfaceElevated,
                  label: Text(
                    '[2] Chiêu 1 (-1 Qi · +12 Giáp)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _selectedSkillIdx == 1
                          ? CafeStudyPalette.hudOnAccent
                          : CafeStudyPalette.hudText,
                    ),
                  ),
                  onSelected: _playerQi >= 1
                      ? (_) => setState(() => _selectedSkillIdx = 1)
                      : null,
                ),
                const SizedBox(width: 4),
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  selected: _selectedSkillIdx == 2,
                  selectedColor: mc.sunriseSoft,
                  backgroundColor: CafeStudyPalette.hudSurfaceElevated,
                  label: Text(
                    '[3] Tuyệt Kỹ (-2 Qi · 52 ST)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _selectedSkillIdx == 2
                          ? CafeStudyPalette.hudOnAccent
                          : CafeStudyPalette.hudText,
                    ),
                  ),
                  onSelected: _playerQi >= 2
                      ? (_) => setState(() => _selectedSkillIdx = 2)
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: CafeStudyPalette.studyPaper,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: CafeStudyPalette.studyOutline,
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  q.promptVi,
                  style: const TextStyle(
                    color: CafeStudyPalette.studyInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Column(
                  children: <Widget>[
                    for (int i = 0; i < q.options.length; i++)
                      Padding(
                        padding: EdgeInsets.only(
                            bottom: i == q.options.length - 1 ? 0 : 10),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            key: ValueKey<String>('cafe-boss-opt-$i'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              backgroundColor: CafeStudyPalette.studyCard,
                              foregroundColor: CafeStudyPalette.studyInk,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              side: const BorderSide(
                                  color: CafeStudyPalette.studyOutline,
                                  width: 1.2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => _submitBossAnswer(i),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                q.options[i],
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: CafeStudyPalette.studyInk,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_bossFeedbackVi != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _bossFeedbackVi!,
              style: const TextStyle(
                color: CafeStudyPalette.studyTealBright,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showMentorPickerSheet() {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: CafeStudyPalette.hudSurface,
      isScrollControlled: true,
      builder: (BuildContext ctx) {
        final MindClockTheme mc = ctx.mc;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              key: const ValueKey<String>('cafe-mentor-picker-sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Hỏi bạn học theo môn trong Quán Cafe',
                  style: mc.sectionTitleStyle.copyWith(
                    color: CafeStudyPalette.hudText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Chạm trực tiếp vào NPC trên bản đồ hoặc chọn nhanh theo môn:',
                  style: mc.captionStyle
                      .copyWith(color: CafeStudyPalette.hudTextMuted),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final CafeNpcProfile npc in _npcCatalog)
                          ActionChip(
                            key: ValueKey<String>('cafe-npc-quick-${npc.npcId}'),
                            backgroundColor: CafeStudyPalette.hudSurfaceElevated,
                            side: const BorderSide(
                              color: CafeStudyPalette.hudBorderSubtle,
                            ),
                            avatar: Image.asset(
                              CafePlayableRoster.spriteAssetForNpcOrActor(
                                npc.npcId,
                              ),
                              width: 22,
                              height: 22,
                              filterQuality: FilterQuality.none,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox.shrink(),
                            ),
                            label: Text(
                              npc.subjectCode == null
                                  ? npc.name
                                  : '${npc.name} (${npc.subjectCode})',
                              style: const TextStyle(
                                color: CafeStudyPalette.hudText,
                                fontSize: 12,
                              ),
                            ),
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              _openNpcDialogue(npc.npcId);
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBurnClockDock(MindClockTheme mc, CafeNpcActor? nearbyNpc) {
    final bool hasActive = _hasActiveBurnSession;
    final bool inStudyRoom = _currentMap.id == 'solo-study-room' ||
        _currentMap.id == 'group-study-room';
    final int secs = _effectiveBurnSeconds;
    final StudyFocusSessionSnapshot? activeSnap = _studyVm.activeSnapshot;
    final String activeSubj = activeSnap?.subjectCode ?? _roomSubjectCode;
    final String subjLabel = SubjectCatalog.nameFor(activeSubj);

    // Khi đang đốt giờ HOẶC đang ở Phòng Solo / Phòng Nhóm -> Hiện Bảng Đồng Hồ Đang Chạy
    if (hasActive || inStudyRoom) {
      return Container(
        key: const ValueKey<String>('cafe-inroom-clock-bar'),
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: CafeStudyPalette.hudSurfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: mc.sunrise, width: 1.4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Image.asset(
                  'assets/cafe_v2/clocks/$_roomClockTheme/${_deskClockFrameName()}.png',
                  width: 42,
                  height: 42,
                  filterQuality: FilterQuality.none,
                  errorBuilder: (_, __, ___) => MindClockIcon(
                    MindClockIconKind.clock,
                    color: mc.sunrise,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Đồng hồ phòng học · ${_formatClockMmSs(secs)}',
                        key: const ValueKey<String>('cafe-burn-live-clock'),
                        style: mc.sectionTitleStyle.copyWith(
                          color: CafeStudyPalette.hudText,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        hasActive
                            ? '${_isBurnClockTicking ? "Đang đốt giờ" : "Đang tạm dừng"} · $subjLabel (+${activeSnap!.durationMinutes} Xu)'
                            : 'Bàn học sẵn sàng · $subjLabel ($_roomDurationMins phút)',
                        style: mc.captionStyle.copyWith(
                          color: CafeStudyPalette.hudTextMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (hasActive) ...<Widget>[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _studyVm.progressFraction,
                  minHeight: 6,
                  backgroundColor: CafeStudyPalette.backdropNight,
                  valueColor: AlwaysStoppedAnimation<Color>(mc.sunrise),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                MindClockButton(
                  key: const ValueKey<String>('cafe-inroom-timer-toggle'),
                  label: _isBurnClockTicking ? 'Tạm dừng' : 'Bắt đầu đốt giờ',
                  expand: false,
                  icon: _isBurnClockTicking
                      ? MindClockIconKind.pause
                      : MindClockIconKind.play,
                  onPressed: () => unawaited(_toggleRealBurnClockPauseResume()),
                ),
                if (hasActive)
                  MindClockButton(
                    key: const ValueKey<String>('cafe-burn-finish-btn'),
                    label: secs <= 0
                        ? 'Nhận +${activeSnap!.durationMinutes} Xu!'
                        : 'Chốt phiên (+Xu)',
                    expand: false,
                    variant: MindClockButtonVariant.secondary,
                    icon: MindClockIconKind.check,
                    onPressed: () =>
                        unawaited(_finishRealBurnClockAndClaimCoins()),
                  ),
                MindClockButton(
                  key: const ValueKey<String>('cafe-inroom-setup-btn'),
                  label: 'Đổi Đồng hồ',
                  expand: false,
                  variant: MindClockButtonVariant.secondary,
                  onPressed: () async {
                    final bool? runNow = await _showStudyRoomSetupSheet(
                      targetMapId: inStudyRoom
                          ? _currentMap.id
                          : 'solo-study-room',
                    );
                    if (runNow == true) {
                      await _startRealBurnClock(
                        minutes: _roomDurationMins,
                        subjectCode: _roomSubjectCode,
                        goalVi: _roomGoalVi,
                      );
                    }
                  },
                ),
                if (_currentMap.id == 'group-study-room')
                  MindClockButton(
                    key: const ValueKey<String>('cafe-group-mini-event-btn'),
                    label: 'Trà Sữa Nhóm ($_groupEventWave/3)',
                    expand: false,
                    variant: MindClockButtonVariant.secondary,
                    onPressed: _showGroupMiniEventSheet,
                  ),
                ActionChip(
                  key: const ValueKey<String>('cafe-open-barista-btn'),
                  backgroundColor: CafeStudyPalette.hudSurface,
                  side: BorderSide(color: mc.sunrise),
                  label: const Text(
                    'Gọi Nước',
                    style: TextStyle(
                      color: CafeStudyPalette.hudText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: _openBaristaOrderModal,
                ),
                ActionChip(
                  key: const ValueKey<String>('cafe-open-mentor-btn'),
                  backgroundColor: CafeStudyPalette.hudSurface,
                  side: const BorderSide(
                    color: CafeStudyPalette.hudBorderSubtle,
                  ),
                  label: Text(
                    nearbyNpc != null ? 'Hỏi ${nearbyNpc.name}' : 'Hỏi bài',
                    style: const TextStyle(
                      color: CafeStudyPalette.hudText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () => nearbyNpc != null
                      ? _openNpcDialogue(nearbyNpc.npcId)
                      : _showMentorPickerSheet(),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Trạng thái chuẩn bị ở Sảnh Cafe: Bảng Đặt Giờ Ngồi Bàn Đốt Giờ Trung Tâm
    return Container(
      key: const ValueKey<String>('cafe-burn-clock-dock'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CafeStudyPalette.hudSurfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: CafeStudyPalette.hudBorderSubtle,
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Dòng 1: Đồng hồ Pixel + Thời lượng lớn + Môn học (co giãn an toàn ở 320dp chữ 200%)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              InkWell(
                key: const ValueKey<String>('cafe-clock-skin-btn'),
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  final int curIdx = _clockItems
                      .indexWhere((c) => c.id == _roomClockTheme);
                  final int nextIdx = (curIdx + 1) % _clockItems.length;
                  setState(() => _roomClockTheme = _clockItems[nextIdx].id);
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Image.asset(
                      'assets/cafe_v2/clocks/$_roomClockTheme/tick-12.png',
                      width: 38,
                      height: 38,
                      filterQuality: FilterQuality.none,
                      errorBuilder: (_, __, ___) => MindClockIcon(
                        MindClockIconKind.clock,
                        color: mc.sunrise,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '$_roomDurationMins:00 phút',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: mc.sectionTitleStyle.copyWith(
                              color: CafeStudyPalette.hudText,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            'Thưởng +$_roomDurationMins Xu · Đổi đồng hồ',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: mc.captionStyle.copyWith(
                              color: CafeStudyPalette.sunriseGold,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Chọn nhanh Môn ôn tập gọn
              PopupMenuButton<String>(
                key: const ValueKey<String>('cafe-burn-subject-menu'),
                color: CafeStudyPalette.hudSurface,
                onSelected: (String code) =>
                    setState(() => _roomSubjectCode = code),
                itemBuilder: (_) => _studySubjects
                    .map(
                      (s) => PopupMenuItem<String>(
                        value: s.code,
                        child: Text(
                          s.label,
                          style: const TextStyle(color: CafeStudyPalette.hudText),
                        ),
                      ),
                    )
                    .toList(growable: false),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: CafeStudyPalette.hudSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: CafeStudyPalette.hudBorderSubtle,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          'Môn: $subjLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CafeStudyPalette.hudText,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_drop_down,
                        size: 18,
                        color: CafeStudyPalette.sunriseGold,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Dòng 2: 4 mốc thời gian đốt giờ (15p · 25p · 45p · 60p)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final int m in const <int>[15, 25, 45, 60])
                ChoiceChip(
                  key: ValueKey<String>('cafe-burn-dur-$m'),
                  visualDensity: VisualDensity.compact,
                  selected: _roomDurationMins == m,
                  backgroundColor: CafeStudyPalette.hudSurface,
                  selectedColor: mc.sunrise,
                  label: Text(
                    '$m phút',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _roomDurationMins == m
                          ? CafeStudyPalette.hudOnAccent
                          : CafeStudyPalette.hudText,
                    ),
                  ),
                  onSelected: (_) => setState(() => _roomDurationMins = m),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Dòng 3: Nút Lõi — NGỒI BÀN ĐỐT GIỜ
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const ValueKey<String>('cafe-burn-start-btn'),
              style: ElevatedButton.styleFrom(
                backgroundColor: mc.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => unawaited(_startRealBurnClock()),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  const Icon(Icons.timer_rounded, size: 19),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'NGỒI BÀN ĐỐT GIỜ ($_roomDurationMins PHÚT · +$_roomDurationMins XU)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Dòng 4: 3 hoạt động trong Quán Cafe dùng Xu vừa đốt giờ kiếm được
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              ActionChip(
                key: const ValueKey<String>('cafe-open-barista-btn'),
                visualDensity: VisualDensity.compact,
                backgroundColor: CafeStudyPalette.hudSurface,
                side: BorderSide(color: mc.sunrise),
                label: const Text(
                  'Order Nước',
                  style: TextStyle(
                    color: CafeStudyPalette.hudText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: _openBaristaOrderModal,
              ),
              ActionChip(
                key: const ValueKey<String>('cafe-enter-boss-btn'),
                visualDensity: VisualDensity.compact,
                backgroundColor: CafeStudyPalette.hudSurface,
                side: const BorderSide(color: CafeStudyPalette.alertCoral),
                label: const Text(
                  'Đấu Boss',
                  style: TextStyle(
                    color: CafeStudyPalette.hudText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => unawaited(_enterMapWithSetup('boss-arena')),
              ),
              ActionChip(
                key: ValueKey<String>(
                  nearbyNpc != null
                      ? 'cafe-ask-nearby-npc'
                      : 'cafe-open-mentor-btn',
                ),
                visualDensity: VisualDensity.compact,
                backgroundColor: CafeStudyPalette.hudSurface,
                side: const BorderSide(
                  color: CafeStudyPalette.hudBorderSubtle,
                ),
                label: Text(
                  nearbyNpc != null ? 'Hỏi ${nearbyNpc.name}' : 'Hỏi bài',
                  style: const TextStyle(
                    color: CafeStudyPalette.hudText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => nearbyNpc != null
                    ? _openNpcDialogue(nearbyNpc.npcId)
                    : _showMentorPickerSheet(),
              ),
              if (widget.onOpenQuests != null)
                ActionChip(
                  key: const ValueKey<String>('cafe-open-quest-board'),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: CafeStudyPalette.hudSurface,
                  side: const BorderSide(
                    color: CafeStudyPalette.hudBorderSubtle,
                  ),
                  label: const Text(
                    'Nhiệm vụ',
                    style: TextStyle(
                      color: CafeStudyPalette.hudText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: widget.onOpenQuests,
                ),
              if (widget.onOpenFriendRooms != null)
                ActionChip(
                  key: const ValueKey<String>('cafe-open-friend-rooms'),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: CafeStudyPalette.hudSurface,
                  side: const BorderSide(
                    color: CafeStudyPalette.hudBorderSubtle,
                  ),
                  label: const Text(
                    'Phòng Bạn Bè',
                    style: TextStyle(
                      color: CafeStudyPalette.hudText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: widget.onOpenFriendRooms,
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _studyVm,
      builder: (BuildContext context, _) {
        final MindClockTheme mc = context.mc;
        final CafePlayableCharacter activeHero =
            CafePlayableRoster.byId(widget.cafeSettings.cafeCharacterId);
        final String avatarName = activeHero.nameVi;
        final CafeNpcActor? nearbyNpc = _lastOutcome.nearbyNpc;

        if (widget.immersiveLandscape) {
          return _buildImmersiveLandscape(
            context,
            mc,
            activeHero,
            avatarName,
            nearbyNpc,
          );
        }

        return Container(
          key: const ValueKey<String>('cafe-playable-stage-card'),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: CafeStudyPalette.hudSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: CafeStudyPalette.hudBorderSubtle,
              width: 1.3,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // 1. Thanh Khu Vực Game 1 dòng ngang gọn (không tràn 4 hàng chip)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    for (final CafeMapSpec map in CafeMapsCatalog.all.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 5),
                        child: InkWell(
                          key: ValueKey<String>('cafe-map-tab-${map.id}'),
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => unawaited(_enterMapWithSetup(map.id)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: _currentMap.id == map.id
                                  ? mc.sunrise
                                  : CafeStudyPalette.hudSurfaceElevated,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _currentMap.id == map.id
                                    ? mc.sunrise
                                    : CafeStudyPalette.hudBorderSubtle,
                              ),
                            ),
                            child: Text(
                              switch (map.id) {
                                'cafe-main' => 'Sảnh Cafe',
                                'solo-study-room' => 'Bàn Đơn',
                                'group-study-room' => 'Bàn Nhóm',
                                'boss-arena' => 'Sân Boss',
                                _ => map.titleVi,
                              },
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: _currentMap.id == map.id
                                    ? CafeStudyPalette.hudOnAccent
                                    : CafeStudyPalette.hudText,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ActionChip(
                      key: const ValueKey<String>('cafe-cam-toggle-btn'),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                      backgroundColor: _followCamEnabled
                          ? mc.primarySoft
                          : CafeStudyPalette.hudSurfaceElevated,
                      side: const BorderSide(
                        color: CafeStudyPalette.hudBorderSubtle,
                      ),
                      label: Text(
                        _followCamEnabled ? 'Cam Gần' : 'Toàn Cảnh',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _followCamEnabled
                              ? CafeStudyPalette.hudOnAccent
                              : CafeStudyPalette.hudText,
                        ),
                      ),
                      onPressed: () =>
                          setState(() => _followCamEnabled = !_followCamEnabled),
                    ),
                    const SizedBox(width: 5),
                    ActionChip(
                      key: const ValueKey<String>('cafe-dpad-toggle-btn'),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                      backgroundColor: _showMiniPadOverlay
                          ? mc.sunriseSoft
                          : CafeStudyPalette.hudSurfaceElevated,
                      side: const BorderSide(
                        color: CafeStudyPalette.hudBorderSubtle,
                      ),
                      label: Text(
                        'Phím Đi',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _showMiniPadOverlay
                              ? CafeStudyPalette.hudOnAccent
                              : CafeStudyPalette.hudText,
                        ),
                      ),
                      onPressed: () => setState(
                          () => _showMiniPadOverlay = !_showMiniPadOverlay),
                    ),
                    if (kDebugMode) ...<Widget>[
                      const SizedBox(width: 5),
                      ActionChip(
                        key: const ValueKey<String>('cafe-toggle-hitboxes'),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        labelPadding:
                            const EdgeInsets.symmetric(horizontal: 3),
                        backgroundColor: _showHitboxes
                            ? mc.sunriseSoft
                            : CafeStudyPalette.hudSurfaceElevated,
                        label: Text(
                          _showHitboxes ? 'Hitbox' : 'Ẩn HB',
                          style: TextStyle(
                            fontSize: 10,
                            color: _showHitboxes
                                ? CafeStudyPalette.hudOnAccent
                                : CafeStudyPalette.hudText,
                          ),
                        ),
                        onPressed: () =>
                            setState(() => _showHitboxes = !_showHitboxes),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // 2. Thế giới 2D (Chạm sàn để đi, chạm NPC để hỏi bài, kéo để lướt)
              Stack(
                children: <Widget>[
                  _buildInteractiveStageCanvas(
                    mc,
                    activeHero,
                    avatarName,
                    nearbyNpc,
                  ),
                  if (_portalBannerVi != null)
                    Positioned(
                      top: 8,
                      left: 8,
                      right: 8,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: CafeStudyPalette.hudSurfaceTranslucent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: mc.sunrise),
                          ),
                          child: Text(
                            _portalBannerVi!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: CafeStudyPalette.hudText,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_showMiniPadOverlay)
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: CafeStudyPalette.hudSurfaceTranslucent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: CafeStudyPalette.hudBorderSubtle,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              _DirectionPadButton(
                                key: const ValueKey<String>('cafe-move-left'),
                                label: '←',
                                onTap: () => _stepMove(-1, 0),
                                onHoldStart: () => _startHoldMove(-1, 0),
                                onHoldEnd: _stopHoldMove,
                              ),
                              const SizedBox(width: 4),
                              _DirectionPadButton(
                                key: const ValueKey<String>('cafe-move-up'),
                                label: '↑',
                                onTap: () => _stepMove(0, -1),
                                onHoldStart: () => _startHoldMove(0, -1),
                                onHoldEnd: _stopHoldMove,
                              ),
                              const SizedBox(width: 4),
                              _DirectionPadButton(
                                key: const ValueKey<String>('cafe-move-down'),
                                label: '↓',
                                onTap: () => _stepMove(0, 1),
                                onHoldStart: () => _startHoldMove(0, 1),
                                onHoldEnd: _stopHoldMove,
                              ),
                              const SizedBox(width: 4),
                              _DirectionPadButton(
                                key: const ValueKey<String>('cafe-move-right'),
                                label: '→',
                                onTap: () => _stepMove(1, 0),
                                onHoldStart: () => _startHoldMove(1, 0),
                                onHoldEnd: _stopHoldMove,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (_lastOutcome.nearbyInteraction != null &&
                      widget.onInteractZone != null)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: MindClockButton(
                        key: const ValueKey<String>('cafe-interact-zone-button'),
                        label: _lastOutcome.nearbyInteraction!.labelVi,
                        expand: false,
                        variant: MindClockButtonVariant.secondary,
                        onPressed: () => widget
                            .onInteractZone!(_lastOutcome.nearbyInteraction!),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              // 3. Bảng Lõi dưới bản đồ: Đồng Hồ Đốt Giờ (ở Quán/Phòng) HOẶC Bảng Đấu Boss (ở Sân Boss)
              if (_currentMap.id == 'boss-arena') ...<Widget>[
                if (!_vsLoadingActive && _stageVictoryResult == null)
                  _buildBossCombatDock(mc),
              ] else
                _buildBurnClockDock(mc, nearbyNpc),

              if (kDebugMode && _showHitboxes) ...<Widget>[
                const SizedBox(height: 6),
                Container(
                  key: const ValueKey<String>('cafe-collision-status'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(6),
                  color: CafeStudyPalette.hudSurfaceElevated,
                  child: Text(
                    _movementDiagnosticMessage(),
                    style: const TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DirectionPadButton extends StatelessWidget {
  const _DirectionPadButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.onHoldStart,
    required this.onHoldEnd,
  });

  final String label;
  final VoidCallback onTap;
  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: (_) => onHoldStart(),
      onLongPressEnd: (_) => onHoldEnd(),
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: const Size(38, 36),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          backgroundColor: CafeStudyPalette.hudSurfaceElevated,
          foregroundColor: CafeStudyPalette.hudText,
          side: const BorderSide(
            color: CafeStudyPalette.hudBorderSubtle,
            width: 1.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: CafeStudyPalette.hudText,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _CafeStagePainter extends CustomPainter {
  const _CafeStagePainter({
    required this.map,
    required this.visibleNpcs,
    required this.actor,
    required this.avatarName,
    required this.nearbyNpcId,
    required this.autoWalkTarget,
    required this.showHitboxes,
    required this.theme,
    this.defaultFontFamily,
  });

  final CafeMapSpec map;
  final List<CafeNpcActor> visibleNpcs;
  final CafeActorState actor;
  final String avatarName;
  final String? nearbyNpcId;
  final Offset? autoWalkTarget;
  final bool showHitboxes;
  final MindClockTheme theme;
  final String? defaultFontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    final double sx = size.width / map.width;
    final double sy = size.height / map.height;
    Rect toCanvas(double x, double y, double w, double h) =>
        Rect.fromLTWH(x * sx, y * sy, w * sx, h * sy);

    // 1. Lưới & collider chỉ hiển thị khi bật Hitbox Debug (tránh cảm giác prototype)
    if (showHitboxes) {
      final Paint gridPaint = Paint()
        ..color = theme.outline.withValues(alpha: 0.35)
        ..strokeWidth = 0.6;
      for (double gx = 0; gx <= map.width; gx += 32) {
        canvas.drawLine(
          Offset(gx * sx, 0),
          Offset(gx * sx, size.height),
          gridPaint,
        );
      }
      for (double gy = 0; gy <= map.height; gy += 32) {
        canvas.drawLine(
          Offset(0, gy * sy),
          Offset(size.width, gy * sy),
          gridPaint,
        );
      }
    }

    // 2. Cổng chuyển phòng (vòng sáng RPG + nhãn đen mờ chuẩn game 2D)
    final Paint portalPaint = Paint()
      ..color = const Color(0xFFF4B95F).withValues(alpha: 0.16);
    final Paint portalStroke = Paint()
      ..color = const Color(0xFFF4B95F).withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (final CafePortal portal in map.portals) {
      final Rect pr =
          toCanvas(portal.x, portal.y, portal.width, portal.height);
      canvas.drawOval(pr, portalPaint);
      canvas.drawOval(pr, portalStroke);
      _drawTag(
        canvas,
        size,
        portal.labelVi,
        Offset(pr.center.dx, pr.center.dy - 4),
        highlighted: false,
      );
    }

    // 3. Hitbox đồ nội thất khi debug
    final Paint hitboxStroke = Paint()
      ..color = theme.error
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    if (showHitboxes) {
      for (final CafeRect rect in map.colliders) {
        final Rect cr = toCanvas(rect.x, rect.y, rect.width, rect.height);
        canvas.drawRect(cr, hitboxStroke);
      }
    }

    // 4. Vòng tương tác NPC gần nhất + nhãn đen mờ dưới chân (không che mặt sprite)
    for (final CafeNpcActor npc in visibleNpcs) {
      final Offset center = Offset(npc.x * sx, npc.y * sy);
      final bool isNear = npc.npcId == nearbyNpcId;

      if (showHitboxes || isNear) {
        canvas.drawCircle(
          center,
          npc.talkReach * ((sx + sy) / 2),
          Paint()
            ..color =
                (isNear ? theme.sunrise : theme.primary).withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
      if (showHitboxes) {
        final CafeRect sr = npc.solidRect(ySquash: map.ySquash);
        canvas.drawRect(toCanvas(sr.x, sr.y, sr.width, sr.height), hitboxStroke);
      }

      if (visibleNpcs.length <= 4 ||
          isNear ||
          showHitboxes ||
          npc.npcId == 'minh-barista') {
        _drawTag(
          canvas,
          size,
          npc.name,
          Offset(center.dx, center.dy + 13),
          highlighted: isNear,
        );
      }
    }

    // 5. Foot-Hitbox khi debug (ẩn chấm tròn thừa dưới chân sprite)
    final Offset pCenter = Offset(actor.x * sx, actor.y * sy);
    final double rx = map.actorRadius * sx;
    final double ry = map.actorRadius * map.ySquash * sy;
    if (showHitboxes) {
      canvas.drawOval(
        Rect.fromCenter(center: pCenter, width: rx * 2, height: ry * 2),
        Paint()
          ..color = theme.error.withValues(alpha: 0.35)
          ..style = PaintingStyle.fill,
      );
      canvas.drawOval(
        Rect.fromCenter(center: pCenter, width: rx * 2, height: ry * 2),
        hitboxStroke,
      );
    }
    _drawTag(
      canvas,
      size,
      avatarName,
      Offset(pCenter.dx, pCenter.dy + 13),
      highlighted: true,
    );

    if (autoWalkTarget != null) {
      final Offset targetOffset =
          Offset(autoWalkTarget!.dx * sx, autoWalkTarget!.dy * sy);
      canvas.drawCircle(
        targetOffset,
        6,
        Paint()
          ..color = theme.sunrise.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  void _drawTag(
    Canvas canvas,
    Size canvasSize,
    String text,
    Offset anchor, {
    required bool highlighted,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: theme.captionStyle.copyWith(
          fontFamily: defaultFontFamily,
          color: highlighted
              ? CafeStudyPalette.sunriseSoft
              : CafeStudyPalette.hudText,
          fontSize: 9.0,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: 112);

    final double w = tp.width + 8;
    final double h = tp.height + 3;
    final double clampedDx = anchor.dx.clamp(
      w / 2 + 4,
      math.max(w / 2 + 4, canvasSize.width - w / 2 - 4),
    );
    final double clampedDy = anchor.dy.clamp(
      h / 2 + 3,
      math.max(h / 2 + 3, canvasSize.height - h / 2 - 3),
    );
    final Rect pill = Rect.fromCenter(
      center: Offset(clampedDx, clampedDy),
      width: w,
      height: h,
    );
    final RRect rrect = RRect.fromRectAndRadius(pill, const Radius.circular(5));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = highlighted
            ? const Color(0xE6101A30)
            : const Color(0xD81C2944),
    );
    if (highlighted) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = CafeStudyPalette.sunriseGold.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
    tp.paint(canvas, Offset(pill.left + 4, pill.top + 1.5));
  }

  @override
  bool shouldRepaint(covariant _CafeStagePainter oldDelegate) {
    return oldDelegate.map.id != map.id ||
        oldDelegate.actor.x != actor.x ||
        oldDelegate.actor.y != actor.y ||
        oldDelegate.actor.facing != actor.facing ||
        oldDelegate.nearbyNpcId != nearbyNpcId ||
        oldDelegate.autoWalkTarget != autoWalkTarget ||
        oldDelegate.showHitboxes != showHitboxes;
  }
}
