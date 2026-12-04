import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/debug/debug_fixture_cafe_npc_gateway.dart';
import '../../../../domain/cafe/cafe_asset_cache_service.dart';
import '../../../../domain/cafe/cafe_map_spec.dart';
import '../../../../domain/cafe/cafe_movement_engine.dart';
import '../../../../domain/cafe/cafe_playable_roster.dart' hide CafeBossSpec;
import '../../../../domain/models/cafe_npc_models.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/services/cafe_npc_gateway.dart';
import '../../../../domain/services/cafe_realtime_dialogue_service.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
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
    this.mediaPickerGateway,
    this.gradeLevel,
    this.isAuthenticated = false,
    this.onInteractZone,
    this.immersiveLandscape = false,
    this.coins,
    this.onOpenQuests,
    this.onOpenArena,
    this.onOpenGameSettings,
    this.onExitLandscape,
  });

  final CafeGraphicsSettings cafeSettings;
  final CafeNpcGateway npcGateway;
  final MediaPickerGateway? mediaPickerGateway;
  final String? gradeLevel;
  final bool isAuthenticated;
  final ValueChanged<CafeInteractionZone>? onInteractZone;
  final bool immersiveLandscape;
  final int? coins;
  final VoidCallback? onOpenQuests;
  final VoidCallback? onOpenArena;
  final VoidCallback? onOpenGameSettings;
  final VoidCallback? onExitLandscape;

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
  String _roomGoalVi = 'Hoàn thành 10 câu trọng tâm';
  int _roomDurationMins = 25;
  int _roomSecondsLeft = 25 * 60;
  bool _roomTimerRunning = false;
  Timer? _roomClockTimer;
  int _groupEventWave = 0;
  int _groupCheers = 0;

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
  int _questionCursor = 0;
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
    _followCamEnabled = widget.immersiveLandscape;
    _localCoins = widget.coins ?? 60;
    _spawnAt('cafe-main', 'cafe-entrance');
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
    _roomClockTimer?.cancel();
    _npcIdleTimer?.cancel();
    _fxTimer?.cancel();
    _vsLoadingTimer?.cancel();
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
    final CafeBossQuestionSpec q =
        boss.questions[_questionCursor % boss.questions.length];
    final bool correct = optionIdx == q.correctIndex;
    setState(() {
      _questionCursor += 1;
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
          final int reward = (16 + _bossStageLevel * 4);
          _localCoins += reward;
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
    showCafeBaristaMenuModal(
      context: context,
      currentCoins: widget.coins ?? _localCoins,
      onOrderItem: (CafeMenuItemSpec item) {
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
    if (_roomTimerRunning && _roomSecondsLeft <= 10) {
      return _roomSecondsLeft.isEven ? 'ring-l' : 'ring-r';
    }
    if (_roomTimerRunning) {
      return _roomSecondsLeft.isEven ? 'tick-12' : 'tick-3';
    }
    return 'tick-12';
  }

  void _setRoomTimerRunning(bool run) {
    _roomClockTimer?.cancel();
    _roomClockTimer = null;
    setState(() => _roomTimerRunning = run);
    if (!run) return;
    _roomClockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_roomSecondsLeft <= 1) {
        _roomClockTimer?.cancel();
        _roomClockTimer = null;
        setState(() {
          _roomSecondsLeft = 0;
          _roomTimerRunning = false;
        });
        return;
      }
      setState(() => _roomSecondsLeft -= 1);
    });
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

    if (isStudyRoom && _currentMap.id != mapId) {
      final bool? startImmediately =
          await _showStudyRoomSetupSheet(targetMapId: mapId);
      if (!mounted || startImmediately == null) return;
      setState(() {
        _portalBannerVi = bannerVi ?? 'Đã chuẩn bị xong · Chúc bạn học tốt!';
        _spawnAt(mapId, resolvedSpawn, portalLatchId: portalLatchId);
        _roomSecondsLeft = _roomDurationMins * 60;
      });
      _setRoomTimerRunning(startImmediately);
      return;
    }

    if (!isStudyRoom && _roomTimerRunning) {
      _setRoomTimerRunning(false);
    }
    setState(() {
      _isSitting = false;
      _portalBannerVi = bannerVi;
      _spawnAt(mapId, resolvedSpawn, portalLatchId: portalLatchId);
    });
    if (mapId == 'boss-arena') {
      _startBossStage(stage: _bossStageLevel, subjectCode: _bossSubjectCode);
    }
  }

  Future<bool?> _showStudyRoomSetupSheet({required String targetMapId}) {
    final bool isGroup = targetMapId == 'group-study-room';
    final String guideNpcId = isGroup ? 'anh-khoa-it' : 'linh-ban-hoc';
    final String guideName = isGroup ? 'Anh Khoa IT' : 'Linh Bạn Học';
    String pickedSubject = _roomSubjectCode;
    int pickedMinutes = _roomDurationMins;
    String pickedClock = _roomClockTheme;
    final TextEditingController goalCtrl =
        TextEditingController(text: _roomGoalVi);
    final TextEditingController chatCtrl = TextEditingController();
    String? chatReplyVi;
    bool asking = false;

    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetCtx) {
        final MindClockTheme mc = sheetCtx.mc;
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            Future<void> sendQuickAsk() async {
              final String q = chatCtrl.text.trim();
              if (q.isEmpty || asking) return;
              chatCtrl.clear();
              setSheetState(() {
                asking = true;
                chatReplyVi = '$guideName đang chuẩn bị gợi ý...';
              });
              try {
                final CafeNpcAskResult res =
                    widget.npcGateway is CafeSubjectAskGateway
                        ? await (widget.npcGateway as CafeSubjectAskGateway)
                            .askNpcWithSubject(
                            npcId: guideNpcId,
                            questionText: q,
                            gradeLevel: widget.gradeLevel,
                            subjectCode: pickedSubject,
                          )
                        : await widget.npcGateway.askNpc(
                            npcId: guideNpcId,
                            questionText: q,
                            gradeLevel: widget.gradeLevel,
                          );
                if (!ctx.mounted) return;
                setSheetState(() {
                  asking = false;
                  chatReplyVi = '$guideName: ${res.replyTextVi}';
                });
              } catch (_) {
                if (!ctx.mounted) return;
                setSheetState(() {
                  asking = false;
                  chatReplyVi =
                      '$guideName: Cậu cứ vào bàn đặt đồng hồ $pickedMinutes phút, lát hỏi tiếp nhé!';
                });
              }
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  mc.space16,
                  mc.space16,
                  mc.space16,
                  MediaQuery.of(ctx).viewInsets.bottom + mc.space16,
                ),
                child: SingleChildScrollView(
                  key: const ValueKey<String>('cafe-room-setup-sheet'),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Image.asset(
                            CafePlayableRoster.spriteAssetForNpcOrActor(
                              guideNpcId,
                              pose: 'talk',
                            ),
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
                                  isGroup
                                      ? 'Setup trước khi vào Phòng Nhóm'
                                      : 'Setup trước khi vào Phòng Solo',
                                  style: mc.sectionTitleStyle,
                                ),
                                Text(
                                  '$guideName: "Chốt môn, mục tiêu & chọn Đồng hồ đặt trên bàn trước khi vào nhé!"',
                                  style: mc.captionStyle,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: mc.space12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              key: const ValueKey<String>(
                                  'cafe-room-setup-chat-input'),
                              controller: chatCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Chat hỏi bạn học trước khi vào',
                                isDense: true,
                              ),
                              onSubmitted: (_) => sendQuickAsk(),
                            ),
                          ),
                          SizedBox(width: mc.space8),
                          MindClockButton(
                            key: const ValueKey<String>(
                                'cafe-room-setup-chat-send'),
                            label: 'Hỏi',
                            expand: false,
                            variant: MindClockButtonVariant.secondary,
                            onPressed: sendQuickAsk,
                          ),
                        ],
                      ),
                      if (chatReplyVi != null) ...<Widget>[
                        SizedBox(height: mc.space8),
                        MindClockNoticeBanner(message: chatReplyVi!),
                      ],
                      SizedBox(height: mc.space12),
                      Text('Môn ôn tập', style: mc.chipLabelStyle),
                      SizedBox(height: mc.space4),
                      Wrap(
                        spacing: mc.space4,
                        runSpacing: mc.space4,
                        children: <Widget>[
                          for (final s in _studySubjects)
                            ChoiceChip(
                              label: Text(s.label, style: mc.chipLabelStyle),
                              selected: pickedSubject == s.code,
                              selectedColor: mc.primarySoft,
                              onSelected: (_) => setSheetState(
                                () => pickedSubject = s.code,
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: mc.space8),
                      TextField(
                        key: const ValueKey<String>('cafe-room-setup-goal'),
                        controller: goalCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Mục tiêu phiên học',
                          isDense: true,
                        ),
                      ),
                      SizedBox(height: mc.space8),
                      Text('Thời lượng đồng hồ', style: mc.chipLabelStyle),
                      SizedBox(height: mc.space4),
                      Wrap(
                        spacing: mc.space4,
                        children: <Widget>[
                          for (final int m in const <int>[15, 25, 45, 60])
                            ChoiceChip(
                              label: Text('$m phút', style: mc.chipLabelStyle),
                              selected: pickedMinutes == m,
                              selectedColor: mc.sunriseSoft,
                              onSelected: (_) =>
                                  setSheetState(() => pickedMinutes = m),
                            ),
                        ],
                      ),
                      SizedBox(height: mc.space8),
                      Text('Chọn Item Đồng hồ đặt trên bàn',
                          style: mc.chipLabelStyle),
                      SizedBox(height: mc.space4),
                      Wrap(
                        spacing: mc.space8,
                        children: <Widget>[
                          for (final c in _clockItems)
                            ChoiceChip(
                              key: ValueKey<String>(
                                  'cafe-clock-choice-${c.id}'),
                              avatar: Image.asset(
                                'assets/cafe_v2/clocks/${c.id}/tick-12.png',
                                filterQuality: FilterQuality.none,
                              ),
                              label: Text(c.label, style: mc.chipLabelStyle),
                              selected: pickedClock == c.id,
                              selectedColor: mc.primarySoft,
                              onSelected: (_) =>
                                  setSheetState(() => pickedClock = c.id),
                            ),
                        ],
                      ),
                      SizedBox(height: mc.space8),
                      Text(
                        'Mic & Camera tắt mặc định. Bạn luôn có thể đổi cài đặt trong phòng.',
                        style: mc.captionStyle,
                      ),
                      SizedBox(height: mc.space12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: MindClockButton(
                              key: const ValueKey<String>(
                                  'cafe-room-setup-start'),
                              label: 'Vào & Chạy Đồng hồ',
                              icon: MindClockIconKind.play,
                              onPressed: () {
                                setState(() {
                                  _roomSubjectCode = pickedSubject;
                                  _roomDurationMins = pickedMinutes;
                                  _roomClockTheme = pickedClock;
                                  _roomGoalVi = goalCtrl.text.trim().isEmpty
                                      ? 'Tập trung trọn phiên'
                                      : goalCtrl.text.trim();
                                });
                                Navigator.of(sheetCtx).pop(true);
                              },
                            ),
                          ),
                          SizedBox(width: mc.space8),
                          Expanded(
                            child: MindClockButton(
                              key: const ValueKey<String>(
                                  'cafe-room-setup-prep'),
                              label: 'Vào Chuẩn bị',
                              variant: MindClockButtonVariant.secondary,
                              onPressed: () {
                                setState(() {
                                  _roomSubjectCode = pickedSubject;
                                  _roomDurationMins = pickedMinutes;
                                  _roomClockTheme = pickedClock;
                                  _roomGoalVi = goalCtrl.text.trim().isEmpty
                                      ? 'Tập trung trọn phiên'
                                      : goalCtrl.text.trim();
                                });
                                Navigator.of(sheetCtx).pop(false);
                              },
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

  List<Widget> _buildYSortedStageLayers(
    Size stageSize,
    CafePlayableCharacter activeHero,
  ) {
    final CafeNpcActor? nearbyNpc = _lastOutcome.nearbyNpc;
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
      'solo-study-room' => const <({String slug, double fx, double fy, double fw, double fh})>[
          (slug: 'retro-jukebox', fx: 0.19, fy: 0.47, fw: 0.08, fh: 0.17),
          (slug: 'round-study-table', fx: 0.50, fy: 0.46, fw: 0.115, fh: 0.15),
          (slug: 'oak-bookshelf', fx: 0.85, fy: 0.46, fw: 0.125, fh: 0.22),
          (slug: 'monstera-pot', fx: 0.095, fy: 0.92, fw: 0.065, fh: 0.14),
        ],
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
      for (int nIdx = 0; nIdx < _currentMap.npcs.length; nIdx++)
        () {
          final CafeNpcActor npc = _currentMap.npcs[nIdx];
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
              left: drawX - 18,
              top: drawY - 30,
              width: 36,
              height: 40,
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
                            color: const Color(0xFFF4B95F),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            '!',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1E140C),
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
        _currentMap.id == 'group-study-room') {
      final double cx =
          (_currentMap.id == 'solo-study-room' ? 0.50 : 0.505) *
              stageSize.width;
      final double cy =
          (_currentMap.id == 'solo-study-room' ? 0.39 : 0.56) *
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
      // Boss Sprite đứng sân
      widgets.add(
        Positioned(
          left: 0.72 * stageSize.width - 30,
          top: 0.48 * stageSize.height - 40,
          width: 60,
          height: 60,
          child: IgnorePointer(
            child: Image.asset(
              boss.spritePath(
                widget.cafeSettings.reduceMotion
                    ? 'idle-0'
                    : (_npcIdleTick % 5 == 0
                        ? 'cast-${_npcIdleTick % 2}'
                        : 'idle-${_npcIdleTick % 4}'),
              ),
              fit: BoxFit.contain,
              filterQuality: FilterQuality.none,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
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
                                  actor: _actor,
                                  avatarName: avatarName,
                                  nearbyNpcId: nearbyNpc?.npcId,
                                  autoWalkTarget: _autoWalkTarget,
                                  showHitboxes: _showHitboxes,
                                  theme: mc,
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
      color: const Color(0xFF1F1A17),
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
          // HUD RPG trên đỉnh gọn sạch
          Positioned(
            top: 8,
            left: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: mc.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(mc.radiusControl),
                border: Border.all(color: mc.outline),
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
                              width: 28,
                              height: 28,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.none,
                              errorBuilder: (_, __, ___) => MindClockIcon(
                                MindClockIconKind.user,
                                color: mc.primary,
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(avatarName, style: mc.chipLabelStyle),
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
                            visualDensity: VisualDensity.compact,
                            backgroundColor: mc.sunriseSoft,
                            side: BorderSide(color: mc.sunrise),
                            label: Text('☕ Menu Order', style: mc.chipLabelStyle),
                            onPressed: _openBaristaOrderModal,
                          ),
                          const SizedBox(width: 4),
                          ActionChip(
                            key: const ValueKey<String>('cafe-sit-toggle-btn'),
                            visualDensity: VisualDensity.compact,
                            backgroundColor:
                                _isSitting ? mc.primarySoft : mc.paper,
                            side: BorderSide(
                              color: _isSitting ? mc.primary : mc.outline,
                            ),
                            label: Text(
                              _isSitting ? 'Đứng dậy' : 'Ngồi bàn',
                              style: mc.chipLabelStyle,
                            ),
                            onPressed: () {
                              setState(() => _isSitting = !_isSitting);
                              if (_isSitting) _triggerFxBurst('focus_halo');
                            },
                          ),
                          const SizedBox(width: 8),
                          for (final CafeMapSpec map
                              in CafeMapsCatalog.all.values)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: ChoiceChip(
                                key: ValueKey<String>('cafe-map-tab-${map.id}'),
                                visualDensity: VisualDensity.compact,
                                selected: _currentMap.id == map.id,
                                selectedColor: mc.primarySoft,
                                label: Text(
                                  switch (map.id) {
                                    'cafe-main' => 'Sảnh',
                                    'solo-study-room' => 'Phòng Solo',
                                    'group-study-room' => 'Phòng Nhóm',
                                    'boss-arena' => 'Sân Boss',
                                    _ => map.titleVi,
                                  },
                                  style: mc.chipLabelStyle,
                                ),
                                onSelected: (_) =>
                                    unawaited(_enterMapWithSetup(map.id)),
                              ),
                            ),
                          if (_currentMap.id == 'solo-study-room' ||
                              _currentMap.id == 'group-study-room') ...<Widget>[
                            const SizedBox(width: 4),
                            ActionChip(
                              key: const ValueKey<String>(
                                  'cafe-inroom-timer-toggle'),
                              visualDensity: VisualDensity.compact,
                              backgroundColor: mc.primarySoft,
                              label: Text(
                                '⏱ ${_formatClockMmSs(_roomSecondsLeft)} · ${_roomTimerRunning ? "Dừng" : "Chạy"}',
                                style: mc.chipLabelStyle,
                              ),
                              onPressed: () =>
                                  _setRoomTimerRunning(!_roomTimerRunning),
                            ),
                            if (_currentMap.id == 'group-study-room') ...<Widget>[
                              const SizedBox(width: 4),
                              ActionChip(
                                key: const ValueKey<String>(
                                    'cafe-group-mini-event-btn'),
                                visualDensity: VisualDensity.compact,
                                backgroundColor: mc.sunriseSoft,
                                label: Text('Trà Sữa $_groupEventWave/3',
                                    style: mc.chipLabelStyle),
                                onPressed: _showGroupMiniEventSheet,
                              ),
                            ],
                          ],
                          if (widget.onOpenQuests != null) ...<Widget>[
                            const SizedBox(width: 6),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              backgroundColor: mc.sunriseSoft,
                              label: Text('Nhiệm vụ & Order',
                                  style: mc.chipLabelStyle),
                              onPressed: widget.onOpenQuests,
                            ),
                          ],
                          if (widget.onOpenArena != null) ...<Widget>[
                            const SizedBox(width: 4),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              backgroundColor: mc.primarySoft,
                              label:
                                  Text('Đấu trường', style: mc.chipLabelStyle),
                              onPressed: widget.onOpenArena,
                            ),
                          ],
                          if (widget.onOpenGameSettings != null) ...<Widget>[
                            const SizedBox(width: 4),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              label: Text('Cài đặt Game',
                                  style: mc.chipLabelStyle),
                              onPressed: widget.onOpenGameSettings,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (widget.onExitLandscape != null) ...<Widget>[
                    const SizedBox(width: 6),
                    ActionChip(
                      key: const ValueKey<String>('cafe-exit-landscape-btn'),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: mc.paper,
                      label: Text('✕ Về App dọc', style: mc.chipLabelStyle),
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
          // Cụm D-pad góc trái dưới chuẩn game ngang di động
          Positioned(
            left: 14,
            bottom: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: mc.surface.withValues(alpha: 0.84),
                borderRadius: BorderRadius.circular(mc.radiusCard),
                border: Border.all(color: mc.outline),
              ),
              child: Padding(
                padding: const EdgeInsets.all(6),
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
                    const SizedBox(height: 4),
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
                        const SizedBox(width: 24),
                        _DirectionPadButton(
                          key: const ValueKey<String>('cafe-move-right'),
                          label: '→',
                          onTap: () => _stepMove(1, 0),
                          onHoldStart: () => _startHoldMove(1, 0),
                          onHoldEnd: _stopHoldMove,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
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
    final CafeBossQuestionSpec q =
        boss.questions[_questionCursor % boss.questions.length];
    return Container(
      key: const ValueKey<String>('cafe-boss-combat-dock'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xEB221A15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: mc.sunrise, width: 1.4),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB23A48),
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
                const SizedBox(width: 6),
                Text(
                  'Bạn: $_playerHp HP · $_playerArmor Giáp · $_playerQi/3 Qi',
                  style: const TextStyle(
                    color: Color(0xFFF4B95F),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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
                for (final (String code, String label)
                    in CafeGameCatalog.bossesBySubject.entries
                        .map((e) => (e.key, e.value.subjectNameVi)))
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      selected: _bossSubjectCode == code,
                      selectedColor: mc.sunriseSoft,
                      backgroundColor: const Color(0xFF33271E),
                      label: Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _bossSubjectCode == code
                              ? const Color(0xFF1F1610)
                              : Colors.white,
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
                  selectedColor: mc.primarySoft,
                  label: const Text('[1] Đánh thường (+1 Qi)',
                      style: TextStyle(fontSize: 11)),
                  onSelected: (_) => setState(() => _selectedSkillIdx = 0),
                ),
                const SizedBox(width: 4),
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  selected: _selectedSkillIdx == 1,
                  selectedColor: mc.primarySoft,
                  label: const Text('[2] Chiêu 1 (-1 Qi · +12 Giáp)',
                      style: TextStyle(fontSize: 11)),
                  onSelected: _playerQi >= 1
                      ? (_) => setState(() => _selectedSkillIdx = 1)
                      : null,
                ),
                const SizedBox(width: 4),
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  selected: _selectedSkillIdx == 2,
                  selectedColor: mc.sunriseSoft,
                  label: const Text('[3] Tuyệt Kỹ (-2 Qi · 52 ST)',
                      style: TextStyle(fontSize: 11)),
                  onSelected: _playerQi >= 2
                      ? (_) => setState(() => _selectedSkillIdx = 2)
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            q.promptVi,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (int i = 0; i < q.options.length; i++)
                ElevatedButton(
                  key: ValueKey<String>('cafe-boss-opt-$i'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF362A20),
                    foregroundColor: const Color(0xFFFDF6E9),
                    visualDensity: VisualDensity.compact,
                    side: const BorderSide(color: Color(0xFF8D6B46)),
                  ),
                  onPressed: () => _submitBossAnswer(i),
                  child: Text(
                    q.options[i],
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
            ],
          ),
          if (_bossFeedbackVi != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              _bossFeedbackVi!,
              style: const TextStyle(
                color: Color(0xFF5EEAD4),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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

    return MindClockCard(
      key: const ValueKey<String>('cafe-playable-stage-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(_currentMap.titleVi, style: mc.sectionTitleStyle),
              ActionChip(
                key: const ValueKey<String>('cafe-open-barista-btn'),
                visualDensity: VisualDensity.compact,
                backgroundColor: mc.sunriseSoft,
                side: BorderSide(color: mc.sunrise),
                label: Text('☕ Menu Order', style: mc.chipLabelStyle),
                onPressed: _openBaristaOrderModal,
              ),
              ActionChip(
                key: const ValueKey<String>('cafe-sit-toggle-btn'),
                visualDensity: VisualDensity.compact,
                backgroundColor: _isSitting ? mc.primarySoft : mc.paper,
                side: BorderSide(color: _isSitting ? mc.primary : mc.outline),
                label: Text(
                  _isSitting ? 'Đứng dậy' : 'Ngồi bàn',
                  style: mc.chipLabelStyle,
                ),
                onPressed: () {
                  setState(() => _isSitting = !_isSitting);
                  if (_isSitting) _triggerFxBurst('focus_halo');
                },
              ),
              ActionChip(
                key: const ValueKey<String>('cafe-cam-toggle-btn'),
                visualDensity: VisualDensity.compact,
                backgroundColor: _followCamEnabled ? mc.primarySoft : mc.paper,
                side: BorderSide(
                  color: _followCamEnabled ? mc.primary : mc.outline,
                ),
                label: Text(
                  _followCamEnabled ? 'Cam RPG: Bật' : 'Cam RPG: Toàn cảnh',
                  style: mc.chipLabelStyle,
                ),
                onPressed: () =>
                    setState(() => _followCamEnabled = !_followCamEnabled),
              ),
              if (kDebugMode)
                ActionChip(
                  key: const ValueKey<String>('cafe-toggle-hitboxes'),
                  backgroundColor:
                      _showHitboxes ? mc.sunriseSoft : mc.paper,
                  side: BorderSide(
                    color: _showHitboxes ? mc.sunrise : mc.outline,
                  ),
                  label: Text(
                    _showHitboxes ? 'Hitbox: Bật' : 'Hitbox: Tắt',
                    style: mc.chipLabelStyle,
                  ),
                  onPressed: () {
                    setState(() => _showHitboxes = !_showHitboxes);
                  },
                ),
            ],
          ),
          SizedBox(height: mc.space8),
          Wrap(
            spacing: mc.space4,
            runSpacing: mc.space4,
            children: <Widget>[
              for (final CafeMapSpec map in CafeMapsCatalog.all.values)
                ChoiceChip(
                  key: ValueKey<String>('cafe-map-tab-${map.id}'),
                  selected: _currentMap.id == map.id,
                  selectedColor: mc.primarySoft,
                  label: Text(
                    switch (map.id) {
                      'cafe-main' => 'Sảnh Cafe',
                      'solo-study-room' => 'Phòng Solo',
                      'group-study-room' => 'Phòng Nhóm',
                      'boss-arena' => 'Sân Boss',
                      _ => map.titleVi,
                    },
                    style: mc.chipLabelStyle,
                  ),
                  onSelected: (bool _) {
                    unawaited(_enterMapWithSetup(map.id));
                  },
                ),
            ],
          ),
          SizedBox(height: mc.space12),
          // Bản đồ 2D với Hitbox chân (Foot-Hitbox), chạm để đi/nói chuyện & kéo tay
          _buildInteractiveStageCanvas(mc, activeHero, avatarName, nearbyNpc),
          if (_currentMap.id == 'boss-arena' &&
              !_vsLoadingActive &&
              _stageVictoryResult == null) ...<Widget>[
            SizedBox(height: mc.space8),
            _buildBossCombatDock(mc),
          ],
          if (_currentMap.id == 'solo-study-room' ||
              _currentMap.id == 'group-study-room') ...<Widget>[
            SizedBox(height: mc.space8),
            Container(
              key: const ValueKey<String>('cafe-inroom-clock-bar'),
              width: double.infinity,
              padding: EdgeInsets.all(mc.space8),
              decoration: BoxDecoration(
                color: mc.primarySoft,
                borderRadius: BorderRadius.circular(mc.radiusControl),
                border: Border.all(color: mc.primary, width: 1.25),
              ),
              child: Wrap(
                spacing: mc.space8,
                runSpacing: mc.space8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Image.asset(
                    'assets/cafe_v2/clocks/$_roomClockTheme/${_deskClockFrameName()}.png',
                    width: 34,
                    height: 34,
                    filterQuality: FilterQuality.none,
                    errorBuilder: (_, __, ___) => MindClockIcon(
                      MindClockIconKind.clock,
                      color: mc.primary,
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Đồng hồ phòng học · ${_formatClockMmSs(_roomSecondsLeft)}',
                        style: mc.sectionTitleStyle,
                      ),
                      Text(
                        'Mục tiêu: $_roomGoalVi ($_roomSubjectCode)',
                        style: mc.captionStyle,
                      ),
                    ],
                  ),
                  MindClockButton(
                    key: const ValueKey<String>('cafe-inroom-timer-toggle'),
                    label: _roomTimerRunning ? 'Tạm dừng' : 'Bắt đầu',
                    expand: false,
                    icon: _roomTimerRunning
                        ? MindClockIconKind.pause
                        : MindClockIconKind.play,
                    onPressed: () =>
                        _setRoomTimerRunning(!_roomTimerRunning),
                  ),
                  MindClockButton(
                    key: const ValueKey<String>('cafe-inroom-setup-btn'),
                    label: 'Đổi Đồng hồ',
                    expand: false,
                    variant: MindClockButtonVariant.secondary,
                    onPressed: () =>
                        _showStudyRoomSetupSheet(targetMapId: _currentMap.id),
                  ),
                  if (_currentMap.id == 'group-study-room')
                    MindClockButton(
                      key: const ValueKey<String>('cafe-group-mini-event-btn'),
                      label: 'Mini-Event Nhóm ($_groupEventWave/3)',
                      expand: false,
                      variant: MindClockButtonVariant.secondary,
                      onPressed: _showGroupMiniEventSheet,
                    ),
                ],
              ),
            ),
          ],
          if (kDebugMode) ...<Widget>[
            SizedBox(height: mc.space8),
            Container(
              key: const ValueKey<String>('cafe-collision-status'),
              width: double.infinity,
              padding: EdgeInsets.all(mc.space8),
              decoration: BoxDecoration(
                color: _lastOutcome.isBlocked ? mc.sunriseSoft : mc.primarySoft,
                borderRadius: BorderRadius.circular(mc.radiusChip),
                border: Border.all(
                  color: _lastOutcome.isBlocked ? mc.error : mc.primary,
                ),
              ),
              child: Text(
                _movementDiagnosticMessage(),
                style: mc.captionStyle.copyWith(
                  color: mc.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          SizedBox(height: mc.space12),
          // Điều khiển D-pad + nút hỏi NPC đứng gần
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _DirectionPadButton(
                key: const ValueKey<String>('cafe-move-left'),
                label: '← Trái',
                onTap: () => _stepMove(-1, 0),
                onHoldStart: () => _startHoldMove(-1, 0),
                onHoldEnd: _stopHoldMove,
              ),
              _DirectionPadButton(
                key: const ValueKey<String>('cafe-move-up'),
                label: '↑ Lên',
                onTap: () => _stepMove(0, -1),
                onHoldStart: () => _startHoldMove(0, -1),
                onHoldEnd: _stopHoldMove,
              ),
              _DirectionPadButton(
                key: const ValueKey<String>('cafe-move-down'),
                label: '↓ Xuống',
                onTap: () => _stepMove(0, 1),
                onHoldStart: () => _startHoldMove(0, 1),
                onHoldEnd: _stopHoldMove,
              ),
              _DirectionPadButton(
                key: const ValueKey<String>('cafe-move-right'),
                label: '→ Phải',
                onTap: () => _stepMove(1, 0),
                onHoldStart: () => _startHoldMove(1, 0),
                onHoldEnd: _stopHoldMove,
              ),
              if (nearbyNpc != null)
                MindClockButton(
                  key: const ValueKey<String>('cafe-ask-nearby-npc'),
                  label: 'Hỏi ${nearbyNpc.name}',
                  icon: MindClockIconKind.book,
                  expand: false,
                  onPressed: () => _openNpcDialogue(nearbyNpc.npcId),
                ),
              if (_lastOutcome.nearbyInteraction != null &&
                  widget.onInteractZone != null)
                MindClockButton(
                  key: const ValueKey<String>('cafe-interact-zone-button'),
                  label: 'Mở: ${_lastOutcome.nearbyInteraction!.labelVi}',
                  icon: MindClockIconKind.sunrise,
                  variant: MindClockButtonVariant.secondary,
                  expand: false,
                  onPressed: () =>
                      widget.onInteractZone!(_lastOutcome.nearbyInteraction!),
                ),
            ],
          ),
          SizedBox(height: mc.space12),
          Text(
            'Hỏi trực tiếp 14 NPC Gemini theo môn THPT/ĐGNL:',
            style: mc.chipLabelStyle,
          ),
          SizedBox(height: mc.space8),
          Wrap(
            spacing: mc.space4,
            runSpacing: mc.space4,
            children: <Widget>[
              for (final CafeNpcProfile npc in _npcCatalog)
                ActionChip(
                  key: ValueKey<String>('cafe-npc-quick-${npc.npcId}'),
                  backgroundColor:
                      nearbyNpc?.npcId == npc.npcId ? mc.sunriseSoft : mc.surface,
                  side: BorderSide(
                    color: nearbyNpc?.npcId == npc.npcId
                        ? mc.sunrise
                        : mc.outline,
                  ),
                  label: Text(
                    npc.subjectCode == null
                        ? npc.name
                        : '${npc.name} (${npc.subjectCode})',
                    style: mc.captionStyle.copyWith(
                      color: mc.ink,
                      fontSize: 12,
                    ),
                  ),
                  onPressed: () => _openNpcDialogue(npc.npcId),
                ),
            ],
          ),
        ],
      ),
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
    final MindClockTheme mc = context.mc;
    return GestureDetector(
      onLongPressStart: (_) => onHoldStart(),
      onLongPressEnd: (_) => onHoldEnd(),
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: Size(48, mc.minTouchTarget),
          padding: EdgeInsets.symmetric(horizontal: mc.space12),
          foregroundColor: mc.ink,
          side: BorderSide(color: mc.outline, width: 1.25),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(mc.radiusControl),
          ),
        ),
        child: Text(label, style: mc.chipLabelStyle),
      ),
    );
  }
}

class _CafeStagePainter extends CustomPainter {
  const _CafeStagePainter({
    required this.map,
    required this.actor,
    required this.avatarName,
    required this.nearbyNpcId,
    required this.autoWalkTarget,
    required this.showHitboxes,
    required this.theme,
  });

  final CafeMapSpec map;
  final CafeActorState actor;
  final String avatarName;
  final String? nearbyNpcId;
  final Offset? autoWalkTarget;
  final bool showHitboxes;
  final MindClockTheme theme;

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

    // 2. Cổng chuyển phòng (vòng sáng RPG gọn)
    final Paint portalPaint = Paint()
      ..color = theme.sunrise.withValues(alpha: 0.24);
    final Paint portalStroke = Paint()
      ..color = theme.sunrise.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final CafePortal portal in map.portals) {
      final Rect pr =
          toCanvas(portal.x, portal.y, portal.width, portal.height);
      canvas.drawOval(pr, portalPaint);
      canvas.drawOval(pr, portalStroke);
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

    // 4. Vòng tương tác NPC gần nhất + nhãn gọn
    for (final CafeNpcActor npc in map.npcs) {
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

      _drawTag(
        canvas,
        npc.name,
        Offset(center.dx, center.dy - 14),
        isNear ? theme.sunriseSoft : theme.surface,
      );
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
    _drawTag(canvas, avatarName, Offset(pCenter.dx, pCenter.dy + 10), theme.sunriseSoft);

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

  void _drawTag(Canvas canvas, String text, Offset anchor, Color bg) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: theme.captionStyle.copyWith(
          color: theme.ink,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: 110);

    final Rect pill = Rect.fromCenter(
      center: anchor,
      width: tp.width + 6,
      height: tp.height + 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(pill, const Radius.circular(3)),
      Paint()..color = bg.withValues(alpha: 0.92),
    );
    tp.paint(canvas, Offset(pill.left + 3, pill.top + 1));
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
