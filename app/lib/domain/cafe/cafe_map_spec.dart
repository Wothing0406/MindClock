/// Định nghĩa hình học bản đồ & vùng va chạm 2D cho MindClock Quán Cafe (`map-bundle.json`).
library;

class CafeRect {
  const CafeRect({
    required this.id,
    required this.labelVi,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.kind = 'furniture',
  });

  final String id;
  final String labelVi;
  final double x;
  final double y;
  final double width;
  final double height;
  final String kind; // 'wall' | 'furniture'

  double get right => x + width;
  double get bottom => y + height;

  bool overlapsBox(double left, double top, double r, double b) {
    return left < right && r > x && top < bottom && b > y;
  }
}

class CafePortal {
  const CafePortal({
    required this.id,
    required this.labelVi,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.toMapId,
    required this.toSpawnId,
    required this.travelDirX,
    required this.travelDirY,
  });

  final String id;
  final String labelVi;
  final double x;
  final double y;
  final double width;
  final double height;
  final String toMapId;
  final String toSpawnId;
  final double travelDirX;
  final double travelDirY;

  double get right => x + width;
  double get bottom => y + height;

  bool overlapsBox(double left, double top, double r, double b) {
    return left < right && r > x && top < bottom && b > y;
  }
}

class CafeSpawn {
  const CafeSpawn({
    required this.id,
    required this.x,
    required this.y,
    required this.facing,
  });

  final String id;
  final double x;
  final double y;
  final String facing;
}

class CafeInteractionZone {
  const CafeInteractionZone({
    required this.id,
    required this.labelVi,
    required this.x,
    required this.y,
    required this.reach,
    this.npcId,
  });

  final String id;
  final String labelVi;
  final double x;
  final double y;
  final double reach;
  final String? npcId;
}

class CafeNpcActor {
  const CafeNpcActor({
    required this.npcId,
    required this.name,
    required this.subjectLabelVi,
    required this.x,
    required this.y,
    this.solidRadius = 5.5,
    this.talkReach = 34.0,
    this.category = 'subject_expert',
  });

  final String npcId;
  final String name;
  final String subjectLabelVi;
  final double x;
  final double y;
  final double solidRadius;
  final double talkReach;
  final String category;

  CafeRect solidRect({double ySquash = 0.65}) {
    final double hh = solidRadius * ySquash;
    return CafeRect(
      id: 'npc:$npcId',
      labelVi: name,
      x: x - solidRadius,
      y: y - hh,
      width: solidRadius * 2,
      height: hh * 2,
      kind: 'npc',
    );
  }
}

class CafeMapSpec {
  const CafeMapSpec({
    required this.id,
    required this.titleVi,
    required this.width,
    required this.height,
    this.actorRadius = 6.0,
    this.ySquash = 0.65,
    required this.colliders,
    required this.portals,
    required this.spawns,
    required this.interactions,
    required this.npcs,
  });

  final String id;
  final String titleVi;
  final double width;
  final double height;
  final double actorRadius;
  final double ySquash;
  final List<CafeRect> colliders;
  final List<CafePortal> portals;
  final List<CafeSpawn> spawns;
  final List<CafeInteractionZone> interactions;
  final List<CafeNpcActor> npcs;

  CafeSpawn spawnById(String spawnId) {
    for (final CafeSpawn s in spawns) {
      if (s.id == spawnId) return s;
    }
    return spawns.first;
  }
}

/// Dữ liệu 4 bản đồ Quán Cafe đồng bộ từ `assets/cafe_v2/maps/*/runtime/map-bundle.json`.
class CafeMapsCatalog {
  CafeMapsCatalog._();

