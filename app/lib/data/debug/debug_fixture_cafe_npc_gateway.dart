import '../../domain/models/cafe_npc_models.dart';
import '../../domain/services/cafe_npc_gateway.dart';

/// Gateway offline/debug đầy đủ 14 NPC Quán Cafe MindClock (không chứa API key).
class DebugFixtureCafeNpcGateway implements CafeNpcGateway {
  const DebugFixtureCafeNpcGateway();

  static const List<CafeNpcProfile> catalog = <CafeNpcProfile>[
    CafeNpcProfile(
      npcId: 'minh-barista',
      name: 'Minh Barista',
      category: 'service',
      zone: 'barista_jukebox',
      speechRegister: "Thân thiện kiểu barista ('mình – bạn'), hỗ trợ chọn bàn học & nhạc.",
      signatureMotif: 'Coffee bell warm jazz seventh',
      defaultExpression: 'happy',
      defaultGesture: 'wave_hi',
    ),
    CafeNpcProfile(
      npcId: 'linh-ban-hoc',
      name: 'Linh Bạn Học',
      category: 'service',
      zone: 'open_group_tables',
      speechRegister: "Bạn cùng bàn ('tớ – cậu'), nhắc nhịp nghỉ 25p & kiểm tra công thức.",
      signatureMotif: 'Soft acoustic double tap chime',
      defaultExpression: 'happy',
      defaultGesture: 'nod',
    ),
    CafeNpcProfile(
      npcId: 'khoi-chuyen-sinh',
      name: 'Khôi Chuyển Sinh',
      category: 'service',
      zone: 'parallel_world_portal',
      speechRegister: "Điềm tĩnh ('bọn mình – đội bạn'), dẫn qua cổng Boss/PvP.",
      signatureMotif: 'Crystal portal arpeggio',
      defaultExpression: 'thinking',
      defaultGesture: 'point',
    ),
    CafeNpcProfile(
      npcId: 'bao-thach-thuc',
      name: 'Bảo Thách Thức',
      category: 'service',
      zone: 'boss_arena_pvp',
      speechRegister: "Trọng tài PvP công bằng ('tôi – các bạn'), giữ luật không bán sức mạnh.",
      signatureMotif: 'Crisp arena bell strike',
      defaultExpression: 'alert',
      defaultGesture: 'point',
    ),
    CafeNpcProfile(
      npcId: 'thay-kien-toan',
      name: 'Thầy Kiên Toán',
      category: 'subject_expert',
      subjectCode: 'TOAN',
      zone: 'math_corner',
      speechRegister: "Thân tình kiểu gia sư ('thầy – em'), bám sát biến thiên/xác suất.",
      signatureMotif: 'Warm woodblock triad',
      defaultExpression: 'thinking',
      defaultGesture: 'point',
    ),
    CafeNpcProfile(
      npcId: 'ong-hoa-ngu-van',
      name: 'Ông Hòa Hoài Cổ',
      category: 'subject_expert',
      subjectCode: 'NGU_VAN',
      zone: 'literature_window',
      speechRegister: "Từ tốn giàu hình ảnh ('ta – trò/con'), phân tích lớp nghĩa từng câu.",
      signatureMotif: 'Warm bamboo flute pluck',
      defaultExpression: 'happy',
      defaultGesture: 'nod',
    ),
    CafeNpcProfile(
      npcId: 'ms-vy-anh',
      name: 'Ms. Vy',
      category: 'subject_expert',
      subjectCode: 'TIENG_ANH',
      zone: 'english_corner',
      speechRegister: "Song ngữ Việt-Anh tự nhiên ('cô – bạn'), nhấn collocation & từ khóa đọc hiểu.",
      signatureMotif: 'Bright celesta two-note',
      defaultExpression: 'happy',
      defaultGesture: 'wave_hi',
    ),
    CafeNpcProfile(
      npcId: 'anh-hai-ly',
      name: 'Anh Hải',
      category: 'subject_expert',
      subjectCode: 'VAT_LY',
      zone: 'physics_bench',
      speechRegister: "Sảng khoái thực nghiệm ('anh – bạn'), bám hệ quy chiếu & bảo toàn.",
      signatureMotif: 'Harmonic sine Ping',
      defaultExpression: 'thinking',
      defaultGesture: 'point',
    ),
    CafeNpcProfile(
      npcId: 'chi-trang-hoa',
      name: 'Chị Trang',
      category: 'subject_expert',
      subjectCode: 'HOA_HOC',
      zone: 'chemistry_bench',
      speechRegister: "Tỉ mỉ chuẩn xác ('chị – em'), kiểm tra bảo toàn mol & electron.",
      signatureMotif: 'Glass beaker dual tap',
      defaultExpression: 'thinking',
      defaultGesture: 'nod',
    ),
    CafeNpcProfile(
      npcId: 'anh-nam-sinh',
      name: 'Anh Nam',
      category: 'subject_expert',
      subjectCode: 'SINH_HOC',
      zone: 'biology_plant',
      speechRegister: "Nhẹ nhàng hệ thống ('anh – bạn'), giải thích gen & chuỗi thức ăn.",
      signatureMotif: 'Leaf harp ripple',
      defaultExpression: 'happy',
      defaultGesture: 'nod',
    ),
    CafeNpcProfile(
      npcId: 'bac-minh-su',
      name: 'Bác Minh',
      category: 'subject_expert',
      subjectCode: 'LICH_SU',
      zone: 'history_archive',
      speechRegister: "Hào sảng mạch lạc ('bác – cháu/bạn'), đặt sự kiện vào bối cảnh.",
      signatureMotif: 'Deep bronze gong soft hit',
      defaultExpression: 'thinking',
      defaultGesture: 'nod',
    ),
    CafeNpcProfile(
      npcId: 'co-ha-dia',
      name: 'Cô Hà',
      category: 'subject_expert',
      subjectCode: 'DIA_LY',
      zone: 'atlas_corner',
      speechRegister: "Trực quan bản đồ ('cô – bạn'), đọc nhanh Atlat & biểu đồ.",
      signatureMotif: 'Compass bell fifth',
      defaultExpression: 'happy',
      defaultGesture: 'point',
    ),
    CafeNpcProfile(
      npcId: 'anh-khoa-it',
      name: 'Anh Khoa IT',
      category: 'subject_expert',
      subjectCode: 'TIN_HOC',
      zone: 'tech_corner',
      speechRegister: "Nhanh nhạy thực tế ('anh – bạn'), check điều kiện biên & trace thuật toán.",
      signatureMotif: 'Chiptune pulse coin bell',
      defaultExpression: 'alert',
      defaultGesture: 'type_fast',
    ),
    CafeNpcProfile(
      npcId: 'coach-an-dgnl',
      name: 'Coach An',
      category: 'subject_expert',
      subjectCode: 'DGNL',
      zone: 'dgnl_corner',
      speechRegister: "Chiến lược ĐGNL ('coach – bạn'), giữ nhịp giải đề và phân tích bẫy logic.",
      signatureMotif: 'Clean marimba chord',
      defaultExpression: 'thinking',
      defaultGesture: 'point',
    ),
  ];

