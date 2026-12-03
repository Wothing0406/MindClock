import 'dart:math' as math;

import 'cafe_map_spec.dart';

class CafeActorState {
  const CafeActorState({
    required this.x,
    required this.y,
    this.facing = 'south',
    this.animState = 'idle',
    this.portalLatchId,
  });

  final double x;
  final double y;
  final String facing; // 'north' | 'south' | 'east' | 'west'
  final String animState; // 'idle' | 'walk' | 'sit' | 'talk'
  final String? portalLatchId;

  CafeActorState copyWith({
    double? x,
    double? y,
    String? facing,
    String? animState,
    String? portalLatchId,
    bool clearPortalLatch = false,
  }) {
    return CafeActorState(
      x: x ?? this.x,
      y: y ?? this.y,
      facing: facing ?? this.facing,
      animState: animState ?? this.animState,
      portalLatchId:
          clearPortalLatch ? null : (portalLatchId ?? this.portalLatchId),
    );
  }
}

class CafeMoveOutcome {
  const CafeMoveOutcome({
    required this.nextState,
    this.blockedX = false,
    this.blockedY = false,
    this.blockedByIds = const <String>[],
    this.blockedByLabels = const <String>[],
    this.slidAlongWall = false,
    this.cornerNudgeApplied = false,
    this.triggeredPortal,
    this.nearbyNpc,
    this.nearbyInteraction,
  });

  final CafeActorState nextState;
  final bool blockedX;
  final bool blockedY;
  final List<String> blockedByIds;
  final List<String> blockedByLabels;
  final bool slidAlongWall;
  final bool cornerNudgeApplied;
  final CafePortal? triggeredPortal;
  final CafeNpcActor? nearbyNpc;
  final CafeInteractionZone? nearbyInteraction;

  bool get isBlocked => blockedX || blockedY;
}

/// Engine vật lý 2D Quán Cafe:
/// - Hitbox đặt ở bàn chân (`actorRadius`, `ySquash`) khớp 2.5D top-down để không cấn đầu vào bàn.
/// - Chia bước nhỏ (sub-step <= 2.5 px) chống xuyên tường mỏng ở FPS thấp.
/// - Tách trục X -> Y + tự động đẩy trượt mép góc bàn (`cornerSlideTolerancePx`) để không bị "cấn góc".
/// - Xuất báo cáo rõ ràng `blockedByIds` / `blockedByLabels` / `slidAlongWall` / `cornerNudgeApplied`.
class CafeMovementEngine {
  const CafeMovementEngine({
    this.moveSpeedPxPerSec = 104.0,
    this.maxSubStepPx = 2.5,
    this.cornerSlideTolerancePx = 5.0,
  });

  final double moveSpeedPxPerSec;
  final double maxSubStepPx;
  final double cornerSlideTolerancePx;

  List<CafeRect> allSolidColliders(CafeMapSpec map) {
    return <CafeRect>[
      ...map.colliders,
      for (final CafeNpcActor npc in map.npcs)
        npc.solidRect(ySquash: map.ySquash),
    ];
  }

  List<CafeRect> findOverlappingColliders({
    required double x,
    required double y,
    required CafeMapSpec map,
    required List<CafeRect> solids,
  }) {
    final double r = map.actorRadius;
    final double hh = r * map.ySquash;
    final double left = x - r;
    final double right = x + r;
    final double top = y - hh;
    final double bottom = y + hh;

    final List<CafeRect> hits = <CafeRect>[];
    if (left < 0) {
      hits.add(const CafeRect(
        id: 'world_west_bound',
        labelVi: 'Mé tường Tây',
        x: -100,
        y: 0,
        width: 100,
        height: 1000,
        kind: 'wall',
      ));
    }
    if (right > map.width) {
      hits.add(CafeRect(
        id: 'world_east_bound',
        labelVi: 'Mé tường Đông',
        x: map.width,
        y: 0,
        width: 100,
        height: 1000,
        kind: 'wall',
      ));
    }
    if (top < 0) {
      hits.add(const CafeRect(
        id: 'world_north_bound',
        labelVi: 'Mé tường Bắc',
        x: 0,
        y: -100,
        width: 1000,
        height: 100,
        kind: 'wall',
      ));
    }
    if (bottom > map.height) {
      hits.add(CafeRect(
        id: 'world_south_bound',
        labelVi: 'Mé tường Nam',
        x: 0,
        y: map.height,
        width: 1000,
        height: 100,
        kind: 'wall',
      ));
    }
    for (final CafeRect rect in solids) {
      if (rect.overlapsBox(left, top, right, bottom)) {
        hits.add(rect);
      }
    }
    return hits;
  }

