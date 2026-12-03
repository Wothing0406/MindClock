import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart';

import '../services/cafe_realtime_dialogue_service.dart';
import 'cafe_map_spec.dart';
import 'cafe_playable_roster.dart';

/// Quản lý chuẩn **Asset ID -> Path** và dọn cache có kiểm soát theo phiên/lượt chơi (`T108`).
///
/// - Định danh theo prefix: `map:<id>`, `hero:<id>[:cast|walk:<0..3>]`,
///   `boss:<id>`, `item:<id>`, `badge:<id>`, `companion:<file>`.
/// - Sau mỗi lượt học/trận đấu hoặc đổi map Quán Cafe, gọi [cleanSessionCache]
///   để evict đúng ảnh nặng theo tag và cắt gọn pool thoại AI thay vì giữ vô hạn.
class CafeAssetCacheService {
  CafeAssetCacheService({
    int maxImageCacheBytes = defaultMaxImageCacheBytes,
    bool Function(String assetPath)? evictImageOverride,
    void Function()? clearLiveImagesOverride,
  })  : _maxImageCacheBytes = maxImageCacheBytes,
        _evictImageOverride = evictImageOverride,
        _clearLiveImagesOverride = clearLiveImagesOverride;

  static const int defaultMaxImageCacheBytes = 40 * 1024 * 1024;
  static const String tagCafeMap = 'cafe_map';
  static const String tagStudyRoom = 'study_room';
  static const String tagArenaMatch = 'arena_match';

  static final CafeAssetCacheService instance = CafeAssetCacheService();

  static final RegExp _safeSlug = RegExp(r'^[a-z0-9_-]+$');
  static final RegExp _safeFile = RegExp(r'^[a-zA-Z0-9_.-]+$');

  final int _maxImageCacheBytes;
  final bool Function(String assetPath)? _evictImageOverride;
  final void Function()? _clearLiveImagesOverride;
  final Map<String, Set<String>> _trackedByTag = <String, Set<String>>{};

  /// Ánh xạ một `assetId` có prefix sang đường dẫn asset hợp lệ (hoặc `null` nếu không hợp lệ).
  static String? resolveAssetPath(String assetIdOrPath) {
    final String raw = assetIdOrPath.trim();
    if (raw.isEmpty || raw.contains('..')) return null;
    if (raw.startsWith('assets/')) return raw;

    final int sep = raw.indexOf(':');
    if (sep <= 0) return null;
    final String kind = raw.substring(0, sep);
    final String rest = raw.substring(sep + 1);

    switch (kind) {
      case 'map':
        if (!_safeSlug.hasMatch(rest)) return null;
        if (!CafeMapsCatalog.all.containsKey(rest) &&
            rest != 'challenge-sanctuary') {
          return null;
        }
        return CafePlayableRoster.mapAssetFor(rest);
      case 'hero':
        final List<String> parts = rest.split(':');
        final String id = parts.first;
        if (!_safeSlug.hasMatch(id)) return null;
        final CafePlayableCharacter hero = CafePlayableRoster.byId(id);
        if (hero.id != id) return null;
        if (parts.length == 1) return hero.portraitAssetPath;
        if (parts.length == 2 && parts[1] == 'cast') return hero.castAssetPath;
        if (parts.length == 3 && parts[1] == 'walk') {
          final int? frame = int.tryParse(parts[2]);
          if (frame == null || frame < 0 || frame > 3) return null;
          return hero.walkFramePath(frame);
        }
        return null;
      case 'boss':
        if (!_safeSlug.hasMatch(rest)) return null;
        final bool knownBoss =
            CafePlayableRoster.academicBosses.any((b) => b.id == rest);
        return knownBoss ? 'assets/cafe_v2/characters/$rest/idle-0.png' : null;
      case 'item':
        return _safeSlug.hasMatch(rest)
            ? 'assets/cafe_v2/items/$rest.png'
            : null;
      case 'badge':
        return _safeSlug.hasMatch(rest)
            ? 'assets/cafe_v2/badges/$rest.png'
            : null;
      case 'companion':
        return _safeFile.hasMatch(rest) ? 'assets/companions/$rest' : null;
      default:
        return null;
    }
  }

  /// Đánh dấu asset đang dùng cho [tag] để cuối phiên/lượt có thể dọn sạch.
  String? trackAsset({
    required String tag,
    required String assetIdOrPath,
  }) {
    final String? path = resolveAssetPath(assetIdOrPath);
    if (path == null) return null;
    _trackedByTag.putIfAbsent(tag, () => <String>{}).add(path);
    return path;
  }

  /// Trả về [AssetImage] tương ứng với `assetId` và ghi nhận vào [tag].
  ImageProvider<Object>? imageProvider(
    String assetIdOrPath, {
    required String tag,
  }) {
    final String? path = trackAsset(tag: tag, assetIdOrPath: assetIdOrPath);
    return path == null ? null : AssetImage(path);
  }

  int trackedCount(String tag) => _trackedByTag[tag]?.length ?? 0;

  Set<String> trackedPaths(String tag) =>
      Set<String>.unmodifiable(_trackedByTag[tag] ?? const <String>{});

  /// Dọn toàn bộ asset cache đã gán với [tag] sau khi kết thúc lượt chơi/phòng học.
  int cleanSessionCache({
    required String tag,
    bool trimDialogue = true,
    bool releaseLiveImages = false,
  }) {
    final Set<String>? paths = _trackedByTag.remove(tag);
    int evicted = 0;

    _enforceCacheBudget();
    if (paths != null) {
      for (final String path in paths) {
        _evictPath(path);
        evicted += 1;
      }
    }
    if (releaseLiveImages) {
      _clearLive();
    }
    if (trimDialogue) {
      CafeRealtimeDialogueService.instance.trimAfterTurn();
    }
    return evicted;
  }

  void _enforceCacheBudget() {
    if (_evictImageOverride != null) return;
    try {
      final ImageCache cache = PaintingBinding.instance.imageCache;
      if (cache.maximumSizeBytes > _maxImageCacheBytes) {
        cache.maximumSizeBytes = _maxImageCacheBytes;
      }
    } catch (_) {
      // Bỏ qua an toàn khi chạy unit test thuần Dart chưa bind WidgetsBinding.
    }
  }

  void _evictPath(String path) {
    if (_evictImageOverride != null) {
      _evictImageOverride(path);
      return;
    }
    try {
      PaintingBinding.instance.imageCache.evict(AssetImage(path));
    } catch (_) {
      // An toàn ở môi trường không có PaintingBinding.
    }
  }

  void _clearLive() {
    if (_clearLiveImagesOverride != null) {
      _clearLiveImagesOverride();
      return;
    }
    try {
      PaintingBinding.instance.imageCache.clearLiveImages();
    } catch (_) {
      // An toàn ở môi trường không có PaintingBinding.
    }
  }

  void clearForTest() => _trackedByTag.clear();
}
