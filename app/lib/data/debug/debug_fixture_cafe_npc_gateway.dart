import '../../domain/models/cafe_npc_models.dart';
import '../../domain/services/cafe_npc_gateway.dart';

/// Gateway offline/debug đầy đủ 14 NPC Quán Cafe MindClock (không chứa API key).
class DebugFixtureCafeNpcGateway
    implements CafeNpcGateway, CafeDynamicLineGateway, CafeSubjectAskGateway {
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
      speechRegister: "Trẻ trung song ngữ Anh–Việt ('chị – em'), soi time markers, chia thì & word form.",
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

  static String _inferIntent(String q) {
    final String lower = q.toLowerCase();
    if (lower.contains('kiểm tra') ||
        lower.contains('kiem tra') ||
        lower.contains('đúng chưa') ||
        lower.contains('dung chua') ||
        lower.contains('sai') ||
        lower.contains('đáp án') ||
        lower.contains('dap an')) {
      return 'check';
    }
    if (lower.contains('mẹo') ||
        lower.contains('meo') ||
        lower.contains('công thức') ||
        lower.contains('cong thuc') ||
        lower.contains('tóm tắt') ||
        lower.contains('tom tat')) {
      return 'formula';
    }
    return 'step';
  }

  static String _archetypeForNpc(String npcId) {
    return switch (npcId) {
      'bao-thach-thuc' || 'anh-hai-ly' || 'anh-khoa-it' => 'GRUFF_WARMHEART',
      'khoi-chuyen-sinh' ||
      'ong-hoa-ngu-van' ||
      'bac-minh-su' ||
      'anh-nam-sinh' ||
      'co-ha-dia' =>
        'CALM_SCHOLAR',
      'thay-kien-toan' || 'coach-an-dgnl' => 'STRICT_MASTER',
      _ => 'CHEERFUL_ENTHUSIAST',
    };
  }

  static String _contextualLead(String arch, CafePlayerPersonaContext? ctx) {
    if (ctx == null) return '';
    if (ctx.justDefeatedBossLevel >= 1 || ctx.lastBattleResult == 'victory') {
      return switch (arch) {
        'GRUFF_WARMHEART' =>
          'Hừ, hạ được Boss Cấp ${ctx.justDefeatedBossLevel} là cũng ra dáng cao thủ đấy! ',
        'CALM_SCHOLAR' =>
          'Một chiến thắng Cấp ${ctx.justDefeatedBossLevel} rất điềm tĩnh và sâu sắc. ',
        'STRICT_MASTER' =>
          'Khá lắm! Đánh bại Boss Cấp ${ctx.justDefeatedBossLevel} chứng tỏ em rèn luyện rất nghiêm túc. ',
        _ =>
          'Đỉnh quá bạn ơi! Vừa hạ Boss Cấp ${ctx.justDefeatedBossLevel} xong mình khao trà đào ăn mừng nha! ',
      };
    }
    if (ctx.consecutiveWrong >= 2) {
      return switch (arch) {
        'GRUFF_WARMHEART' =>
          'Hừ, hấp tấp sai liền ${ctx.consecutiveWrong} câu thấy chưa?! Thôi kéo ghế lại đây tôi chỉ tận tay cho! ',
        'CALM_SCHOLAR' =>
          'Chệch nhịp ${ctx.consecutiveWrong} câu liền là tấm gương chỉ chỗ cần bồi đắp gốc. ',
        'STRICT_MASTER' =>
          'Dừng bút lại! Sai ${ctx.consecutiveWrong} câu liền là do chưa khóa chặt điều kiện gốc. ',
        _ =>
          'Khoan buồn nha! Vấp ${ctx.consecutiveWrong} câu chỉ là cần hít sâu 1 nhịp gỡ từng bước thôi! ',
      };
    }
    if (ctx.daysInactive >= 3) {
      return switch (arch) {
        'GRUFF_WARMHEART' =>
          'Chậc, lặn mất ${ctx.daysInactive} ngày mới thấy mặt! Cà phê ấm pha sẵn rồi, khởi động lại đi! ',
        'CALM_SCHOLAR' =>
          'Sau ${ctx.daysInactive} ngày tạm nghỉ, chỉ cần khơi nhẹ 1 bài là mạch nhớ tự chảy lại. ',
        'STRICT_MASTER' =>
          'Vắng mặt ${ctx.daysInactive} ngày làm phản xạ chùng xuống, nhưng biết quay lại hôm nay là đáng quý. ',
        _ =>
          'Mừng bạn quay lại quán sau ${ctx.daysInactive} ngày! Ghế quen vẫn chờ bạn nè! ',
      };
    }
    final int s = ctx.winStreak > ctx.studyStreakDays
        ? ctx.winStreak
        : ctx.studyStreakDays;
    if (s >= 3) {
      return switch (arch) {
        'GRUFF_WARMHEART' =>
          'Thắng thông $s lượt rồi nhưng cấm chủ quan trước bẫy đơn vị nhé! ',
        'CALM_SCHOLAR' =>
          'Chuỗi $s nhịp chính xác liên tiếp cho thấy tư duy hệ thống rất vững. ',
        'STRICT_MASTER' =>
          'Giữ vững mạch $s lượt chuẩn xác là tốt, càng thắng dài càng phải chắc tay. ',
        _ => 'Chuỗi thắng $s lượt cháy rực rỡ luôn bạn ơi! ',
      };
    }
    return '';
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
    final CafeNpcAskResult base = await askNpc(
      npcId: npcId,
      questionText: questionText,
      gradeLevel: gradeLevel,
      recentTurns: recentTurns,
      imageBase64: imageBase64,
      playerContext: playerContext,
    );
    final String? cleanSubj = subjectCode?.trim().toUpperCase();
    if (cleanSubj == null || cleanSubj.isEmpty) return base;
    return CafeNpcAskResult(
      npcId: base.npcId,
      npcName: base.npcName,
      subjectCode: cleanSubj,
      replyTextVi: base.replyTextVi,
      vietsubLines: base.vietsubLines,
      followUpHintVi: base.followUpHintVi,
      expression: base.expression,
      gesture: base.gesture,
      personaArchetype: base.personaArchetype,
      personaArchetypeLabelVi: base.personaArchetypeLabelVi,
      contextState: base.contextState,
      voiceProfile: base.voiceProfile,
      signatureChime: base.signatureChime,
      modelVersion: base.modelVersion,
      isFallback: base.isFallback,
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
  }) async {
    final CafeNpcProfile npc = findById(npcId);
    final String arch = _archetypeForNpc(npc.npcId);
    final String lead = _contextualLead(arch, playerContext);
    final String gradeLabel =
        (gradeLevel == null || gradeLevel.trim().isEmpty) ? 'THPT' : gradeLevel;
    final String cleanQ = questionText.trim();
    final String intent = _inferIntent(cleanQ);
    final String photoNote =
        '${imageBase64 != null && imageBase64.trim().isNotEmpty ? '[Đã nhận ảnh đề] ' : ''}$lead';

    final String reply = switch (npc.npcId) {
      'minh-barista' =>
        '${photoNote}Mình giữ bàn sẵn cho bạn rồi! Về "$cleanQ", bạn chọn bàn Solo 25p hoặc mở Bảng Nhiệm Vụ để giữ nhịp nhé.',
      'linh-ban-hoc' => intent == 'formula'
          ? '${photoNote}Tớ ghi chú 1 ý cốt lõi cho "$cleanQ" nha: cậu viết tóm tắt 3 dòng công thức ra giấy nháp trước rồi đối chiếu!'
          : '${photoNote}Tớ đọc phần "$cleanQ" rồi nè: cậu tách thử 1 ví dụ $gradeLabel nhỏ ra làm nháp 3 phút trước khi chốt đáp án nha.',
      'khoi-chuyen-sinh' =>
        '${photoNote}Bọn mình đã lên đèn Cổng Song Song! Đội bạn chốt xong bước mấu chốt của "$cleanQ" là sang Sân Boss chiến được ngay.',
      'bao-thach-thuc' =>
        '${photoNote}Trọng tài xác nhận: với "$cleanQ" ($gradeLabel), hai bạn giải độc lập đúng rubric rồi mới mở thẻ bài công bằng nhé.',
      'thay-kien-toan' => switch (intent) {
          'check' =>
            '${photoNote}Với Toán $gradeLabel, trước khi chốt "$cleanQ", em kiểm tra lại tập xác định/điều kiện biên và dấu đạo hàm trên từng khoảng nhé.',
          'formula' =>
            '${photoNote}Thầy nhắc em 2 chốt gốc cho "$cleanQ" ($gradeLabel): đặt điều kiện trước rồi viết công thức tổng quát ra đầu giấy nháp.',
          _ =>
            '${photoNote}Thầy tách bước 1 câu "$cleanQ" ($gradeLabel): em đặt điều kiện xác định rồi biến đổi vế phức tạp về 1 ẩn chung nhé.',
        },
      'ong-hoa-ngu-van' => switch (intent) {
          'check' =>
            '${photoNote}Ta đọc qua phần "$cleanQ" ($gradeLabel) rồi: trò xem lại xem luận điểm đã bám sát câu chữ trong ngữ liệu gốc hay mới suy diễn.',
          'formula' =>
            '${photoNote}Ta dặn trò phép nhớ bài $gradeLabel: mỗi khổ thơ hay trang văn chỉ cần neo 1 hình ảnh đắt giá và 1 biện pháp tu từ chủ chốt.',
          _ =>
            '${photoNote}Ta nghe trò hỏi về "$cleanQ" ($gradeLabel). Con thử gạch chân từ khóa nghệ thuật trong văn bản gốc trước khi triển khai ý nhé.',
        },
      'ms-vy-anh' => switch (intent) {
          'check' =>
            '${photoNote}Chị check câu "$cleanQ" ($gradeLabel) giúp em nè: em rà lại hòa hợp chủ-vị (S-V agreement) và thì theo time marker cuối câu nhé!',
          'formula' =>
            '${photoNote}Mẹo 10 giây của chị cho $gradeLabel: nhìn trước-sau chỗ trống xem cần Noun/Adj/Adv (word form), rồi mới check collocation!',
          _ =>
            '${photoNote}Step by step nha em! Với "$cleanQ" ($gradeLabel), chị gợi ý em gạch chân time marker và từ nối nghĩa (however/although) trước.',
        },
      'anh-hai-ly' => switch (intent) {
          'check' =>
            '${photoNote}Khoan chốt đáp án em ơi! Với "$cleanQ" ($gradeLabel), em check lại xem khối lượng/tần số góc/điện dung đã đổi về chuẩn SI (kg, m, s, F) chưa?',
          'formula' =>
            '${photoNote}Kinh nghiệm Vật lí $gradeLabel của anh: vẽ nhanh vector/sơ đồ lực rồi phân biệt giá trị cực đại (A, I0) với tức thời (x, i) là không nhầm.',
          _ =>
            '${photoNote}Với bài "$cleanQ" ($gradeLabel), anh gợi ý em đổi hết dữ kiện về hệ SI rồi chọn định luật bảo toàn hoặc hệ trục gắn vào vật trước.',
        },
      'chi-trang-hoa' => switch (intent) {
          'check' =>
            '${photoNote}Chị soát lại câu "$cleanQ" ($gradeLabel) nha: em kiểm tra hệ số cân bằng phương trình và tổng số mol e nhường - nhận đã khớp chưa?',
          'formula' =>
            '${photoNote}Mẹo Hóa $gradeLabel của chị: 80% bài tính nhanh sẽ ra ngay khi đặt Bảo toàn electron kết hợp Bảo toàn khối lượng (m_trước = m_sau).',
          _ =>
            '${photoNote}Chị hướng dẫn bước 1 cho "$cleanQ" ($gradeLabel): viết gọn sơ đồ chất đầu -> sản phẩm và tính ngay số mol các chất đề cho nhé.',
        },
      'anh-nam-sinh' =>
        '${photoNote}Anh gợi ý nhẹ cho "$cleanQ" ($gradeLabel): em tách riêng từng cặp tính trạng/cơ chế (phiên mã hay dịch mã) rồi mới nhân xác suất nhé.',
      'bac-minh-su' =>
        '${photoNote}Bác gợi mở cho "$cleanQ" ($gradeLabel): cháu xếp sự kiện đúng trục Nguyên nhân -> Bước ngoặt -> Ý nghĩa lịch sử sẽ thấy mạch ngay.',
      'co-ha-dia' =>
        '${photoNote}Cô nhắc nhỏ cho "$cleanQ" ($gradeLabel): em nhìn kỹ đơn vị trên trục tung trước; tốc độ tăng trưởng vẽ Đường, cơ cấu ít năm vẽ Tròn!',
      'anh-khoa-it' => switch (intent) {
          'check' =>
            '${photoNote}Anh debug hộ phần "$cleanQ" ($gradeLabel): bạn test lại các edge case N=0, N=1 hoặc vòng lặp off-by-one (< vs <=) chưa?',
          'formula' =>
            '${photoNote}Rule của anh cho Tin $gradeLabel: nhìn ràng buộc N trước — nếu N<=10^5 thì thuật toán O(n^2) chắc chắn TLE, phải xuống O(n log n).',
          _ =>
            '${photoNote}Case "$cleanQ" ($gradeLabel) này anh khuyên bạn trace tay input nhỏ (N=2..3) và kiểm tra điều kiện dừng của vòng lặp trước nhé.',
        },
      'coach-an-dgnl' =>
        '${photoNote}30 giây bấm giờ ĐGNL! Với "$cleanQ", Coach khuyên bạn đọc câu hỏi cuối trước, rồi loại ngay đáp án chứa từ tuyệt đối ("tất cả/luôn luôn").',
      _ =>
        '${photoNote}Về "$cleanQ" ($gradeLabel), bạn xác định dữ kiện gốc rồi viết bước 1 ra giấy nháp nhé.',
    };

    final String hint = switch (npc.npcId) {
      'thay-kien-toan' =>
        'Gửi thầy điều kiện xác định và dòng biến đổi thứ 1 của em nhé.',
      'ong-hoa-ngu-van' =>
        'Con nêu giúp ta 1 dẫn chứng nguyên văn từ đoạn trích nhé.',
      'ms-vy-anh' =>
        'Em thử gạch chân time marker rồi gửi chị xem phương án em nghiêng về nhé.',
      'anh-hai-ly' =>
        'Nêu giúp anh các đại lượng em đã quy đổi sang hệ SI nha.',
      'chi-trang-hoa' =>
        'Em viết giúp chị số mol e nhường/nhận hoặc chất kết tủa thu được nhé.',
      'anh-nam-sinh' =>
        'Em xác định bài hỏi kiểu gen, giao tử hay xác suất F2 nhé.',
      'bac-minh-su' =>
        'Cháu nhớ sự kiện này diễn ra ngay sau bước ngoặt nào không?',
      'co-ha-dia' =>
        'Em đọc giúp cô đơn vị của bảng số liệu (nghìn tấn hay %) nhé.',
      'anh-khoa-it' =>
        'Paste thử giá trị biến ở vòng lặp thứ 2 để anh trace phụ bạn nhé.',
      'coach-an-dgnl' =>
        'Thử loại 2 phương án nhiễu nhất rồi nhắn Coach đáp án còn lại trong 15s!',
      _ =>
        'Bạn có thể gửi tiếp bước làm vừa thử để ${npc.name} gợi ý bước kế tiếp.',
    };

    return CafeNpcAskResult(
      npcId: npc.npcId,
      npcName: npc.name,
      subjectCode: npc.subjectCode,
      replyTextVi: reply,
      vietsubLines: wrapPixelVietsubLines(reply),
      followUpHintVi: hint,
      expression: npc.defaultExpression,
      gesture: npc.defaultGesture,
      voiceProfile: npc.voiceProfile,
      signatureChime: npc.signatureChime,
      personaArchetype: arch,
      contextState: lead.isEmpty ? 'default' : 'contextual',
      modelVersion: 'offline-persona-fallback',
      isFallback: true,
    );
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
    final CafeNpcProfile npc = findById(npcId);
    final String grade = (gradeLevel ?? '').trim().isNotEmpty
        ? gradeLevel!.trim()
        : 'THPT';
    final String subj = (subjectCode ?? npc.subjectCode ?? 'THPT').trim();

    Map<String, List<String>> pool;
    if (npc.npcId == 'linh-ban-hoc') {
      pool = <String, List<String>>{
        'cafe_greeting': <String>[
          'Cậu mở bàn $subj ($grade) đi nha!',
          'Tớ ngồi bàn bên, hết 25p đố vui nhé!',
        ],
        'deep60_pass': <String>[
          'Quá đỉnh luôn! +15 Xu vào ví gọn ơ!',
          'Chắc kiến thức rồi đó, nghỉ tí nào!',
        ],
        'deep60_fail': <String>[
          'Thiếu xíu nữa à, thử 1 câu gỡ nha!',
          'Hay mời Bạc Xỉu 5 Xu để nạp lại sức?',
        ],
        'break5m_ask': <String>[
          'Cậu ơi cứu tớ 1 câu 30s với nào!',
          'Giúp câu $subj nhanh rồi nghỉ nhé!',
        ],
        'break5m_nag': const <String>[
          'Ơ kìa, đáp án B nghe cứ sai sai á...',
          '3 Xu bánh sừng bò không thì tớ hỏi tiếp!',
          'Tớ vẫn ngó tờ nháp của cậu đó nha!',
        ],
        'milk_tea_hero': const <String>[
          'Cậu gánh cả bàn đỉnh chóp luôn đó!',
          'Quỹ trà sữa còn nguyên, thêm +6 Xu!',
        ],
      };
    } else if (npc.npcId == 'thay-kien-toan') {
      pool = <String, List<String>>{
        'cafe_greeting': <String>[
          'Chào em, cùng thầy chốt 1 dạng $subj!',
          'Mở vở nháp $grade ra trước nào.',
        ],
        'deep60_pass': const <String>[
          'Chắc tay đấy! +15 Xu Cafe qua ải gọn.',
          'Khung bước chuẩn rồi, giữ nhịp này nhé.',
        ],
        'deep60_fail': const <String>[
          'Hụt mốc 60% rồi, giải gỡ 1 câu nhé?',
          'Hoặc khao 5 Xu Bạc Xỉu rồi ôn lại.',
        ],
        'break5m_ask': <String>[
          'Thầy đố nhanh 1 câu kiểm tra phản xạ!',
          'Xong 1 câu $subj rồi hẵng nghỉ.',
        ],
        'break5m_nag': const <String>[
          'Coi kỹ điều kiện trước khi chọn đáp án!',
          'Chưa gỡ câu này là thầy nhắc tiếp đó.',
        ],
        'milk_tea_hero': const <String>[
          'Cứu bàn ngoạn mục! Thưởng thêm +6 Xu.',
          'Đồng đội vững thế này quỹ mới an toàn!',
        ],
      };
    } else {
      pool = <String, List<String>>{
        'cafe_greeting': <String>[
          'Chào bạn! Cùng ${npc.name} ôn $subj ($grade)?',
          'Chọn bàn Solo hay Quỹ Trà Sữa hôm nay?',
        ],
        'deep60_pass': const <String>[
          'Chắc tay đấy! +15 Xu Cafe qua bàn!',
          'Hoàn thành mốc 60% sạch sẽ luôn!',
        ],
        'deep60_fail': const <String>[
          'Hụt 60% rồi... Mời 5 Xu Bạc Xỉu nhé?',
          'Chọn giải gỡ 1 câu để bảo toàn chặng!',
        ],
        'break5m_ask': <String>[
          'Nghỉ 5p! Cứu nhanh 1 câu 30 giây nhé?',
          'Trợ giúp 1 câu $subj nhận +5 Xu!',
        ],
        'break5m_nag': const <String>[
          '3 Xu bánh sừng bò hay nghe kể lể tiếp?',
          'Vào block mới là mình tự rút ngay nhé!',
        ],
        'milk_tea_hero': const <String>[
          'Gánh cực gắt! Quỹ bàn bảo toàn +6 Xu!',
          'Một câu chuẩn cứu nguyên chầu trà sữa!',
        ],
      };
    }

    final Map<String, List<String>> out = <String, List<String>>{};
    for (final String s in scenarios) {
      final List<String>? items = pool[s];
      if (items != null && items.isNotEmpty) {
        out[s] = items;
      }
    }
    return out;
  }
}