  CafeMoveOutcome step({
    required CafeActorState current,
    required double inputX,
    required double inputY,
    required double dtSeconds,
    required CafeMapSpec map,
  }) {
    final double clampedDt = dtSeconds.clamp(0.0, 0.25);
    final double len = math.sqrt(inputX * inputX + inputY * inputY);
    final double nx = len > 0.001 ? (inputX / len) * math.min(1.0, len) : 0.0;
    final double ny = len > 0.001 ? (inputY / len) * math.min(1.0, len) : 0.0;

    final String facing = _facingFor(nx, ny, current.facing);
    if (len <= 0.001 || clampedDt <= 0) {
      return CafeMoveOutcome(
        nextState: current.copyWith(facing: facing, animState: 'idle'),
        nearbyNpc: findNearestNpc(current.x, current.y, map),
        nearbyInteraction: findNearestInteraction(current.x, current.y, map),
      );
    }

    final List<CafeRect> solids = allSolidColliders(map);
    final double totalDx = nx * moveSpeedPxPerSec * clampedDt;
    final double totalDy = ny * moveSpeedPxPerSec * clampedDt;
    final double dist = math.sqrt(totalDx * totalDx + totalDy * totalDy);
    final int subSteps = math.max(1, (dist / maxSubStepPx).ceil());
    final double stepDx = totalDx / subSteps;
    final double stepDy = totalDy / subSteps;

    double curX = current.x;
    double curY = current.y;
    bool blockedX = false;
    bool blockedY = false;
    bool cornerNudged = false;
    final Set<String> hitIds = <String>{};
    final Set<String> hitLabels = <String>{};

    final double r = map.actorRadius;
    final double hh = r * map.ySquash;

    for (int s = 0; s < subSteps; s++) {
      // 1. Tách trục X trước
      if (stepDx.abs() > 1e-6) {
        final double tryX = (curX + stepDx).clamp(r, map.width - r);
        final List<CafeRect> hitsX =
            findOverlappingColliders(x: tryX, y: curY, map: map, solids: solids);
        if (hitsX.isEmpty) {
          curX = tryX;
        } else {
          // Kiểm tra chống cấn góc: chỉ sượt nhẹ mép trên/dưới <= cornerSlideTolerancePx khi đang đi gần như ngang
          bool nudged = false;
          if (hitsX.length == 1 && ny.abs() < 0.35) {
            final CafeRect obstacle = hitsX.first;
            final double feetTop = curY - hh;
            final double feetBottom = curY + hh;
            final double overlapTop = obstacle.bottom - feetTop;
            final double overlapBottom = feetBottom - obstacle.y;
            if (overlapTop > 0 && overlapTop <= cornerSlideTolerancePx) {
              final double nudgeY = obstacle.bottom + hh + 0.25;
              if (findOverlappingColliders(
                      x: tryX, y: nudgeY, map: map, solids: solids)
                  .isEmpty) {
                curY = nudgeY;
                curX = tryX;
                nudged = true;
                cornerNudged = true;
              }
            } else if (overlapBottom > 0 &&
                overlapBottom <= cornerSlideTolerancePx) {
              final double nudgeY = obstacle.y - hh - 0.25;
              if (findOverlappingColliders(
                      x: tryX, y: nudgeY, map: map, solids: solids)
                  .isEmpty) {
                curY = nudgeY;
                curX = tryX;
                nudged = true;
                cornerNudged = true;
              }
            }
          }
          if (!nudged) {
            blockedX = true;
            for (final CafeRect h in hitsX) {
              hitIds.add(h.id);
              hitLabels.add(h.labelVi);
            }
          }
        }
      }

      // 2. Giải quyết trục Y độc lập -> đi chéo chạm tường sẽ trượt dọc tường mượt mà
      if (stepDy.abs() > 1e-6) {
        final double tryY = (curY + stepDy).clamp(hh, map.height - hh);
        final List<CafeRect> hitsY =
            findOverlappingColliders(x: curX, y: tryY, map: map, solids: solids);
        if (hitsY.isEmpty) {
          curY = tryY;
        } else {
          bool nudged = false;
          if (hitsY.length == 1 && nx.abs() < 0.35) {
            final CafeRect obstacle = hitsY.first;
            final double feetLeft = curX - r;
            final double feetRight = curX + r;
            final double overlapLeft = obstacle.right - feetLeft;
            final double overlapRight = feetRight - obstacle.x;
            if (overlapLeft > 0 && overlapLeft <= cornerSlideTolerancePx) {
              final double nudgeX = obstacle.right + r + 0.25;
              if (findOverlappingColliders(
                      x: nudgeX, y: tryY, map: map, solids: solids)
                  .isEmpty) {
                curX = nudgeX;
                curY = tryY;
                nudged = true;
                cornerNudged = true;
              }
            } else if (overlapRight > 0 &&
                overlapRight <= cornerSlideTolerancePx) {
              final double nudgeX = obstacle.x - r - 0.25;
              if (findOverlappingColliders(
                      x: nudgeX, y: tryY, map: map, solids: solids)
                  .isEmpty) {
                curX = nudgeX;
                curY = tryY;
                nudged = true;
                cornerNudged = true;
              }
            }
          }
          if (!nudged) {
            blockedY = true;
            for (final CafeRect h in hitsY) {
              hitIds.add(h.id);
              hitLabels.add(h.labelVi);
            }
          }
        }
      }
    }

    final bool actuallyMoved =
        (curX - current.x).abs() > 0.01 || (curY - current.y).abs() > 0.01;
    final bool slidAlongWall = actuallyMoved && (blockedX ^ blockedY);

    // 3. Kiểm tra cổng chuyển phòng theo đúng hướng đi (intent + latch)
    CafePortal? activePortalOverlap;
    for (final CafePortal portal in map.portals) {
      if (portal.overlapsBox(curX - r, curY - hh, curX + r, curY + hh)) {
        activePortalOverlap = portal;
        break;
      }
    }

    String? nextLatch = current.portalLatchId;
    if (activePortalOverlap == null) {
      nextLatch = null;
    }

    CafePortal? triggeredPortal;
    if (activePortalOverlap != null &&
        nextLatch != activePortalOverlap.id) {
      final double normLen = math.sqrt(nx * nx + ny * ny);
      if (normLen > 0.01) {
        final double dot =
            (nx / normLen) * activePortalOverlap.travelDirX +
                (ny / normLen) * activePortalOverlap.travelDirY;
        if (dot > 0.35) {
          triggeredPortal = activePortalOverlap;
        }
      }
    }

    return CafeMoveOutcome(
      nextState: CafeActorState(
        x: curX,
        y: curY,
        facing: facing,
        animState: actuallyMoved ? 'walk' : 'idle',
        portalLatchId: triggeredPortal?.id ?? nextLatch,
      ),
      blockedX: blockedX,
      blockedY: blockedY,
      blockedByIds: hitIds.toList(growable: false),
      blockedByLabels: hitLabels.toList(growable: false),
      slidAlongWall: slidAlongWall,
      cornerNudgeApplied: cornerNudged,
      triggeredPortal: triggeredPortal,
      nearbyNpc: findNearestNpc(curX, curY, map),
      nearbyInteraction: findNearestInteraction(curX, curY, map),
    );
  }

