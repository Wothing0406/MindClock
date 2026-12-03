import 'dart:async';

import '../models/cafe_npc_models.dart';
import 'cafe_npc_gateway.dart';

/// Dịch vụ tạo cảm giác realtime 0ms cho lời thoại NPC Quán Cafe:
/// 1) Layer A: trả lời ngay dòng suy nghĩ chuẩn vai (`buildInstantPendingLine`) khi đợi AI.
/// 2) Layer B: pre-warm pool thoại AI từ `/v1/cafe/npc/dynamic-lines` vào cache RAM và xoay vòng
///    không trùng câu liền kề cho mọi màn Quán Cafe (chào quán, 60%, 5p nghỉ, Quỹ Trà Sữa).
class CafeRealtimeDialogueService {
  CafeRealtimeDialogueService._();

  static final CafeRealtimeDialogueService instance =
      CafeRealtimeDialogueService._();

  final Map<String, List<String>> _pool = <String, List<String>>{};
  final Map<String, int> _cursor = <String, int>{};
  final Set<String> _warmedKeys = <String>{};
  final Set<String> _inflightKeys = <String>{};

  static String _cacheKey({
    required String npcId,
    String? subjectCode,
    String? gradeLevel,
    required String scenario,
  }) {
    final String subj = (subjectCode ?? 'ALL').trim().toUpperCase();
    final String grade = (gradeLevel ?? 'THPT').trim();
    return '$npcId|$subj|$grade|$scenario';
  }

  /// Cắt gọn cache thoại AI sau mỗi lượt chơi/phòng học để tránh phình RAM.
  int trimAfterTurn({int maxEntries = 24}) {
    final int safeCap = maxEntries < 0 ? 0 : maxEntries;
    if (_pool.length <= safeCap) return 0;
    int removed = 0;
    final List<String> keys = _pool.keys.toList(growable: false);
    for (int i = 0; i < keys.length - safeCap; i++) {
      final String k = keys[i];
      _pool.remove(k);
      _cursor.remove(k);
      removed += 1;
    }
    if (_warmedKeys.length > safeCap) {
      _warmedKeys.clear();
    }
    return removed;
  }

  /// Xóa cache trong RAM (dùng cho unit/widget test).
  void clearCacheForTest() {
    _pool.clear();
    _cursor.clear();
    _warmedKeys.clear();
    _inflightKeys.clear();
  }

  /// Lớp A (0ms): Tạo câu "đang suy nghĩ / mở vở" đúng vai NPC để hiển thị chữ chạy ngay lúc chờ Gemini.
  List<String> buildInstantPendingLine({
    required CafeNpcProfile npc,
    String? subjectCode,
    bool hasImage = false,
  }) {
    final String subj = (subjectCode ?? npc.subjectCode ?? '').trim();
    final String text = switch (npc.npcId) {
      'minh-barista' => hasImage
          ? 'Để mình ngó qua ảnh đề bên quầy một xíu nha...'
          : 'Mình đang pha nhanh gợi ý cho bàn bạn đây...',
      'linh-ban-hoc' => hasImage
          ? 'Khoan tớ zoom ảnh bài tập này chút xíu nhé!'
          : 'Đợi tớ 1 nhịp mở vở nháp xem cùng cậu nha!',
      'thay-kien-toan' => hasImage
          ? 'Thầy đang đọc đề trong ảnh em vừa gửi...'
          : 'Thầy đang rà nhanh biến thiên và điều kiện bài này...',
      'ong-hoa-ngu-van' => hasImage
          ? 'Ta đang ngắm kỹ từng chữ trong trang giấy trò gửi...'
          : 'Chờ ta lắng lại một nhịp tìm mạch cảm xúc bài...',
      'ms-vy-anh' => hasImage
          ? 'Chị đang scan ảnh đề tìm keyword chia thì nè...'
          : 'Wait a sec, chị đang check nhanh cấu trúc câu cho em...',
      'anh-khoa-it' => hasImage
          ? 'Anh đang trace luồng code từ ảnh màn hình bạn gửi...'
          : 'Đợi anh 1 nhịp trace độ phức tạp và test biên nhé...',
      'anh-hai-ly' =>
        'Anh đang vẽ nhanh giản đồ lực${subj.isNotEmpty ? " $subj" : ""} cho bạn nè...',
      'chi-trang-hoa' =>
        'Chị đang cân nhanh số mol và bảo toàn e giúp em...',
      'co-mai-sinh' =>
        'Cô đang đối chiếu sơ đồ gen/quần thể giúp em...',
      'bac-thanh-su' =>
        'Bác đang rà lại mốc sự kiện lịch sử chuẩn xác nhất...',
      'co-ha-dia' =>
        'Cô đang soi lại Atlat và biểu đồ số liệu cho em...',
      _ => hasImage
          ? '${npc.name} đang xem ảnh đề của bạn...'
          : '${npc.name} đang chuẩn bị gợi ý bước 1...',
    };
    return wrapPixelVietsubLines(text);
  }

