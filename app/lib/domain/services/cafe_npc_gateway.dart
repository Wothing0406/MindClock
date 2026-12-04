import '../models/cafe_npc_models.dart';

/// Hợp đồng gọi AI NPC Quán Cafe qua backend MindClock (không chứa API key ở client).
abstract interface class CafeNpcGateway {
  Future<List<CafeNpcProfile>> listNpcs();

  Future<CafeNpcAskResult> askNpc({
    required String npcId,
    required String questionText,
    String? gradeLevel,
    List<CafeNpcTurn> recentTurns = const <CafeNpcTurn>[],
    String? imageBase64,
  });
}

/// Hợp đồng mở rộng hỏi đáp NPC theo môn học đang ôn của học sinh.
abstract interface class CafeSubjectAskGateway implements CafeNpcGateway {
  Future<CafeNpcAskResult> askNpcWithSubject({
    required String npcId,
    required String questionText,
    String? gradeLevel,
    String? subjectCode,
    List<CafeNpcTurn> recentTurns = const <CafeNpcTurn>[],
    String? imageBase64,
    CafePlayerPersonaContext? playerContext,
  });
}

/// Hợp đồng mở rộng sinh/cache sẵn pool lời thoại ngắn cho từng kịch bản Quán Cafe.
abstract interface class CafeDynamicLineGateway implements CafeNpcGateway {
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
  });
}
