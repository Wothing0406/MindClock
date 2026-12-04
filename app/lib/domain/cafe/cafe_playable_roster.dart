/// Bộ nhân vật chơi được trong Lobby Quán Cafe / Đấu Trường & 3 Boss Học Tập (`T105`).
class CafePlayableCharacter {
  const CafePlayableCharacter({
    required this.id,
    required this.nameVi,
    required this.shortLabelVi,
    required this.roleVi,
    required this.lobbyQuoteVi,
    required this.skill1NameVi,
    required this.skill2NameVi,
    required this.projectileTheme,
  });

  final String id;
  final String nameVi;
  final String shortLabelVi;
  final String roleVi;
  final String lobbyQuoteVi;
  final String skill1NameVi;
  final String skill2NameVi;
  final String projectileTheme;

  String get portraitAssetPath => 'assets/cafe_v2/characters/$id/idle-0.png';
  String get castAssetPath => 'assets/cafe_v2/characters/$id/cast-0.png';
  String walkFramePath(int index) =>
      'assets/cafe_v2/characters/$id/walk-${index.clamp(0, 3)}.png';
}

class CafeBossSpec {
  const CafeBossSpec({
    required this.id,
    required this.nameVi,
    required this.subjectLabelVi,
    required this.signatureSkillVi,
    required this.counterStrategyVi,
  });

  final String id;
  final String nameVi;
  final String subjectLabelVi;
  final String signatureSkillVi;
  final String counterStrategyVi;

  String get portraitAssetPath => 'assets/cafe_v2/characters/$id/idle-0.png';
}

class CafePlayableRoster {
  const CafePlayableRoster._();

  static const String defaultCharacterId = 'an-nhien';