  CafeNpcActor? findNearestNpc(double x, double y, CafeMapSpec map) {
    CafeNpcActor? best;
    double bestDist = double.infinity;
    for (final CafeNpcActor npc in map.npcs) {
      final double dx = x - npc.x;
      final double dy = y - npc.y;
      final double d = math.sqrt(dx * dx + dy * dy);
      if (d <= npc.talkReach && d < bestDist) {
        best = npc;
        bestDist = d;
      }
    }
    return best;
  }

  CafeInteractionZone? findNearestInteraction(
      double x, double y, CafeMapSpec map) {
    CafeInteractionZone? best;
    double bestDist = double.infinity;
    for (final CafeInteractionZone zone in map.interactions) {
      final double dx = x - zone.x;
      final double dy = y - zone.y;
      final double d = math.sqrt(dx * dx + dy * dy);
      if (d <= zone.reach && d < bestDist) {
        best = zone;
        bestDist = d;
      }
    }
    return best;
  }

  /// Tìm NPC vừa được người dùng chạm trực tiếp trên sân chơi 2D (`hitRadius` thế giới).
  CafeNpcActor? findNpcNearPoint(
    double worldX,
    double worldY,
    CafeMapSpec map, {
    double hitRadius = 20.0,
  }) {
    CafeNpcActor? best;
    double bestDist = double.infinity;
    for (final CafeNpcActor npc in map.npcs) {
      final double dx = worldX - npc.x;
      final double dy = worldY - npc.y;
      final double d = math.sqrt(dx * dx + dy * dy);
      if (d <= hitRadius && d < bestDist) {
        best = npc;
        bestDist = d;
      }
    }
    return best;
  }

  /// Tính hướng quay mặt từ điểm hiện tại nhìn sang mục tiêu (NPC hoặc điểm chạm).
  String facingTowards({
    required double fromX,
    required double fromY,
    required double toX,
    required double toY,
    String fallback = 'south',
  }) {
    return _facingFor(toX - fromX, toY - fromY, fallback);
  }

  /// Bước 1 nhịp hướng về `(targetX, targetY)` thông qua đúng bộ va chạm chống cấn góc.
  CafeMoveOutcome stepTowards({
    required CafeActorState current,
    required double targetX,
    required double targetY,
    required double dtSeconds,
    required CafeMapSpec map,
    double stopRadius = 2.0,
  }) {
    final double dx = targetX - current.x;
    final double dy = targetY - current.y;
    final double dist = math.sqrt(dx * dx + dy * dy);
    if (dist <= stopRadius) {
      return CafeMoveOutcome(
        nextState: current.copyWith(animState: 'idle'),
        nearbyNpc: findNearestNpc(current.x, current.y, map),
        nearbyInteraction: findNearestInteraction(current.x, current.y, map),
      );
    }
    return step(
      current: current,
      inputX: dx / dist,
      inputY: dy / dist,
      dtSeconds: dtSeconds,
      map: map,
    );
  }

  static String _facingFor(double nx, double ny, String fallback) {
    if (nx.abs() < 0.01 && ny.abs() < 0.01) return fallback;
    if (nx.abs() >= ny.abs()) {
      return nx >= 0 ? 'east' : 'west';
    }
    return ny >= 0 ? 'south' : 'north';
  }
}