  static const CafeMapSpec cafeMain = CafeMapSpec(
    id: 'cafe-main',
    titleVi: 'Sảnh Quán Cafe MindClock',
    width: 640,
    height: 368,
    colliders: <CafeRect>[
      CafeRect(id: 'wall_north', labelVi: 'Tường Bắc quán', x: 0, y: 0, width: 640, height: 40, kind: 'wall'),
      CafeRect(id: 'solo-1', labelVi: 'Bàn Solo 1', x: 76, y: 72, width: 40, height: 12),
      CafeRect(id: 'solo-2', labelVi: 'Bàn Solo 2', x: 164, y: 72, width: 40, height: 12),
      CafeRect(id: 'solo-3', labelVi: 'Bàn Solo 3', x: 252, y: 72, width: 40, height: 12),
      CafeRect(id: 'teacher-desk-1', labelVi: 'Bàn Chuyên Môn 1', x: 476, y: 104, width: 40, height: 20),
      CafeRect(id: 'teacher-desk-2', labelVi: 'Bàn Chuyên Môn 2', x: 556, y: 104, width: 40, height: 20),
      CafeRect(id: 'group-1', labelVi: 'Bàn Nhóm 1', x: 240, y: 156, width: 48, height: 24),
      CafeRect(id: 'group-2', labelVi: 'Bàn Nhóm 2', x: 344, y: 156, width: 48, height: 24),
      CafeRect(id: 'barista-counter-1', labelVi: 'Quầy Minh Barista', x: 60, y: 224, width: 104, height: 28),
      CafeRect(id: 'group-3', labelVi: 'Bàn Nhóm 3', x: 240, y: 244, width: 48, height: 24),
      CafeRect(id: 'group-4', labelVi: 'Bàn Nhóm 4', x: 344, y: 244, width: 48, height: 24),
      CafeRect(id: 'jukebox-1', labelVi: 'Máy Nhạc Jukebox', x: 32, y: 284, width: 16, height: 12),
      CafeRect(id: 'wall_south_left', labelVi: 'Tường Nam trái', x: 0, y: 328, width: 312, height: 40, kind: 'wall'),
      CafeRect(id: 'wall_south_right', labelVi: 'Tường Nam phải', x: 360, y: 328, width: 280, height: 40, kind: 'wall'),
    ],
    portals: <CafePortal>[
      CafePortal(
        id: 'portal-boss-pvp',
        labelVi: 'Cổng Thế Giới Song Song',
        x: 632,
        y: 248,
        width: 8,
        height: 32,
        toMapId: 'boss-arena',
        toSpawnId: 'from-cafe',
        travelDirX: 1,
        travelDirY: 0,
      ),
      CafePortal(
        id: 'door-solo-room',
        labelVi: 'Phòng Học Một Mình',
        x: 0,
        y: 72,
        width: 8,
        height: 48,
        toMapId: 'solo-study-room',
        toSpawnId: 'from-cafe',
        travelDirX: -1,
        travelDirY: 0,
      ),
      CafePortal(
        id: 'door-group-room',
        labelVi: 'Phòng Học Nhóm',
        x: 328,
        y: 360,
        width: 16,
        height: 8,
        toMapId: 'group-study-room',
        toSpawnId: 'from-cafe',
        travelDirX: 0,
        travelDirY: 1,
      ),
    ],
    spawns: <CafeSpawn>[
      CafeSpawn(id: 'cafe-entrance', x: 112, y: 300, facing: 'north'),
      CafeSpawn(id: 'from-arena', x: 528, y: 264, facing: 'west'),
      CafeSpawn(id: 'from-solo', x: 56, y: 96, facing: 'east'),
      CafeSpawn(id: 'from-group', x: 336, y: 300, facing: 'north'),
    ],
    interactions: <CafeInteractionZone>[
      CafeInteractionZone(id: 'barista-counter-1.order', labelVi: 'Quầy Barista', x: 174, y: 248, reach: 28, npcId: 'minh-barista'),
      CafeInteractionZone(id: 'jukebox-1.jukebox_youtube', labelVi: 'Máy Jukebox', x: 56, y: 296, reach: 22),
      CafeInteractionZone(id: 'solo-1.sit_solo', labelVi: 'Bàn Solo 1', x: 96, y: 98, reach: 20),
      CafeInteractionZone(id: 'group-1.join_group_table', labelVi: 'Bàn Nhóm 1', x: 264, y: 194, reach: 24),
    ],
    npcs: <CafeNpcActor>[
      CafeNpcActor(npcId: 'minh-barista', name: 'Minh Barista', subjectLabelVi: 'Phục vụ · Order · Ghép bàn', x: 176, y: 238, category: 'service'),
      CafeNpcActor(npcId: 'linh-ban-hoc', name: 'Linh Bạn Học', subjectLabelVi: 'Kiểm tra phiên Ngắt quãng', x: 316, y: 210, category: 'service'),
      CafeNpcActor(npcId: 'khoi-chuyen-sinh', name: 'Khôi Chuyển Sinh', subjectLabelVi: 'Cổng Boss Co-op', x: 598, y: 240, category: 'service'),
      CafeNpcActor(npcId: 'bao-thach-thuc', name: 'Bảo Thách Thức', subjectLabelVi: 'Trọng tài Đấu Nhóm', x: 598, y: 290, category: 'service'),
      CafeNpcActor(npcId: 'thay-kien-toan', name: 'Thầy Kiên', subjectLabelVi: 'Toán THPT', x: 460, y: 142),
      CafeNpcActor(npcId: 'ong-hoa-ngu-van', name: 'Ông Hòa Hoài Cổ', subjectLabelVi: 'Ngữ văn THPT', x: 496, y: 142),
      CafeNpcActor(npcId: 'ms-vy-anh', name: 'Ms. Vy', subjectLabelVi: 'Tiếng Anh THPT', x: 534, y: 142),
      CafeNpcActor(npcId: 'anh-hai-ly', name: 'Anh Hải', subjectLabelVi: 'Vật lí THPT', x: 576, y: 142),
      CafeNpcActor(npcId: 'chi-trang-hoa', name: 'Chị Trang', subjectLabelVi: 'Hóa học THPT', x: 460, y: 190),
      CafeNpcActor(npcId: 'anh-nam-sinh', name: 'Anh Nam', subjectLabelVi: 'Sinh học THPT', x: 498, y: 190),
      CafeNpcActor(npcId: 'bac-minh-su', name: 'Bác Minh', subjectLabelVi: 'Lịch sử THPT', x: 536, y: 190),
      CafeNpcActor(npcId: 'co-ha-dia', name: 'Cô Hà', subjectLabelVi: 'Địa lí THPT', x: 576, y: 190),
      CafeNpcActor(npcId: 'anh-khoa-it', name: 'Anh Khoa IT', subjectLabelVi: 'Tin học · Dev 24/7', x: 408, y: 210),
      CafeNpcActor(npcId: 'coach-an-dgnl', name: 'Coach An', subjectLabelVi: 'Tư duy ĐGNL', x: 444, y: 274),
    ],
  );

