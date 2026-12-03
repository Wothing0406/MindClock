import '../../domain/models/cafe_npc_models.dart';
import '../../domain/models/personal_flow_models.dart';
import '../../domain/services/cafe_npc_gateway.dart';
import '../debug/debug_fixture_cafe_npc_gateway.dart';
import '../services/personal_api_client.dart';

/// Gateway gọi backend `/v1/cafe/npcs` và `/v1/cafe/npc/ask` (Gemini ở server).
///
/// Khi mất mạng hoặc API trả lỗi/chưa đăng nhập, tự fallback về đối thoại theo vai NPC
/// để cảnh Quán Cafe không bị treo.
class RemoteCafeNpcGateway implements CafeNpcGateway {
  RemoteCafeNpcGateway({
    required PersonalApiClient apiClient,
    DebugFixtureCafeNpcGateway fallback = const DebugFixtureCafeNpcGateway(),
  })  : _apiClient = apiClient,
        _fallback = fallback;

  final PersonalApiClient _apiClient;
  final DebugFixtureCafeNpcGateway _fallback;
  int _counter = 0;

  @override
  Future<List<CafeNpcProfile>> listNpcs() async {
    try {
      final Map<String, dynamic> raw = await _apiClient.getJson('/cafe/npcs');
      final List<dynamic> items =
          (raw['npcs'] as List<dynamic>?) ?? const <dynamic>[];
      final List<CafeNpcProfile> parsed = items
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> item) =>
              CafeNpcProfile.fromJson(item.cast<String, dynamic>()))
          .toList();
      if (parsed.isNotEmpty) return parsed;
    } on PersonalApiException {
      // Fallback sang catalog local khi offline hoặc chưa cấu hình server.
    } catch (_) {
      // Không treo màn hình Cafe.
    }
    return _fallback.listNpcs();
  }

  @override
  Future<CafeNpcAskResult> askNpc({
    required String npcId,
    required String questionText,
    String? gradeLevel,
    List<CafeNpcTurn> recentTurns = const <CafeNpcTurn>[],
    String? imageBase64,
  }) async {
    final String idemp =
        'cafe-npc-$npcId-${DateTime.now().microsecondsSinceEpoch}-${_counter++}';
    final Map<String, dynamic> body = <String, dynamic>{
      'npcId': npcId,
      'questionText': questionText.trim(),
      if (gradeLevel != null && gradeLevel.trim().isNotEmpty)
        'gradeLevel': gradeLevel.trim(),
      if (recentTurns.isNotEmpty)
        'recentTurns': recentTurns
            .take(6)
            .map((CafeNpcTurn t) => t.toJson())
            .toList(),
      if (imageBase64 != null && imageBase64.isNotEmpty)
        'imageBase64': imageBase64,
    };
    try {
      final Map<String, dynamic> json = await _apiClient.postJson(
        '/cafe/npc/ask',
        body: body,
        idempotencyKey: idemp,
        timeout: const Duration(seconds: 20),
      );
      return CafeNpcAskResult.fromJson(json);
    } on PersonalApiException {
      return _fallback.askNpc(
        npcId: npcId,
        questionText: questionText,
        gradeLevel: gradeLevel,
        recentTurns: recentTurns,
        imageBase64: imageBase64,
      );
    } catch (_) {
      return _fallback.askNpc(
        npcId: npcId,
        questionText: questionText,
        gradeLevel: gradeLevel,
        recentTurns: recentTurns,
        imageBase64: imageBase64,
      );
    }
  }
}
