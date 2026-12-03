import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/debug/debug_fixture_cafe_npc_gateway.dart';
import '../../../../domain/cafe/cafe_asset_cache_service.dart';
import '../../../../domain/cafe/cafe_map_spec.dart';
import '../../../../domain/cafe/cafe_movement_engine.dart';
import '../../../../domain/cafe/cafe_playable_roster.dart';
import '../../../../domain/models/cafe_npc_models.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/services/cafe_npc_gateway.dart';
import '../../../../domain/services/cafe_realtime_dialogue_service.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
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
  });

  final CafeGraphicsSettings cafeSettings;
  final CafeNpcGateway npcGateway;
  final MediaPickerGateway? mediaPickerGateway;
  final String? gradeLevel;
  final bool isAuthenticated;
  final ValueChanged<CafeInteractionZone>? onInteractZone;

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

  void _advanceWalkStep() {
    _walkTick = (_walkTick + 1) % 4;
  }
  double _holdDx = 0;
  double _holdDy = 0;

  @override
  void initState() {
    super.initState();
    _spawnAt('cafe-main', 'cafe-entrance');
    unawaited(_loadNpcs());
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _autoWalkTimer?.cancel();
    _keyboardFocusNode.dispose();
    CafeAssetCacheService.instance
        .cleanSessionCache(tag: CafeAssetCacheService.tagCafeMap);
    super.dispose();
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
    final CafeMoveOutcome outcome = _engine.step(
      current: _actor,
      inputX: inputX,
      inputY: inputY,
      dtSeconds: dtSeconds,
      map: _currentMap,
    );
    setState(() {
      _advanceWalkStep();
      if (outcome.triggeredPortal != null) {
        final CafePortal portal = outcome.triggeredPortal!;
        _portalBannerVi = 'Đã qua cổng: ${portal.labelVi}';
        _spawnAt(
          portal.toMapId,
          portal.toSpawnId,
          portalLatchId: 'arrived-from-${portal.id}',
        );
      } else {
        _actor = outcome.nextState;
        _lastOutcome = outcome;
      }
    });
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
        setState(() {
          _portalBannerVi = 'Đã qua cổng: ${portal.labelVi}';
          _spawnAt(
            portal.toMapId,
            portal.toSpawnId,
            portalLatchId: 'arrived-from-${portal.id}',
          );
        });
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
        setState(() {
          if (outcome.triggeredPortal != null) {
            final CafePortal portal = outcome.triggeredPortal!;
            _portalBannerVi = 'Đã qua cổng: ${portal.labelVi}';
            _spawnAt(
              portal.toMapId,
              portal.toSpawnId,
              portalLatchId: 'arrived-from-${portal.id}',
            );
          } else {
            _actor = outcome.nextState;
            _lastOutcome = outcome;
          }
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

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final CafePlayableCharacter activeHero =
        CafePlayableRoster.byId(widget.cafeSettings.cafeCharacterId);
    final String avatarName = activeHero.nameVi;
    final CafeNpcActor? nearbyNpc = _lastOutcome.nearbyNpc;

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
              MindClockStatusPill(
                label: avatarName,
                accentWarm: false,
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
                    setState(() {
                      _portalBannerVi = null;
                      _spawnAt(map.id, map.spawns.first.id);
                    });
                  },
                ),
            ],
          ),
          SizedBox(height: mc.space12),
          // Bản đồ 2D với Hitbox chân (Foot-Hitbox), chạm để đi/nói chuyện & kéo tay
          Focus(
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
                      borderRadius: BorderRadius.circular(mc.radiusControl),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: mc.paper,
                          border: Border.all(color: mc.outline, width: 1.5),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: <Widget>[
                            Positioned.fill(
                              child: Opacity(
                                opacity: 0.34,
                                child: Image.asset(
                                  CafePlayableRoster.mapAssetFor(
                                      _currentMap.id),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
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
                            for (final CafeNpcActor npc in _currentMap.npcs)
                              Positioned(
                                left: (npc.x / _currentMap.width) *
                                        stageSize.width -
                                    16,
                                top: (npc.y / _currentMap.height) *
                                        stageSize.height -
                                    22,
                                width: 32,
                                height: 32,
                                child: IgnorePointer(
                                  child: Image.asset(
                                    CafePlayableRoster.spriteAssetForNpcOrActor(
                                      npc.npcId,
                                    ),
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.none,
                                    errorBuilder: (_, __, ___) =>
                                        const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            Positioned(
                              left: (_actor.x / _currentMap.width) *
                                      stageSize.width -
                                  18,
                              top: (_actor.y / _currentMap.height) *
                                      stageSize.height -
                                  24,
                              width: 36,
                              height: 36,
                              child: IgnorePointer(
                                child: Transform.flip(
                                  flipX: _actor.facing == 'west',
                                  child: Image.asset(
                                    CafePlayableRoster.spriteAssetForNpcOrActor(
                                      activeHero.id,
                                      walkStep: _actor.animState == 'walk'
                                          ? _walkTick
                                          : 0,
                                    ),
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.none,
                                    errorBuilder: (_, __, ___) =>
                                        const SizedBox.shrink(),
                                  ),
                                ),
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
          ),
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

    // 1. Sàn gỗ/đá nhẹ với lưới ô vuông 16px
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

    // 2. Cổng chuyển phòng (Portals)
    final Paint portalPaint = Paint()
      ..color = theme.sunrise.withValues(alpha: 0.45);
    final Paint portalStroke = Paint()
      ..color = theme.sunrise
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final CafePortal portal in map.portals) {
      final Rect pr =
          toCanvas(portal.x, portal.y, portal.width, portal.height);
      canvas.drawRect(pr, portalPaint);
      canvas.drawRect(pr, portalStroke);
    }

    // 3. Tường & bàn học (Colliders)
    final Paint wallPaint = Paint()..color = theme.night;
    final Paint furniturePaint = Paint()
      ..color = theme.primary.withValues(alpha: 0.25);
    final Paint furnitureStroke = Paint()
      ..color = theme.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final Paint hitboxStroke = Paint()
      ..color = theme.error
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (final CafeRect rect in map.colliders) {
      final Rect cr = toCanvas(rect.x, rect.y, rect.width, rect.height);
      if (rect.kind == 'wall') {
        canvas.drawRect(cr, wallPaint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(cr, const Radius.circular(3)),
          furniturePaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(cr, const Radius.circular(3)),
          furnitureStroke,
        );
      }
      if (showHitboxes) {
        canvas.drawRect(cr, hitboxStroke);
      }
    }

    // 4. NPCs + Solid Hitbox + Talk Reach Circle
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
            ..strokeWidth = 1.2,
        );
      }
      if (showHitboxes) {
        final CafeRect sr = npc.solidRect(ySquash: map.ySquash);
        canvas.drawRect(toCanvas(sr.x, sr.y, sr.width, sr.height), hitboxStroke);
      }

      canvas.drawCircle(
        center,
        (sx * 7.5).clamp(4.0, 12.0),
        Paint()..color = isNear ? theme.sunrise : theme.primary,
      );
      _drawTag(
        canvas,
        npc.name,
        Offset(center.dx, center.dy - 14),
        isNear ? theme.sunriseSoft : theme.surface,
      );
    }

    // 5. Người chơi + Foot-Hitbox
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
    canvas.drawCircle(
      pCenter,
      (sx * 8.0).clamp(5.0, 13.0),
      Paint()..color = theme.ink,
    );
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