  static const CafeMapSpec soloStudyRoom = CafeMapSpec(
    id: 'solo-study-room',
    titleVi: 'Phòng Học Một Mình',
    width: 384,
    height: 256,
    colliders: <CafeRect>[
      CafeRect(id: 'solo-jukebox', labelVi: 'Loa Lo-fi', x: 88, y: 52, width: 16, height: 12),
      CafeRect(id: 'solo-bookshelf', labelVi: 'Kệ sách ôn thi', x: 268, y: 52, width: 40, height: 12),
      CafeRect(id: 'solo-desk-main', labelVi: 'Bàn học cửa sổ', x: 168, y: 96, width: 48, height: 20),
    ],
    portals: <CafePortal>[
      CafePortal(
        id: 'back-to-cafe',
        labelVi: 'Về Sảnh Quán Cafe',
        x: 0,
        y: 104,
        width: 8,
        height: 48,
        toMapId: 'cafe-main',
        toSpawnId: 'from-solo',
        travelDirX: -1,
        travelDirY: 0,
      ),
      CafePortal(
        id: 'to-boss-arena',
        labelVi: 'Vào Sân Boss Solo',
        x: 376,
        y: 104,
        width: 8,
        height: 48,
        toMapId: 'boss-arena',
        toSpawnId: 'from-cafe',
        travelDirX: 1,
        travelDirY: 0,
      ),
    ],
    spawns: <CafeSpawn>[
      CafeSpawn(id: 'from-cafe', x: 44, y: 128, facing: 'east'),
    ],
    interactions: <CafeInteractionZone>[
      CafeInteractionZone(id: 'solo-desk-main.sit_and_focus', labelVi: 'Ngồi học tập trung', x: 192, y: 126, reach: 24),
    ],
    npcs: <CafeNpcActor>[
      CafeNpcActor(npcId: 'linh-ban-hoc', name: 'Linh Bạn Học', subjectLabelVi: 'Hỏi bài giữa phiên', x: 192, y: 164, category: 'service'),
    ],
  );

