import '../../domain/models/cafe_npc_models.dart';
import '../../domain/models/personal_flow_models.dart';
import '../../domain/services/cafe_npc_gateway.dart';
import '../debug/debug_fixture_cafe_npc_gateway.dart';
import '../services/personal_api_client.dart';

/// Gateway gọi backend `/v1/cafe/npcs` và `/v1/cafe/npc/ask` (Gemini ở server).
///
/// Khi mất mạng hoặc API trả lỗi/chưa đăng nhập, tự fallback về đối thoại theo vai NPC
/// để cảnh Quán Cafe không bị treo.
class RemoteCafeNpcGateway
    implements CafeNpcGateway, CafeDynamicLineGateway, CafeSubjectAskGateway {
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
  Future<CafeNpcAskResult> askNpcWithSubject({
    required String npcId,
    required String questionText,
    String? gradeLevel,
    String? subjectCode,
    List<CafeNpcTurn> recentTurns = const <CafeNpcTurn>[],
    String? imageBase64,
    CafePlayerPersonaContext? playerContext,
  }) async {
    return _askNpcInternal(
      npcId: npcId,
      questionText: questionText,
      gradeLevel: gradeLevel,
      subjectCode: subjectCode,
      recentTurns: recentTurns,
      imageBase64: imageBase64,
      playerContext: playerContext,
    );
  }

  @override
  Future<CafeNpcAskResult> askNpc({
    required String npcId,
    required String questionText,
    String? gradeLevel,
    List<CafeNpcTurn> recentTurns = const <CafeNpcTurn>[],
    String? imageBase64,
    CafePlayerPersonaContext? playerContext,
  }) =>
      _askNpcInternal(
        npcId: npcId,
        questionText: questionText,
        gradeLevel: gradeLevel,
        recentTurns: recentTurns,
        imageBase64: imageBase64,
        playerContext: playerContext,
      );

  Future<CafeNpcAskResult> _askNpcInternal({
    required String npcId,
    required String questionText,
    String? gradeLevel,
    String? subjectCode,
    List<CafeNpcTurn> recentTurns = const <CafeNpcTurn>[],
    String? imageBase64,
    CafePlayerPersonaContext? playerContext,
  }) async {
    final String idemp =
        'cafe-npc-$npcId-${DateTime.now().microsecondsSinceEpoch}-${_counter++}';
    final Map<String, dynamic> body = <String, dynamic>{
      'npcId': npcId,
      'questionText': questionText.trim(),
      'includeAudio': true,
      if (gradeLevel != null && gradeLevel.trim().isNotEmpty)
        'gradeLevel': gradeLevel.trim(),
      if (subjectCode != null && subjectCode.trim().isNotEmpty)
        'subjectCode': subjectCode.trim().toUpperCase(),
      if (recentTurns.isNotEmpty)
        'recentTurns': recentTurns
            .take(6)
            .map((CafeNpcTurn t) => t.toJson())
            .toList(),
      if (imageBase64 != null && imageBase64.isNotEmpty)
        'imageBase64': imageBase64,
      if (playerContext != null) 'playerContext': playerContext.toJson(),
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
      return _fallback.askNpcWithSubject(
        npcId: npcId,
        questionText: questionText,
        gradeLevel: gradeLevel,
        subjectCode: subjectCode,
        recentTurns: recentTurns,
        imageBase64: imageBase64,
        playerContext: playerContext,
      );
    } catch (_) {
      return _fallback.askNpcWithSubject(
        npcId: npcId,
        questionText: questionText,
        gradeLevel: gradeLevel,
        subjectCode: subjectCode,
        recentTurns: recentTurns,
        imageBase64: imageBase64,
        playerContext: playerContext,
      );
    }
  }

  @override
  Future<Map<String, List<String>>> fetchDynamicLines({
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
    final Map<String, dynamic> body = <String, dynamic>{
      'npcId': npcId,
      if (gradeLevel != null && gradeLevel.trim().isNotEmpty)
        'gradeLevel': gradeLevel.trim(),
      if (subjectCode != null && subjectCode.trim().isNotEmpty)
        'subjectCode': subjectCode.trim(),
      if (scenarios.isNotEmpty) 'scenarios': scenarios,
    };
    final String idemp =
        'cafe-dyn-$npcId-${DateTime.now().microsecondsSinceEpoch}-${_counter++}';
    try {
      final Map<String, dynamic> json = await _apiClient.postJson(
        '/cafe/npc/dynamic-lines',
        body: body,
        idempotencyKey: idemp,
        timeout: const Duration(seconds: 12),
      );
      final dynamic rawMap = json['linesByScenario'];
      if (rawMap is Map<dynamic, dynamic>) {
        final Map<String, List<String>> parsed = <String, List<String>>{};
        rawMap.forEach((dynamic k, dynamic v) {
          if (k is String && v is List<dynamic>) {
            final List<String> clean = v
                .map((dynamic e) => e.toString().trim())
                .where((String e) => e.isNotEmpty)
                .toList();
            if (clean.isNotEmpty) {
              parsed[k] = clean;
            }
          }
        });
        if (parsed.isNotEmpty) return parsed;
      }
    } on PersonalApiException {
      // Fallback pool offline khi chưa đăng nhập hoặc mất mạng.
    } catch (_) {
      // Không treo màn hình Quán Cafe.
    }
    return _fallback.fetchDynamicLines(
      npcId: npcId,
      gradeLevel: gradeLevel,
      subjectCode: subjectCode,
      scenarios: scenarios,
    );
  }
}