  static const List<CafePlayableCharacter> playableCharacters =
      <CafePlayableCharacter>[
    CafePlayableCharacter(
      id: 'an-nhien',
      nameVi: 'An Nhiên',
      shortLabelVi: 'An Nhiên (Nữ)',
      roleVi: 'Học Bá Cân Bằng',
      lobbyQuoteVi: 'Mở vở nháp nào, mình cùng giữ nhịp!',
      skill1NameVi: 'Sơ Đồ Tư Duy',
      skill2NameVi: 'Khoảnh Khắc Aha!',
      projectileTheme: 'teal',
    ),
    CafePlayableCharacter(
      id: 'gia-huy',
      nameVi: 'Gia Huy',
      shortLabelVi: 'Gia Huy (Nam)',
      roleVi: 'Tốc Độ Giải Nhanh',
      lobbyQuoteVi: 'Chốt nhanh 25 phút rồi vào đấu nhé!',
      skill1NameVi: 'Bút Máy Tốc Ký',
      skill2NameVi: 'Bứt Phá 25p',
      projectileTheme: 'sunrise',
    ),
    CafePlayableCharacter(
      id: 'linh-ban-hoc',
      nameVi: 'Linh Bạn Học',
      shortLabelVi: 'Linh (Hỗ trợ)',
      roleVi: 'Gánh Nhóm & Hồi Giáp',
      lobbyQuoteVi: 'Cậu giải câu khó, khiên để tớ lo!',
      skill1NameVi: 'Nhắc Nhở Ngắt Quãng',
      skill2NameVi: 'Hộ Thân Trà Sữa',
      projectileTheme: 'mint',
    ),
    CafePlayableCharacter(
      id: 'anh-khoa-it',
      nameVi: 'Anh Khoa IT',
      shortLabelVi: 'Anh Khoa (IT)',
      roleVi: 'Logic & Thuật Toán',
      lobbyQuoteVi: 'Trace điều kiện biên trước rồi Gửi!',
      skill1NameVi: 'Trace O(n)',
      skill2NameVi: 'Brute-Force Smash',
      projectileTheme: 'cyan',
    ),
    CafePlayableCharacter(
      id: 'ong-hoa-ngu-van',
      nameVi: 'Ông Hòa Hoài Cổ',
      shortLabelVi: 'Ông Hòa (Văn)',
      roleVi: 'Nghị Luận & Ngữ Văn',
      lobbyQuoteVi: 'Chậm một nhịp để thấu lớp nghĩa sâu.',
      skill1NameVi: 'Bút Lông Tỉa Ý',
      skill2NameVi: 'Áng Văn Trấn Đàn',
      projectileTheme: 'gold',
    ),
    CafePlayableCharacter(
      id: 'thay-kien-toan',
      nameVi: 'Thầy Kiên Toán',
      shortLabelVi: 'Thầy Kiên (Toán)',
      roleVi: 'Giải Tích Chuẩn Xác',
      lobbyQuoteVi: 'Đặt ĐKXĐ trước đã rồi thầy trò chốt!',
      skill1NameVi: 'Xét Dấu Biến Thiên',
      skill2NameVi: 'Cực Trị Parabol',
      projectileTheme: 'parabola',
    ),
    CafePlayableCharacter(
      id: 'ms-vy-anh',
      nameVi: 'Ms. Vy Anh',
      shortLabelVi: 'Ms. Vy (Anh)',
      roleVi: 'Cố vấn Tiếng Anh THPT',
      lobbyQuoteVi: 'Quét từ khóa và kiểm tra thì động từ trước khi chốt đáp án!',
      skill1NameVi: 'Flashcard Nhanh',
      skill2NameVi: 'Reading Scan',
      projectileTheme: 'sunrise',
    ),
    CafePlayableCharacter(
      id: 'chi-trang-hoa',
      nameVi: 'Chị Trang Hóa',
      shortLabelVi: 'Chị Trang (Hóa)',
      roleVi: 'Cố vấn Hóa Học THPT',
      lobbyQuoteVi: 'Cân bằng mol và bảo toàn khối lượng thật chuẩn nhé!',
      skill1NameVi: 'Chuẩn Độ Dung Dịch',
      skill2NameVi: 'Bảo Toàn Electron',
      projectileTheme: 'teal',
    ),
    CafePlayableCharacter(
      id: 'anh-nam-sinh',
      nameVi: 'Anh Nam Sinh',
      shortLabelVi: 'Anh Nam (Sinh)',
      roleVi: 'Cố vấn Sinh Học THPT',
      lobbyQuoteVi: 'Đối chiếu A-T, G-X và quy luật di truyền từng bước nhé!',
      skill1NameVi: 'Soi Mẫu Lá',
      skill2NameVi: 'Xoắn Kép ADN',
      projectileTheme: 'mint',
    ),
    CafePlayableCharacter(
      id: 'bac-minh-su',
      nameVi: 'Bác Minh Sử',
      shortLabelVi: 'Bác Minh (Sử)',
      roleVi: 'Cố vấn Lịch Sử THPT',
      lobbyQuoteVi: 'Gắn sự kiện vào đúng mốc năm 1945–1975 trước khi chọn!',
      skill1NameVi: 'Cuộn Sử Ký',
      skill2NameVi: 'La Bàn Thời Gian',
      projectileTheme: 'gold',
    ),
    CafePlayableCharacter(
      id: 'co-ha-dia',
      nameVi: 'Cô Hà Địa',
      shortLabelVi: 'Cô Hà (Địa)',
      roleVi: 'Cố vấn Địa Lý THPT',
      lobbyQuoteVi: 'Đọc kỹ Atlat, gió mùa và đặc trưng từng miền đất nước nhé!',
      skill1NameVi: 'Quay Địa Cầu',
      skill2NameVi: 'La Bàn Gió Mùa',
      projectileTheme: 'teal',
    ),
    CafePlayableCharacter(
      id: 'coach-an-dgnl',
      nameVi: 'Coach An ĐGNL',
      shortLabelVi: 'Coach An (GDCD)',
      roleVi: 'Cố vấn GDCD & ĐGNL',
      lobbyQuoteVi: 'Xác định rõ chủ thể, quyền và nghĩa vụ pháp lý trước khi chốt!',
      skill1NameVi: 'Logic 30 Giây',
      skill2NameVi: 'Phân Tích Tình Huống',
      projectileTheme: 'sunrise',
    ),
    CafePlayableCharacter(
      id: 'khoi-chuyen-sinh',
      nameVi: 'Khôi Chuyển Sinh',
      shortLabelVi: 'Khôi (Chuyển Sinh)',
      roleVi: 'Cổng Thế giới Song song',
      lobbyQuoteVi: 'Bước qua cổng ánh sáng để vào Sân Boss Co-op cùng bạn!',
      skill1NameVi: 'Khối Lập Phương',
      skill2NameVi: 'Mở Cổng Boss',
      projectileTheme: 'cyan',
    ),
    CafePlayableCharacter(
      id: 'bao-thach-thuc',
      nameVi: 'Bảo Thách Thức',
      shortLabelVi: 'Bảo (Thách Thức)',
      roleVi: 'Trọng tài Đấu Nhanh',
      lobbyQuoteVi: 'Sẵn sàng phất cờ vào kèo đấu trí 1v1 chưa?',
      skill1NameVi: 'Phất Cờ Khai Cuộc',
      skill2NameVi: 'Còi Tốc Chiến',
      projectileTheme: 'sunrise',
    ),
  ];