  static const CafeMapSpec groupStudyRoom = CafeMapSpec(
    id: 'group-study-room',
    titleVi: 'Phòng Học Nhóm Mở',
    width: 512,
    height: 320,
    colliders: <CafeRect>[
      CafeRect(id: 'group-whiteboard', labelVi: 'Bảng trắng nhóm', x: 232, y: 48, width: 48, height: 20),
      CafeRect(id: 'group-jukebox-1', labelVi: 'Jukebox Nhóm', x: 84, y: 76, width: 24, height: 12),
      CafeRect(id: 'group-mic-node', labelVi: 'Cột Mic Nhóm', x: 136, y: 80, width: 16, height: 8),
      CafeRect(id: 'group-table-main', labelVi: 'Bàn Học Dài (4 chỗ)', x: 212, y: 152, width: 88, height: 28),
    ],
    portals: <CafePortal>[
      CafePortal(
        id: 'back-to-cafe',
        labelVi: 'Về Sảnh Quán Cafe',
        x: 0,
        y: 136,
        width: 8,
        height: 48,
        toMapId: 'cafe-main',
        toSpawnId: 'from-group',
        travelDirX: -1,
        travelDirY: 0,
      ),
      CafePortal(
        id: 'to-boss-arena',
        labelVi: 'Cổng Boss Co-op',
        x: 504,
        y: 136,
        width: 8,
        height: 48,
        toMapId: 'boss-arena',
        toSpawnId: 'from-cafe',
        travelDirX: 1,
        travelDirY: 0,
      ),
    ],
    spawns: <CafeSpawn>[
      CafeSpawn(id: 'from-cafe', x: 44, y: 160, facing: 'east'),
    ],
    interactions: <CafeInteractionZone>[
      CafeInteractionZone(id: 'group-whiteboard.ask', labelVi: 'Gọi NPC tới bảng trắng', x: 256, y: 80, reach: 26),
    ],
    npcs: <CafeNpcActor>[
      CafeNpcActor(npcId: 'anh-khoa-it', name: 'Anh Khoa IT', subjectLabelVi: 'Trực bàn nhóm', x: 350, y: 112),
      CafeNpcActor(npcId: 'khoi-chuyen-sinh', name: 'Khôi Chuyển Sinh', subjectLabelVi: 'Cổng Boss Co-op', x: 384, y: 160, category: 'service'),
    ],
  );

  static const CafeMapSpec bossArena = CafeMapSpec(
    id: 'boss-arena',
    titleVi: 'Thế Giới Song Song (Sân Boss & PvP)',
    width: 480,
    height: 288,
    colliders: <CafeRect>[
      CafeRect(id: 'arena-wall-n', labelVi: 'Thành Bắc Sân Đấu', x: 0, y: 0, width: 480, height: 40, kind: 'wall'),
      CafeRect(id: 'pillar-nw', labelVi: 'Cột Đá Tây Bắc', x: 88, y: 68, width: 16, height: 8),
      CafeRect(id: 'pillar-ne', labelVi: 'Cột Đá Đông Bắc', x: 392, y: 68, width: 16, height: 8),
      CafeRect(id: 'boss-pedestal-main', labelVi: 'Bệ Boss Học Thuật', x: 340, y: 136, width: 40, height: 20),
      CafeRect(id: 'quiz-console-main', labelVi: 'Trụ Nhập Đáp Án', x: 192, y: 144, width: 16, height: 12),
      CafeRect(id: 'pillar-sw', labelVi: 'Cột Đá Tây Nam', x: 88, y: 228, width: 16, height: 8),
      CafeRect(id: 'pillar-se', labelVi: 'Cột Đá Đông Nam', x: 392, y: 228, width: 16, height: 8),
      CafeRect(id: 'arena-wall-s', labelVi: 'Thành Nam Sân Đấu', x: 0, y: 248, width: 480, height: 40, kind: 'wall'),
    ],
    portals: <CafePortal>[
      CafePortal(
        id: 'return-cafe',
        labelVi: 'Quay lại Quán Cafe',
        x: 0,
        y: 120,
        width: 8,
        height: 48,
        toMapId: 'cafe-main',
        toSpawnId: 'from-arena',
        travelDirX: -1,
        travelDirY: 0,
      ),
    ],
    spawns: <CafeSpawn>[
      CafeSpawn(id: 'from-cafe', x: 48, y: 144, facing: 'east'),
    ],
    interactions: <CafeInteractionZone>[
      CafeInteractionZone(id: 'boss-pedestal-main.boss_target', labelVi: 'Bệ Boss Đạo Hàm', x: 328, y: 152, reach: 28),
    ],
    npcs: <CafeNpcActor>[
      CafeNpcActor(npcId: 'bao-thach-thuc', name: 'Bảo Thách Thức', subjectLabelVi: 'Trọng tài PvP & Boss', x: 112, y: 108, category: 'service'),
    ],
  );

  static const Map<String, CafeMapSpec> all = <String, CafeMapSpec>{
    'cafe-main': cafeMain,
    'solo-study-room': soloStudyRoom,
    'group-study-room': groupStudyRoom,
    'boss-arena': bossArena,
  };

  static CafeMapSpec byId(String id) => all[id] ?? cafeMain;
}
