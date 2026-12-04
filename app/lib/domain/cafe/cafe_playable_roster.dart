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
  ];

  static const List<CafeBossSpec> academicBosses = <CafeBossSpec>[
    CafeBossSpec(
      id: 'boss-dao-ham',
      nameVi: 'Hộ Vệ Đạo Hàm',
      subjectLabelVi: 'Toán THPT',
      signatureSkillVi: 'Laze Parabol & Cực Trị Khóa Làn',
      counterStrategyVi: 'Tính đúng ĐKXĐ & né làn đỏ để phá giáp.',
    ),
    CafeBossSpec(
      id: 'boss-ngu-phap',
      nameVi: 'Kiến Trúc Sư Ngữ Pháp',
      subjectLabelVi: 'Tiếng Anh & Ngữ văn',
      signatureSkillVi: 'Lưỡi Liềm Mực Vàng & Bão Mực Đỏ',
      counterStrategyVi: 'Soi time marker + giải đúng liên tiếp tích Combo.',
    ),
    CafeBossSpec(
      id: 'boss-phan-ung',
      nameVi: 'Hạch Phản Ứng',
      subjectLabelVi: 'Lý · Hóa · Sinh',
      signatureSkillVi: 'Tia Ngọc Lục Bảo & Nổ Tinh Thể',
      counterStrategyVi: 'Cân bằng mol/bảo toàn năng lượng & giữ Khiên.',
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

  static String spriteAssetForNpcOrActor(String slug, {int walkStep = 0}) {
    if (walkStep > 0) {
      return 'assets/cafe_v2/characters/$slug/walk-${walkStep % 4}.png';
    }
    return 'assets/cafe_v2/characters/$slug/idle-0.png';
  }

  static CafeBossSpec bossForSubject(String subjectCode, {int seed = 0}) {
    final String key = subjectCode.trim().toLowerCase();
    if (key == 'math' || key == 'toan') {
      return academicBosses[0];
    }
    if (key == 'literature' ||
        key == 'ngu_van' ||
        key == 'english' ||
        key == 'tieng_anh' ||
        key == 'history' ||
        key == 'lich_su' ||
        key == 'geography' ||
        key == 'dia_ly' ||
        key == 'civic' ||
        key == 'gdcd') {
      return academicBosses[1];
    }
    if (key == 'physics' ||
        key == 'vat_ly' ||
        key == 'chemistry' ||
        key == 'hoa_hoc' ||
        key == 'biology' ||
        key == 'sinh_hoc' ||
        key == 'informatics' ||
        key == 'tin_hoc') {
      return academicBosses[2];
    }
    return academicBosses[seed.abs() % academicBosses.length];
  }

  static CafePlayableCharacter mentorForSubject(String subjectCode) {
    final String key = subjectCode.trim().toLowerCase();
    if (key == 'math' || key == 'toan') return byId('thay-kien-toan');
    if (key == 'literature' || key == 'ngu_van') {
      return byId('ong-hoa-ngu-van');
    }
    if (key == 'informatics' || key == 'tin_hoc') return byId('anh-khoa-it');
    if (key == 'english' || key == 'tieng_anh') return byId('gia-huy');
    if (key == 'physics' ||
        key == 'vat_ly' ||
        key == 'chemistry' ||
        key == 'hoa_hoc' ||
        key == 'biology' ||
        key == 'sinh_hoc') {
      return byId('linh-ban-hoc');
    }
    return byId('an-nhien');
  }

  static String mapAssetFor(String mapId) =>
      'assets/cafe_v2/maps/$mapId.png';
}