  static const List<CafeBossSpec> academicBosses = <CafeBossSpec>[
    CafeBossSpec(
      id: 'boss-dao-ham',
      nameVi: 'Thống Lĩnh Không Gian Oxyz',
      subjectLabelVi: 'Toán THPT',
      signatureSkillVi: 'Lưới Tọa Độ Oxyz & Laze Cực Trị',
      counterStrategyVi: 'Tính đúng vectơ pháp tuyến, tâm tỉ cự & điều kiện biên.',
    ),
    CafeBossSpec(
      id: 'anh-hai-ly',
      nameVi: 'Lõi Cảm Ứng Từ Cao Áp',
      subjectLabelVi: 'Vật lí THPT',
      signatureSkillVi: 'Xung Từ Thông Faraday & Khí Áp Nhiệt Động',
      counterStrategyVi: 'Đổi chuẩn đơn vị SI (Kelvin T = t + 273) trước khi tính.',
    ),
    CafeBossSpec(
      id: 'boss-phan-ung',
      nameVi: 'Giả Kim Đại Sư Phản Ứng',
      subjectLabelVi: 'Hóa học THPT',
      signatureSkillVi: 'Bão Thủy Phân Este & Mưa Điện Phân',
      counterStrategyVi: 'Bảo toàn khối lượng, bảo toàn e & tính kiềm dư.',
    ),
    CafeBossSpec(
      id: 'anh-nam-sinh',
      nameVi: 'Chúa Tể Mã Di Truyền Operon',
      subjectLabelVi: 'Sinh học THPT',
      signatureSkillVi: 'Xoắn Kép Phiên Mã & Lưới Phả Hệ',
      counterStrategyVi: 'Soi chiều mạch gốc 3\'→5\' & cân bằng Hardy-Weinberg.',
    ),
    CafeBossSpec(
      id: 'ong-hoa-ngu-van',
      nameVi: 'Mê Cung Điển Tích Văn Chương',
      subjectLabelVi: 'Ngữ văn THPT',
      signatureSkillVi: 'Trường Ngữ Nghĩa Ẩn Dụ & Bút Pháp Phản Biện',
      counterStrategyVi: 'Bám sát ngữ liệu, phân biệt Ẩn dụ và Hoán dụ.',
    ),
    CafeBossSpec(
      id: 'bac-minh-su',
      nameVi: 'Chiến Thần Biên Niên Sử',
      subjectLabelVi: 'Lịch sử THPT',
      signatureSkillVi: 'Dấu Ấn Ngoại Giao & Thế Trận Dân Tộc',
      counterStrategyVi: 'Đối chiếu tư liệu gốc 1954, 1973 và Đổi mới 1986.',
    ),
    CafeBossSpec(
      id: 'co-ha-dia',
      nameVi: 'Đế Chế Khí Áp & Vùng Kinh Tế',
      subjectLabelVi: 'Địa lí THPT',
      signatureSkillVi: 'Ma Trận Số Liệu Vùng & Xoáy Nhiệt Đới',
      counterStrategyVi: 'Tách bạch tỉ trọng (%) với sản lượng tuyệt đối.',
    ),
    CafeBossSpec(
      id: 'anh-khoa-it',
      nameVi: 'Kiến Trúc Sư Thuật Toán & AI',
      subjectLabelVi: 'Tin học THPT',
      signatureSkillVi: 'Tường Lửa Đệ Quy O(n log n) & Truy Vấn SQL',
      counterStrategyVi: 'Tính bước chia đôi log₂(N) và điều kiện JOIN SQL.',
    ),
    CafeBossSpec(
      id: 'boss-ngu-phap',
      nameVi: 'Pháp Sư Học Thuật Ngữ Pháp',
      subjectLabelVi: 'Tiếng Anh THPT',
      signatureSkillVi: 'Mê Cung Leaflet Cloze & Đảo Ngữ',
      counterStrategyVi: 'Khóa Discourse Markers (Instead of, Moreover) & which.',
    ),
    CafeBossSpec(
      id: 'bao-thach-thuc',
      nameVi: 'Phán Quan Kinh Tế & Pháp Chế',
      subjectLabelVi: 'GDKT & PL THPT',
      signatureSkillVi: 'Cán Cân An Sinh & Chế Tài Pháp Lý',
      counterStrategyVi: 'Phân biệt nghĩa vụ pháp lý bắt buộc với tự nguyện.',
    ),
  ];

