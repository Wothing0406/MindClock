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