  static CafeNpcProfile findById(String npcId) {
    for (final CafeNpcProfile npc in catalog) {
      if (npc.npcId == npcId) return npc;
    }
    return catalog.first;
  }

  @override
  Future<List<CafeNpcProfile>> listNpcs() async => catalog;

  @override
  Future<CafeNpcAskResult> askNpc({
    required String npcId,
    required String questionText,
    String? gradeLevel,
    List<CafeNpcTurn> recentTurns = const <CafeNpcTurn>[],
    String? imageBase64,
  }) async {
    final CafeNpcProfile npc = findById(npcId);
    final String gradeLabel =
        (gradeLevel == null || gradeLevel.trim().isEmpty) ? 'THPT' : gradeLevel;
    final String cleanQ = questionText.trim();

    final String reply = switch (npc.npcId) {
      'minh-barista' =>
        'Mình đang giữ bàn cho bạn đây! Hỏi nhanh "$cleanQ" thì chọn bàn Solo 25p rồi nhấp nhẹ một ly nhé.',
      'linh-ban-hoc' =>
        'Tớ đọc kỹ phần "$cleanQ" rồi nè: cậu tách 1 ví dụ cụ thể ra nháp 3 phút trước khi chốt đáp án nha.',
      'khoi-chuyen-sinh' =>
        'Bọn mình sẵn sàng mở Cổng Song Song! Bạn kiểm tra lại bước mấu chốt của "$cleanQ" rồi sang sân Boss thử sức nhé.',
      'bao-thach-thuc' =>
        'Trọng tài xác nhận: trước khi vào PvP với câu "$cleanQ", hai bên giải độc lập theo đúng rubric $gradeLabel.',
      'ong-hoa-ngu-van' =>
        'Ta nghe trò hỏi về "$cleanQ". Trò thử đọc chậm lại hình ảnh trung tâm và giọng điệu tác giả ở đoạn ấy xem.',
      'anh-khoa-it' =>
        'Case "$cleanQ" ($gradeLabel) này anh khuyên bạn check điều kiện biên và trace từng bước input/output trước nhé.',
      'ms-vy-anh' =>
        'Cô đọc câu hỏi rồi nè: trong "$cleanQ", bạn tìm từ khóa nối nghĩa (however/because) trước khi loại đáp án nhiễu nha.',
      _ =>
        'Về câu "$cleanQ" ($gradeLabel), bạn xác định đại lượng/dữ kiện đã cho trước rồi viết bước biến đổi đầu tiên ra nhé.',
    };

    return CafeNpcAskResult(
      npcId: npc.npcId,
      npcName: npc.name,
      subjectCode: npc.subjectCode,
      replyTextVi: reply,
      vietsubLines: wrapPixelVietsubLines(reply),
      followUpHintVi:
          'Bạn có thể nói tiếp bước giải vừa thử để ${npc.name} gợi ý bước kế tiếp.',
      expression: npc.defaultExpression,
      gesture: npc.defaultGesture,
      voiceProfile: npc.voiceProfile,
      signatureChime: npc.signatureChime,
      modelVersion: 'offline-persona-fallback',
      isFallback: true,
    );
  }
}