  static final Set<String> _validPlayableIds =
      playableCharacters.map((CafePlayableCharacter c) => c.id).toSet();

  static String normalizeCharacterId(String? raw) {
    final String clean = (raw ?? '').trim().toLowerCase();
    return _validPlayableIds.contains(clean) ? clean : defaultCharacterId;
  }

  static CafePlayableCharacter byId(String? raw) {
    final String id = normalizeCharacterId(raw);
    for (final CafePlayableCharacter c in playableCharacters) {
      if (c.id == id) return c;
    }
    return playableCharacters.first;
  }

  static String spriteAssetForNpcOrActor(
    String slug, {
    int walkStep = 0,
    String pose = 'idle',
  }) {
    if (walkStep > 0) {
      return 'assets/cafe_v2/characters/$slug/walk-${walkStep % 4}.png';
    }
    return 'assets/cafe_v2/characters/$slug/$pose-0.png';
  }

  static CafeBossSpec bossForSubject(String subjectCode, {int seed = 0}) {
    final String key = subjectCode.trim().toLowerCase();
    switch (key) {
      case 'math':
      case 'toan':
        return academicBosses[0];
      case 'physics':
      case 'vat_ly':
      case 'vat_li':
        return academicBosses[1];
      case 'chemistry':
      case 'hoa_hoc':
        return academicBosses[2];
      case 'biology':
      case 'sinh_hoc':
        return academicBosses[3];
      case 'literature':
      case 'ngu_van':
        return academicBosses[4];
      case 'history':
      case 'lich_su':
        return academicBosses[5];
      case 'geography':
      case 'dia_ly':
        return academicBosses[6];
      case 'informatics':
      case 'tin_hoc':
        return academicBosses[7];
      case 'english':
      case 'tieng_anh':
        return academicBosses[8];
      case 'civic':
      case 'civic_econ':
      case 'gdcd':
      case 'gdkt_pl':
        return academicBosses[9];
      default:
        return academicBosses[seed.abs() % academicBosses.length];
    }
  }

  static String fxFramePath(String fxId, int frameIndex) =>
      'assets/cafe_v2/fx/$fxId/fx-${frameIndex.clamp(0, 3)}.png';

  static CafePlayableCharacter mentorForSubject(String subjectCode) {
    final String key = subjectCode.trim().toLowerCase();
    if (key == 'math' || key == 'toan') return byId('thay-kien-toan');
    if (key == 'literature' || key == 'ngu_van') {
      return byId('ong-hoa-ngu-van');
    }
    if (key == 'english' || key == 'tieng_anh') return byId('ms-vy-anh');
    if (key == 'chemistry' || key == 'hoa_hoc') return byId('chi-trang-hoa');
    if (key == 'biology' || key == 'sinh_hoc') return byId('anh-nam-sinh');
    if (key == 'history' || key == 'lich_su') return byId('bac-minh-su');
    if (key == 'geography' || key == 'dia_ly') return byId('co-ha-dia');
    if (key == 'civic' || key == 'gdcd') return byId('coach-an-dgnl');
    if (key == 'physics' || key == 'vat_ly') {
      return const CafePlayableCharacter(
        id: 'anh-hai-ly',
        nameVi: 'Anh Hải Lý',
        shortLabelVi: 'Anh Hải (Lý)',
        roleVi: 'Cố vấn Vật Lý THPT',
        lobbyQuoteVi: 'Nhớ quy đổi đơn vị chuẩn SI trước khi bấm tính công thức!',
        skill1NameVi: 'Sóng Dừng',
        skill2NameVi: 'Cộng Hưởng',
        projectileTheme: 'cyan',
      );
    }
    if (key == 'informatics' || key == 'tin_hoc') return byId('anh-khoa-it');
    return byId('an-nhien');
  }

  static String mapAssetFor(String mapId) =>
      'assets/cafe_v2/maps/$mapId.png';
}
