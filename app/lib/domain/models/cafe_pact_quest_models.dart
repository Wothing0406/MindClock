/// Models & thoại chuẩn khung pixel cho Khế ước Vui, Quỹ Trà Sữa,
/// 8 Cảm xúc Nhân vật và Bảng Nhiệm Vụ Xu Cafe (`T100`).
library;

/// 8 trạng thái cảm xúc của nhân vật & NPC trong MindClock Study Cafe.
enum CafeCharacterEmotion {
  neutral('neutral', 'Bình tĩnh', 'idle', 'neutral'),
  focused('focused', 'Tập trung', 'cast', 'thinking'),
  proud('proud', 'Tự hào', 'talk_emote', 'happy'),
  happy('happy', 'Vui vẻ', 'talk_emote', 'happy'),
  pleading('pleading', 'Nhắc nhẹ', 'talk_emote', 'encouraging'),
  nagging('nagging', 'Càm ràm vui', 'talk_emote', 'concerned'),
  relieved('relieved', 'Nhẹ nhõm', 'idle', 'happy'),
  heroicSave('heroic_save', 'Anh hùng', 'cast', 'proud');

  const CafeCharacterEmotion(
    this.wireValue,
    this.labelVi,
    this.spriteClip,
    this.npcExpression,
  );

  final String wireValue;
  final String labelVi;
  final String spriteClip;
  final String npcExpression;

  static CafeCharacterEmotion fromWire(String? value) {
    final String clean = (value ?? '').trim();
    for (final CafeCharacterEmotion item in values) {
      if (item.wireValue == clean || item.name == clean) return item;
    }
    return CafeCharacterEmotion.neutral;
  }
}

/// 3 luồng Khế ước Vui tự nguyện trong StudySpace & CafeHub.
enum CafePactMode {
  deep60('deep60', 'Chốt sổ 60%', 'Hoàn tất chặng chuyên sâu'),
  intervalBreak5m('interval_break_5m', 'Cầu cứu 5p nghỉ', 'Ngắt quãng giờ nghỉ'),
  milkTeaGroupFund('milk_tea_group_fund', 'Quỹ Trà Sữa Bàn Học', 'Học nhóm & Gánh bạn');

  const CafePactMode(this.wireValue, this.titleVi, this.subtitleVi);

  final String wireValue;
  final String titleVi;
  final String subtitleVi;
}

/// Chia chuỗi tiếng Việt thành các dòng chuẩn khung Pixel `<= 44` ký tự/dòng.
List<String> wrapPixelLines44(String text, {int maxLineLength = 44}) {
  final String clean = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (clean.isEmpty) return const <String>[];
  final List<String> lines = <String>[];
  String current = '';

  for (final String word in clean.split(' ')) {
    if (word.length > maxLineLength) {
      if (current.isNotEmpty) {
        lines.add(current);
        current = '';
      }
      for (int i = 0; i < word.length; i += maxLineLength) {
        final int end =
            (i + maxLineLength) > word.length ? word.length : (i + maxLineLength);
        lines.add(word.substring(i, end));
      }
      continue;
    }
    final String candidate = current.isEmpty ? word : '$current $word';
    if (candidate.length <= maxLineLength) {
      current = candidate;
    } else {
      lines.add(current);
      current = word;
    }
  }
  if (current.isNotEmpty) {
    lines.add(current);
  }
  return List<String>.unmodifiable(lines);
}

/// Bộ lời thoại ngắn chuẩn khung Pixel (`<= 44` ký tự/dòng) cho 3 luồng Khế ước & Quỹ Trà Sữa.
class CafePactDialogues {
  const CafePactDialogues._();

  static const int maxPixelChars = 44;

  static List<String> deepEntryLines(String subjectVi, String gradeLabel) =>
      wrapPixelLines44(
        'Xong chặng $subjectVi ($gradeLabel) rồi à? Làm nhanh đề 60% mới qua bàn!',
      );

  static List<String> deepPassedLines(int percent, int rewardCoins) =>
      wrapPixelLines44(
        'Chắc tay đấy ($percent%)! +$rewardCoins Xu Cafe. Đề chốt sổ qua sạch sẽ.',
      );

  static List<String> deepFailedLines(int percent) => wrapPixelLines44(
        'Hụt $percent% rồi... Mời 5 Xu Bạc Xỉu hay làm gỡ 1 câu?',
      );

  static List<String> deepBribedLines() => wrapPixelLines44(
        'Nhận ly Bạc Xỉu nhé, nay mắt nhắm mắt mở cho qua đó!',
      );