  /// Nạp nền pool lời thoại từ backend/gateway (bỏ qua nếu đã có cache hoặc đang tải).
  Future<void> prewarmScenarios({
    required CafeNpcGateway gateway,
    required String npcId,
    String? gradeLevel,
    String? subjectCode,
    List<String> scenarios = const <String>[
      'cafe_greeting',
      'deep60_pass',
      'deep60_fail',
      'break5m_ask',
      'break5m_nag',
      'milk_tea_hero',
    ],
  }) async {
    if (gateway is! CafeDynamicLineGateway) return;
    final CafeDynamicLineGateway dynamicGateway = gateway;
    final String subj = (subjectCode ?? 'ALL').trim().toUpperCase();
    final String grade = (gradeLevel ?? 'THPT').trim();
    final String flightKey = '$npcId|$subj|$grade';
    final bool allCached = scenarios.every(
      (String s) => (_pool[_cacheKey(
                npcId: npcId,
                subjectCode: subj,
                gradeLevel: grade,
                scenario: s,
              )] ??
              const <String>[])
          .isNotEmpty,
    );
    if (allCached ||
        _warmedKeys.contains(flightKey) ||
        _inflightKeys.contains(flightKey)) {
      return;
    }

    _inflightKeys.add(flightKey);
    try {
      final Map<String, List<String>> fetched =
          await dynamicGateway.fetchDynamicLines(
        npcId: npcId,
        gradeLevel: grade,
        subjectCode: subjectCode,
        scenarios: scenarios,
      );
      if (fetched.isNotEmpty) {
        _warmedKeys.add(flightKey);
      }
      fetched.forEach((String scenario, List<String> lines) {
        final List<String> clean = lines
            .map((String e) => e.trim())
            .where((String e) => e.isNotEmpty)
            .toList();
        if (clean.isNotEmpty) {
          _pool[_cacheKey(
            npcId: npcId,
            subjectCode: subj,
            gradeLevel: grade,
            scenario: scenario,
          )] = clean;
        }
      });
    } catch (_) {
      // Im lặng giữ offline pool sẵn có.
    } finally {
      _inflightKeys.remove(flightKey);
    }
  }

  /// Lấy lời thoại 2 dòng <= 44 ký tự xoay vòng mượt, tránh lặp câu vừa hiển thị.
  List<String> nextDynamicLines({
    required String npcId,
    required String scenario,
    String? subjectCode,
    String? gradeLevel,
    String? subjectNameVi,
  }) {
    final String subj = (subjectCode ?? 'ALL').trim().toUpperCase();
    final String grade = (gradeLevel ?? 'THPT').trim();
    final String key = _cacheKey(
      npcId: npcId,
      subjectCode: subj,
      gradeLevel: grade,
      scenario: scenario,
    );

    List<String> candidates = _pool[key] ?? const <String>[];
    if (candidates.isEmpty) {
      candidates = _offlineVariantsFor(
        npcId: npcId,
        scenario: scenario,
        subjectNameVi: subjectNameVi ?? subj,
        gradeLevel: grade,
      );
    }
    final int nextIdx = _cursor[key] ?? 0;
    _cursor[key] = (nextIdx + 1) % candidates.length;
    final String picked = candidates[nextIdx % candidates.length];
    return wrapPixelVietsubLines(picked);
  }

  static List<String> _offlineVariantsFor({
    required String npcId,
    required String scenario,
    required String subjectNameVi,
    required String gradeLevel,
  }) {
    switch (scenario) {
      case 'deep60_pass':
        return <String>[
          'Chắc tay đấy! +15 Xu Cafe. Tờ đề $subjectNameVi qua ải sạch sẽ.',
          'Chuẩn bài luôn! Nhận nóng +15 Xu Cafe sau phiên $gradeLevel.',
          'Gọn gàng vượt 60%! Quán cộng +15 Xu và mở khóa bàn mới.',
        ];
      case 'deep60_fail':
        return <String>[
          'Hụt 60% rồi... Mời 5 Xu ly Bạc Xỉu hoặc giải gỡ 1 câu?',
          'Thiếu xíu nữa thôi! Khao 5 Xu Bạc Xỉu hay thử 1 câu gỡ?',
          'Chưa qua mốc 60%, bạn muốn gỡ 1 câu hay mời Barista 5 Xu?',
        ];
      case 'break5m_ask':
        return <String>[
          'Cậu ơi cứu 1 câu $subjectNameVi 30s! Không giúp là hỏi tới hết nghỉ đó!',
          'Nghỉ 5p rồi! Giải hộ tớ 1 câu $gradeLevel nhận +5 Xu uống nước nhé?',
          'Khoan lướt điện thoại! Giúp tớ 1 câu $subjectNameVi nhanh gọn nè!',
        ];
      case 'break5m_nag':
        return const <String>[
          'Ơ kìa, sao đáp án B nghe cứ sai sai sao á...',
          '3 Xu thôi mà, bánh sừng bò ngoài quầy sắp nguội rồi kìa!',
          'Tớ vẫn đang nhìn tờ nháp của cậu đó nha...',
        ];
      case 'milk_tea_hero':
        return const <String>[
          'Gánh cực gắt! Quỹ bàn bảo toàn, quán khao thêm +6 Xu!',
          '1 pha giải cứu đỉnh chóp! Cả bàn giữ nguyên Quỹ Trà Sữa +6 Xu!',
          'Cảm ơn đồng đội gánh team! Quán tặng nóng +6 Xu vào ví!',
        ];
      case 'cafe_greeting':
      default:
        return <String>[
          'Chào bạn! Sẵn sàng mở bàn $subjectNameVi ($gradeLevel) chưa?',
          'Hôm nay ngồi bàn Solo 45p hay ghép Quỹ Trà Sữa cùng bạn?',
          'Cần $npcId soi bước giải hay ôn nhanh công thức nào không?',
        ];
    }
  }
}