  static List<String> breakAskLines(String subjectVi, String gradeLabel) =>
      wrapPixelLines44(
        'Cậu ơi cứu 1 câu $subjectVi $gradeLabel 30s! Không giúp là hỏi hết giờ nghỉ đó!',
      );

  static List<String> breakSolvedLines() => wrapPixelLines44(
        'Đỉnh luôn! Gửi bạn 5 Xu uống nước, nghỉ ngơi đi nha.',
      );

  static List<String> breakWrongBribePromptLines() => wrapPixelLines44(
        'Trật rồi! Chia 3 Xu bánh sừng bò hay nghe càm ràm 4 phút?',
      );

  static const List<String> breakNaggingPoolRaw = <String>[
    'Ơ kìa, sao đáp án nghe cứ sai sai sao á...',
    '3 Xu thôi mà, bánh ngoài quầy sắp nguội kìa!',
    'Tớ vẫn đang nhìn tờ nháp của cậu đó nha...',
  ];

  static List<String> breakNaggingLines(int stepIndex) {
    final String raw =
        breakNaggingPoolRaw[stepIndex.abs() % breakNaggingPoolRaw.length];
    return wrapPixelLines44(raw);
  }

  static List<String> breakExitLines() => wrapPixelLines44(
        'Vào block mới rồi, tớ chuồn về bàn đây. Học tốt nha!',
      );

  static List<String> groupInvoiceLines(int fundCoins) => wrapPixelLines44(
        'Bàn 3 bạn: 2 bạn qua, 1 bạn hụt! Thu $fundCoins Xu quỹ hay ai gánh 1 câu?',
      );

  static List<String> groupHeroSuccessLines() => wrapPixelLines44(
        'Gánh cực gắt! Quỹ bàn bảo toàn, quán khao thêm +6 Xu!',
      );

  static List<String> groupAllPassLines() => wrapPixelLines44(
        'Cả bàn qua >= 60%! Bảo toàn Quỹ Trà Sữa + chia thêm +4 Xu!',
      );

  static List<String> groupPaidFundLines() => wrapPixelLines44(
        'Hóa đơn thanh toán đủ! Cả bàn uống tạm giải sầu rồi làm tiếp nhé.',
      );
}

/// Giao dịch Xu Cafe minh bạch để học sinh xem nguồn thu/chi.
class CafeCoinTransaction {
  const CafeCoinTransaction({
    required this.id,
    required this.delta,
    required this.reasonVi,
    required this.category,
    required this.createdAtIso,
  });

  final String id;
  final int delta;
  final String reasonVi;

  /// `wake` | `study` | `quest` | `pact` | `bribe`
  final String category;
  final String createdAtIso;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'delta': delta,
        'reasonVi': reasonVi,
        'category': category,
        'createdAtIso': createdAtIso,
      };

  factory CafeCoinTransaction.fromJson(Map<String, dynamic> json) {
    return CafeCoinTransaction(
      id: json['id'] as String? ?? '',
      delta: (json['delta'] as num?)?.toInt() ?? 0,
      reasonVi: json['reasonVi'] as String? ?? '',
      category: json['category'] as String? ?? 'quest',
      createdAtIso: json['createdAtIso'] as String? ?? '',
    );
  }
}

/// Định nghĩa 1 nhiệm vụ trên Bảng Nhiệm Vụ Quán Cafe.
class CafeQuestDefinition {
  const CafeQuestDefinition({
    required this.id,
    required this.titleVi,
    required this.descriptionVi,
    required this.rewardCoins,
    required this.targetCount,
    required this.isWeekly,
  });

  final String id;
  final String titleVi;
  final String descriptionVi;
  final int rewardCoins;
  final int targetCount;
  final bool isWeekly;
}

/// Trạng thái tiến độ + nút nhận thưởng của 1 nhiệm vụ tại ngày/tuần hiện tại.
class CafeQuestViewItem {
  const CafeQuestViewItem({
    required this.definition,
    required this.currentCount,
    required this.claimed,
    required this.claimKey,
  });

  final CafeQuestDefinition definition;
  final int currentCount;
  final bool claimed;
  final String claimKey;

  bool get isCompleted => currentCount >= definition.targetCount;
  bool get canClaim => isCompleted && !claimed;
}

/// Trạng thái Xu Cafe, Bảng Nhiệm Vụ, Khế ước & Cảm xúc nhân vật (persist theo `ownerScopeKey`).
class CafeEconomyState {
  const CafeEconomyState({
    this.cafeCoins = 20,
    this.stars = 0,
    this.breakTickets = 0,
    this.streakShields = 0,
    this.ownedDecorIds = const <String>[],
    this.equippedDecorIds = const <String>[],
    this.currentEmotion = CafeCharacterEmotion.neutral,
    this.dailyDateKey = '',
    this.weeklyDateKey = '',
    this.wakeOnTimeCountToday = 0,
    this.studyCheckinCountToday = 0,
    this.pactSuccessCountToday = 0,
    this.groupHeroCountWeek = 0,
    this.claimedQuestKeys = const <String>[],
    this.awardedEventKeys = const <String>[],
    this.deep60PactEnabled = true,
    this.interval5mPactEnabled = false,
    this.milkTeaGroupPactEnabled = true,
    this.transactions = const <CafeCoinTransaction>[],
  });

  static const int bacXiuBribeCost = 5;
  static const int croissantBribeCost = 3;
  static const int milkTeaMemberAnteCost = 2;
  static const int wakeBaseRewardCoins = 20;
  static const int wakeChallengeBonusCoins = 10;
  static const int streakMilestoneStars = 5;
  static const int maxBreakTickets = 1;
  static const int breakTicketCostCoins = 100;
  static const int breakTicketCostStars = 2;
  static const int streakShieldCostCoins = 45;
  static const int streakShieldCostStars = 3;

  /// Danh mục Decor góc học tập Phòng Solo mua bằng Xu & lưu bền vững (`T147`).
  static const List<Map<String, dynamic>> soloDecorCatalog =
      <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'den_am_sunset',
      'name': 'Đèn Hoàng Hôn Ấm',
      'cost': 25,
      'desc': 'Tỏa ánh sáng dịu góc bàn học Solo khi ôn đêm.',
    },
    <String, dynamic>{
      'id': 'chau_sen_da',
      'name': 'Chậu Sen Đá Học Bài',
      'cost': 20,
      'desc': 'Cây xanh nhỏ đặt góc bàn tăng cảm hứng tập trung.',
    },
    <String, dynamic>{
      'id': 'dia_lofi_vinyl',
      'name': 'Đĩa Lo-Fi Thư Giãn',
      'cost': 30,
      'desc': 'Mở hiệu ứng đĩa nhạc chill xoay nhẹ bên góc học.',
    },
    <String, dynamic>{
      'id': 'meo_ngu_ban',
      'name': 'Mèo Mướp Ngủ Gật',
      'cost': 45,
      'desc': 'Chú mèo pixel nằm ngủ đồng hành suốt phiên tập trung.',
    },
    <String, dynamic>{
      'id': 'bo_sach_thu_khoa',
      'name': 'Giá Sách Thủ Khoa',
      'cost': 35,
      'desc': 'Chồng sách tham khảo đặt ngay mép bàn học Solo.',
    },
  ];
  static const int studyCheckinRewardCoins = 8;
  static const int maxStudyCheckinsRewardedPerDay = 4;
  static const int deep60RewardCoins = 15;
  static const int breakSaveRewardCoins = 5;
  static const int groupHeroRewardCoins = 6;
  static const int groupAllPassBonusCoins = 4;

  static const List<CafeQuestDefinition> questCatalog = <CafeQuestDefinition>[
    CafeQuestDefinition(
      id: 'daily_wake_on_time',
      titleVi: 'Dậy đúng giờ sáng',
      descriptionVi: 'Hoàn thành chuông dậy hôm nay để mở bàn Cafe.',
      rewardCoins: 10,
      targetCount: 1,
      isWeekly: false,
    ),
    CafeQuestDefinition(
      id: 'daily_study_checkin',
      titleVi: 'Chăm vào phòng học',
      descriptionVi: 'Hoàn thành 1 phiên tập trung >= 5 phút.',
      rewardCoins: 10,
      targetCount: 1,
      isWeekly: false,
    ),
    CafeQuestDefinition(
      id: 'daily_pact_60',
      titleVi: 'Chốt sổ đề >= 60%',
      descriptionVi: 'Vượt đề chốt sổ 60% hoặc cứu NPC giờ nghỉ.',
      rewardCoins: 12,
      targetCount: 1,
      isWeekly: false,
    ),
    CafeQuestDefinition(
      id: 'weekly_milk_tea_hero',
      titleVi: 'Người gánh bàn Trà Sữa',
      descriptionVi: 'Hoàn tất bàn Quỹ Trà Sữa hoặc Gánh đồng đội (>= 80%).',
      rewardCoins: 25,
      targetCount: 1,
      isWeekly: true,
    ),
  ];

  final int cafeCoins;
  final int stars;
  final int breakTickets;
  final int streakShields;
  final List<String> ownedDecorIds;
  final List<String> equippedDecorIds;
  final CafeCharacterEmotion currentEmotion;
  final String dailyDateKey;
  final String weeklyDateKey;
  final int wakeOnTimeCountToday;
  final int studyCheckinCountToday;
  final int pactSuccessCountToday;
  final int groupHeroCountWeek;
  final List<String> claimedQuestKeys;
  final List<String> awardedEventKeys;
  final bool deep60PactEnabled;
  final bool interval5mPactEnabled;
  final bool milkTeaGroupPactEnabled;
  final List<CafeCoinTransaction> transactions;

  static String formatDayKey(DateTime date) {
    final String y = date.year.toString().padLeft(4, '0');
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String formatWeekKey(DateTime date) {
    final DateTime monday =
        date.subtract(Duration(days: date.weekday - DateTime.monday));
    return 'W-${formatDayKey(monday)}';
  }

  /// Rollover số đếm ngày/tuần khi sang ngày hoặc tuần mới mà vẫn giữ nguyên Xu Cafe.
  CafeEconomyState normalizedForDate(DateTime now) {
    final String todayKey = formatDayKey(now);
    final String weekKey = formatWeekKey(now);
    final bool sameDay = dailyDateKey == todayKey;
    final bool sameWeek = weeklyDateKey == weekKey;
    if (sameDay && sameWeek) return this;
    return copyWith(
      dailyDateKey: todayKey,
      weeklyDateKey: weekKey,
      wakeOnTimeCountToday: sameDay ? wakeOnTimeCountToday : 0,
      studyCheckinCountToday: sameDay ? studyCheckinCountToday : 0,
      pactSuccessCountToday: sameDay ? pactSuccessCountToday : 0,
      groupHeroCountWeek: sameWeek ? groupHeroCountWeek : 0,
    );
  }

  List<CafeQuestViewItem> questItemsAt(DateTime now) {
    final CafeEconomyState normalized = normalizedForDate(now);
    final String dayKey = normalized.dailyDateKey;
    final String weekKey = normalized.weeklyDateKey;

    return questCatalog.map((CafeQuestDefinition q) {
      final String period = q.isWeekly ? weekKey : dayKey;
      final String claimKey = 'quest:$period:${q.id}';
      final int current = switch (q.id) {
        'daily_wake_on_time' => normalized.wakeOnTimeCountToday,
        'daily_study_checkin' => normalized.studyCheckinCountToday,
        'daily_pact_60' => normalized.pactSuccessCountToday,
        'weekly_milk_tea_hero' => normalized.groupHeroCountWeek,
        _ => 0,
      };
      return CafeQuestViewItem(
        definition: q,
        currentCount: current.clamp(0, q.targetCount),
        claimed: normalized.claimedQuestKeys.contains(claimKey),
        claimKey: claimKey,
      );
    }).toList(growable: false);
  }

  CafeEconomyState appendTransaction(CafeCoinTransaction tx) {
    final List<CafeCoinTransaction> next = <CafeCoinTransaction>[
      tx,
      ...transactions,
    ];
    return copyWith(
      transactions: next.take(20).toList(growable: false),
    );
  }

  CafeEconomyState copyWith({
    int? cafeCoins,
    int? stars,
    int? breakTickets,
    int? streakShields,
    List<String>? ownedDecorIds,
    List<String>? equippedDecorIds,
    CafeCharacterEmotion? currentEmotion,
    String? dailyDateKey,
    String? weeklyDateKey,
    int? wakeOnTimeCountToday,
    int? studyCheckinCountToday,
    int? pactSuccessCountToday,
    int? groupHeroCountWeek,
    List<String>? claimedQuestKeys,
    List<String>? awardedEventKeys,
    bool? deep60PactEnabled,
    bool? interval5mPactEnabled,
    bool? milkTeaGroupPactEnabled,
    List<CafeCoinTransaction>? transactions,
  }) {
    return CafeEconomyState(
      cafeCoins: (cafeCoins ?? this.cafeCoins).clamp(0, 999999),
      stars: (stars ?? this.stars).clamp(0, 999999),
      breakTickets:
          (breakTickets ?? this.breakTickets).clamp(0, maxBreakTickets),
      streakShields: (streakShields ?? this.streakShields).clamp(0, 9999),
      ownedDecorIds: ownedDecorIds ?? this.ownedDecorIds,
      equippedDecorIds: equippedDecorIds ?? this.equippedDecorIds,
      currentEmotion: currentEmotion ?? this.currentEmotion,
      dailyDateKey: dailyDateKey ?? this.dailyDateKey,
      weeklyDateKey: weeklyDateKey ?? this.weeklyDateKey,
      wakeOnTimeCountToday: wakeOnTimeCountToday ?? this.wakeOnTimeCountToday,
      studyCheckinCountToday:
          studyCheckinCountToday ?? this.studyCheckinCountToday,
      pactSuccessCountToday:
          pactSuccessCountToday ?? this.pactSuccessCountToday,
      groupHeroCountWeek: groupHeroCountWeek ?? this.groupHeroCountWeek,
      claimedQuestKeys: claimedQuestKeys ?? this.claimedQuestKeys,
      awardedEventKeys: awardedEventKeys ?? this.awardedEventKeys,
      deep60PactEnabled: deep60PactEnabled ?? this.deep60PactEnabled,
      interval5mPactEnabled:
          interval5mPactEnabled ?? this.interval5mPactEnabled,
      milkTeaGroupPactEnabled:
          milkTeaGroupPactEnabled ?? this.milkTeaGroupPactEnabled,
      transactions: transactions ?? this.transactions,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'cafeCoins': cafeCoins,
        'stars': stars,
        'breakTickets': breakTickets,
        'streakShields': streakShields,
        'ownedDecorIds': ownedDecorIds,
        'equippedDecorIds': equippedDecorIds,
        'currentEmotion': currentEmotion.wireValue,
        'dailyDateKey': dailyDateKey,
        'weeklyDateKey': weeklyDateKey,
        'wakeOnTimeCountToday': wakeOnTimeCountToday,
        'studyCheckinCountToday': studyCheckinCountToday,
        'pactSuccessCountToday': pactSuccessCountToday,
        'groupHeroCountWeek': groupHeroCountWeek,
        'claimedQuestKeys': claimedQuestKeys,
        'awardedEventKeys': awardedEventKeys,
        'deep60PactEnabled': deep60PactEnabled,
        'interval5mPactEnabled': interval5mPactEnabled,
        'milkTeaGroupPactEnabled': milkTeaGroupPactEnabled,
        'transactions': transactions.map((CafeCoinTransaction t) => t.toJson()).toList(),
      };

  factory CafeEconomyState.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawClaimed =
        json['claimedQuestKeys'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> rawEvents =
        json['awardedEventKeys'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> rawOwnedDecor =
        json['ownedDecorIds'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> rawEquippedDecor =
        json['equippedDecorIds'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> rawTx =
        json['transactions'] as List<dynamic>? ?? <dynamic>[];
    return CafeEconomyState(
      cafeCoins: ((json['cafeCoins'] as num?)?.toInt() ?? 20).clamp(0, 999999),
      stars: ((json['stars'] as num?)?.toInt() ?? 0).clamp(0, 999999),
      breakTickets:
          ((json['breakTickets'] as num?)?.toInt() ?? 0).clamp(0, maxBreakTickets),
      streakShields:
          ((json['streakShields'] as num?)?.toInt() ?? 0).clamp(0, 9999),
      ownedDecorIds:
          rawOwnedDecor.whereType<String>().toList(growable: false),
      equippedDecorIds:
          rawEquippedDecor.whereType<String>().toList(growable: false),
      currentEmotion:
          CafeCharacterEmotion.fromWire(json['currentEmotion'] as String?),
      dailyDateKey: json['dailyDateKey'] as String? ?? '',
      weeklyDateKey: json['weeklyDateKey'] as String? ?? '',
      wakeOnTimeCountToday:
          (json['wakeOnTimeCountToday'] as num?)?.toInt() ?? 0,
      studyCheckinCountToday:
          (json['studyCheckinCountToday'] as num?)?.toInt() ?? 0,
      pactSuccessCountToday:
          (json['pactSuccessCountToday'] as num?)?.toInt() ?? 0,
      groupHeroCountWeek: (json['groupHeroCountWeek'] as num?)?.toInt() ?? 0,
      claimedQuestKeys:
          rawClaimed.whereType<String>().toList(growable: false),
      awardedEventKeys:
          rawEvents.whereType<String>().toList(growable: false),
      deep60PactEnabled: json['deep60PactEnabled'] as bool? ?? true,
      interval5mPactEnabled: json['interval5mPactEnabled'] as bool? ?? false,
      milkTeaGroupPactEnabled:
          json['milkTeaGroupPactEnabled'] as bool? ?? true,
      transactions: rawTx
          .whereType<Map<String, dynamic>>()
          .map(CafeCoinTransaction.fromJson)
          .toList(growable: false),
    );
  }
}
