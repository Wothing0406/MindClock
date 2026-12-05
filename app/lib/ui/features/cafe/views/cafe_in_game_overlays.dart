import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../domain/cafe/boss_question_pool.dart';
import '../../../../domain/cafe/cafe_playable_roster.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../cafe_palette.dart';

export '../../../../domain/cafe/boss_question_pool.dart';

class CafeMenuItemSpec {
  const CafeMenuItemSpec({
    required this.id,
    required this.nameVi,
    required this.effectVi,
    required this.priceCoins,
    this.healHp = 0,
    this.bonusAtk = 0,
    this.bonusArmor = 0,
  });

  final String id;
  final String nameVi;
  final String effectVi;
  final int priceCoins;
  final int healHp;
  final int bonusAtk;
  final int bonusArmor;

  String get assetPath => 'assets/cafe_v2/items/$id.png';
}

class CafeBossSpec {
  const CafeBossSpec({
    required this.subjectCode,
    required this.subjectNameVi,
    required this.bossNameVi,
    required this.bossSlug,
    required this.mentorSlug,
  });

  final String subjectCode;
  final String subjectNameVi;
  final String bossNameVi;
  final String bossSlug;
  final String mentorSlug;

  List<CafeBossQuestionSpec> get questions =>
      BossDynamicSynthesisEngine.generateBatch(
        subjectCode: subjectCode,
        count: 10,
      );

  String spritePath(String pose) =>
      'assets/cafe_v2/characters/$bossSlug/$pose.png';
}

class CafeGameCatalog {
  const CafeGameCatalog._();

  static const List<CafeMenuItemSpec> baristaMenu = <CafeMenuItemSpec>[
    CafeMenuItemSpec(
      id: 'ca-phe-sua-da',
      nameVi: 'Cà Phê Sữa Đá',
      effectVi: '+15 HP · +8 Sát thương Boss',
      priceCoins: 10,
      healHp: 15,
      bonusAtk: 8,
    ),
    CafeMenuItemSpec(
      id: 'tra-dao-cam-sa',
      nameVi: 'Trà Đào Cam Sả',
      effectVi: '+25 HP hồi phục tỉnh táo',
      priceCoins: 12,
      healHp: 25,
    ),
    CafeMenuItemSpec(
      id: 'banh-mi-cafe',
      nameVi: 'Bánh Mì Kẹp Giòn',
      effectVi: '+30 HP · +10 Giáp',
      priceCoins: 15,
      healHp: 30,
      bonusArmor: 10,
    ),
    CafeMenuItemSpec(
      id: 'tiramisu-cup',
      nameVi: 'Tiramisu Cacao',
      effectVi: '+14 Sát thương tuyệt kỹ',
      priceCoins: 16,
      bonusAtk: 14,
    ),
    CafeMenuItemSpec(
      id: 'combo-morning-tray',
      nameVi: 'Combo Bàn Sáng',
      effectVi: '+35 HP · +18 Sát thương',
      priceCoins: 24,
      healHp: 35,
      bonusAtk: 18,
    ),
    CafeMenuItemSpec(
      id: 'cyan-defense-rune',
      nameVi: 'Ấn Khiên Lam Ngọc',
      effectVi: '+25 Giáp chắn đòn Boss',
      priceCoins: 18,
      bonusArmor: 25,
    ),
  ];

  static const Map<String, CafeBossSpec> bossesBySubject =
      <String, CafeBossSpec>{
    'TOAN': CafeBossSpec(
      subjectCode: 'TOAN',
      subjectNameVi: 'Toán',
      bossNameVi: 'Thống Lĩnh Không Gian Oxyz',
      bossSlug: 'boss-dao-ham',
      mentorSlug: 'thay-kien-toan',
    ),
    'VAT_LY': CafeBossSpec(
      subjectCode: 'VAT_LY',
      subjectNameVi: 'Vật lí',
      bossNameVi: 'Lõi Cảm Ứng Từ Cao Áp',
      bossSlug: 'anh-hai-ly',
      mentorSlug: 'anh-hai-ly',
    ),
    'HOA_HOC': CafeBossSpec(
      subjectCode: 'HOA_HOC',
      subjectNameVi: 'Hóa học',
      bossNameVi: 'Giả Kim Đại Sư Phản Ứng',
      bossSlug: 'boss-phan-ung',
      mentorSlug: 'chi-trang-hoa',
    ),
    'SINH_HOC': CafeBossSpec(
      subjectCode: 'SINH_HOC',
      subjectNameVi: 'Sinh học',
      bossNameVi: 'Chúa Tể Mã Di Truyền Operon',
      bossSlug: 'anh-nam-sinh',
      mentorSlug: 'anh-nam-sinh',
    ),
    'NGU_VAN': CafeBossSpec(
      subjectCode: 'NGU_VAN',
      subjectNameVi: 'Ngữ văn',
      bossNameVi: 'Mê Cung Điển Tích Văn Chương',
      bossSlug: 'ong-hoa-ngu-van',
      mentorSlug: 'ong-hoa-ngu-van',
    ),
    'LICH_SU': CafeBossSpec(
      subjectCode: 'LICH_SU',
      subjectNameVi: 'Lịch sử',
      bossNameVi: 'Chiến Thần Biên Niên Sử',
      bossSlug: 'bac-minh-su',
      mentorSlug: 'bac-minh-su',
    ),
    'DIA_LY': CafeBossSpec(
      subjectCode: 'DIA_LY',
      subjectNameVi: 'Địa lí',
      bossNameVi: 'Đế Chế Khí Áp & Vùng Kinh Tế',
      bossSlug: 'co-ha-dia',
      mentorSlug: 'co-ha-dia',
    ),
    'TIN_HOC': CafeBossSpec(
      subjectCode: 'TIN_HOC',
      subjectNameVi: 'Tin học',
      bossNameVi: 'Kiến Trúc Sư Thuật Toán & AI',
      bossSlug: 'anh-khoa-it',
      mentorSlug: 'anh-khoa-it',
    ),
    'TIENG_ANH': CafeBossSpec(
      subjectCode: 'TIENG_ANH',
      subjectNameVi: 'Tiếng Anh',
      bossNameVi: 'Pháp Sư Học Thuật Ngữ Pháp',
      bossSlug: 'boss-ngu-phap',
      mentorSlug: 'ms-vy-anh',
    ),
    'GDCD': CafeBossSpec(
      subjectCode: 'GDCD',
      subjectNameVi: 'GDKT & PL',
      bossNameVi: 'Phán Quan Kinh Tế & Pháp Chế',
      bossSlug: 'bao-thach-thuc',
      mentorSlug: 'coach-an-dgnl',
    ),
  };

  static CafeBossSpec bossForSubject(String code) =>
      bossesBySubject[code] ?? bossesBySubject['TOAN']!;
}

/// Bảng Menu Order Barista dùng khung gỗ đồng RPG thật (`menu-order-board-frame.png`).
Future<void> showCafeBaristaMenuModal({
  required BuildContext context,
  required int currentCoins,
  required void Function(CafeMenuItemSpec item) onOrderItem,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext ctx) {
      final MindClockTheme mc = ctx.mc;
      return Dialog(
        key: const ValueKey<String>('cafe-barista-menu-dialog'),
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540, maxHeight: 540),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: <Widget>[
                const Positioned.fill(
                  child: ColoredBox(color: CafeStudyPalette.backdropNight),
                ),
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.24,
                    child: Image.asset(
                      'assets/cafe_v2/ui/menu-order-board-frame.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Image.asset(
                            'assets/cafe_v2/items/barista-service-bell.png',
                            width: 30,
                            height: 30,
                            filterQuality: FilterQuality.none,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Quầy Minh Barista · Menu Order',
                              style: mc.sectionTitleStyle.copyWith(
                                color: CafeStudyPalette.hudText,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: CafeStudyPalette.hudSurfaceElevated,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: mc.sunrise),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Image.asset(
                                  'assets/cafe_v2/items/xu-cafe-coin.png',
                                  width: 16,
                                  height: 16,
                                  filterQuality: FilterQuality.none,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$currentCoins Xu',
                                  style: mc.chipLabelStyle.copyWith(
                                    color: mc.sunrise,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: const Icon(
                              Icons.close,
                              color: CafeStudyPalette.hudText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: GridView.builder(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 250,
                            mainAxisExtent: 128,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                          itemCount: CafeGameCatalog.baristaMenu.length,
                          itemBuilder: (_, int index) {
                            final CafeMenuItemSpec item =
                                CafeGameCatalog.baristaMenu[index];
                            return Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: CafeStudyPalette.hudSurface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: CafeStudyPalette.hudBorderSubtle,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Image.asset(
                                        item.assetPath,
                                        width: 36,
                                        height: 36,
                                        filterQuality: FilterQuality.none,
                                        errorBuilder: (_, __, ___) =>
                                            const SizedBox(width: 36, height: 36),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              item.nameVi,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: mc.bodyStrongStyle.copyWith(
                                                color: CafeStudyPalette.hudText,
                                                fontSize: 14,
                                              ),
                                            ),
                                            Text(
                                              item.effectVi,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: mc.captionStyle.copyWith(
                                                color: CafeStudyPalette.hudTextMuted,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      key: ValueKey<String>(
                                          'barista-buy-${item.id}'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: mc.sunrise,
                                        foregroundColor: CafeStudyPalette.studyInk,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () {
                                        Navigator.of(ctx).pop();
                                        onOrderItem(item);
                                      },
                                      child: Text(
                                        'Gọi món (${item.priceCoins} Xu)',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Overlay Loading Vào Trận VS (`match-vs-crest.png`).
class CafeVsLoadingBanner extends StatelessWidget {
  const CafeVsLoadingBanner({
    super.key,
    required this.hero,
    required this.boss,
    required this.stageLevel,
    required this.onSkip,
  });

  final CafePlayableCharacter hero;
  final CafeBossSpec boss;
  final int stageLevel;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return ColoredBox(
      key: const ValueKey<String>('cafe-vs-loading-overlay'),
      color: CafeStudyPalette.hudSurfaceTranslucent,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Ải $stageLevel · Môn ${boss.subjectNameVi}',
                style: mc.chipLabelStyle.copyWith(color: mc.sunrise),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Column(
                    children: <Widget>[
                      Image.asset(
                        hero.portraitAssetPath,
                        width: 68,
                        height: 68,
                        filterQuality: FilterQuality.none,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hero.nameVi,
                        style: mc.bodyStrongStyle.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Image.asset(
                    'assets/cafe_v2/ui/match-vs-crest.png',
                    width: 64,
                    height: 64,
                    filterQuality: FilterQuality.none,
                    errorBuilder: (_, __, ___) => Text(
                      'VS',
                      style: mc.screenTitleStyle.copyWith(color: mc.sunrise),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    children: <Widget>[
                      Image.asset(
                        boss.spritePath('idle-0'),
                        width: 68,
                        height: 68,
                        filterQuality: FilterQuality.none,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        boss.bossNameVi,
                        style: mc.bodyStrongStyle.copyWith(
                          color: const Color(0xFFFF8F8F),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: onSkip,
                child: Text(
                  'Bấm vào trận ngay →',
                  style: mc.chipLabelStyle.copyWith(color: Colors.white70),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Khung Kết quả Chiến thắng / Vượt ải 1–3 Sao (`victory-banner-frame.png` / `defeat-banner-frame.png`).
class CafeStageResultOverlay extends StatelessWidget {
  const CafeStageResultOverlay({
    super.key,
    required this.victory,
    required this.stageLevel,
    required this.stars,
    required this.rewardCoins,
    required this.bossNameVi,
    required this.onNextStage,
    required this.onCloseToCafe,
  });

  final bool victory;
  final int stageLevel;
  final int stars;
  final int rewardCoins;
  final String bossNameVi;
  final VoidCallback onNextStage;
  final VoidCallback onCloseToCafe;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return ColoredBox(
      key: const ValueKey<String>('cafe-stage-result-overlay'),
      color: CafeStudyPalette.hudSurfaceTranslucent,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Container(
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CafeStudyPalette.hudSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: victory ? mc.sunrise : mc.error,
                width: 2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Image.asset(
                  victory
                      ? 'assets/cafe_v2/ui/victory-banner-frame.png'
                      : 'assets/cafe_v2/ui/defeat-banner-frame.png',
                  height: 62,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 6),
                Text(
                  victory
                      ? 'VƯỢT ẢI $stageLevel THÀNH CÔNG!'
                      : 'CHƯA HẠ ĐƯỢC BOSS ẢI $stageLevel',
                  textAlign: TextAlign.center,
                  style: mc.sectionTitleStyle.copyWith(color: mc.sunrise),
                ),
                const SizedBox(height: 4),
                Text(
                  victory
                      ? '${"★" * stars}${"☆" * (3 - stars)} · Hạ $bossNameVi · +$rewardCoins Xu Cafe'
                      : 'Uống thêm Cà phê / Trà đào ở Quầy Barista để tăng Giáp & ATK nhé!',
                  textAlign: TextAlign.center,
                  style: mc.captionStyle.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    MindClockButton(
                      key: const ValueKey<String>('cafe-boss-next-stage-btn'),
                      label: victory ? 'Ải Tiếp Theo →' : 'Thử Lại Ải Này',
                      expand: false,
                      onPressed: onNextStage,
                    ),
                    MindClockButton(
                      label: 'Về Sảnh Cafe',
                      variant: MindClockButtonVariant.secondary,
                      expand: false,
                      onPressed: onCloseToCafe,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showCafeHeroRosterModal({
  required BuildContext context,
  required String selectedHeroId,
  required ValueChanged<CafePlayableCharacter> onSelectHero,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext ctx) {
      final MindClockTheme mc = ctx.mc;
      return Dialog(
        key: const ValueKey<String>('cafe-hero-roster-dialog'),
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 540),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CafeStudyPalette.backdropNight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: CafeStudyPalette.hudBorderSubtle,
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Chọn Nhân Vật Đồng Hành (14 Tướng)',
                        style: mc.sectionTitleStyle.copyWith(
                          color: CafeStudyPalette.hudText,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close, color: Colors.white70),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: GridView.builder(
                    key: const ValueKey<String>('cafe-lobby-roster-card'),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 165,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 0.92,
                    ),
                    itemCount: CafePlayableRoster.playableCharacters.length,
                    itemBuilder: (_, int i) {
                      final CafePlayableCharacter c =
                          CafePlayableRoster.playableCharacters[i];
                      final bool selected = c.id == selectedHeroId;
                      return Material(
                        key: ValueKey<String>('cafe-lobby-char-${c.id}'),
                        color: selected
                            ? CafeStudyPalette.hudSurfaceElevated
                            : CafeStudyPalette.hudSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: selected
                                ? mc.sunrise
                                : CafeStudyPalette.hudBorderSubtle,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            onSelectHero(c);
                            Navigator.of(ctx).pop();
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Image.asset(
                                  c.portraitAssetPath,
                                  width: 48,
                                  height: 48,
                                  filterQuality: FilterQuality.none,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox(height: 48),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  c.shortLabelVi,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: CafeStudyPalette.hudText,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  c.skill1NameVi,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: CafeStudyPalette.hudTextMuted,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Thành viên trong Tổ Đội Boss Raid 16-Bit (Solo hoặc Co-op 2–4 người — `T138`).
class CafeRaidPartyMemberState {
  CafeRaidPartyMemberState({
    required this.alias,
    required this.heroId,
    required this.roleVi,
    this.hp = 100,
    this.maxHp = 100,
    this.mp = 40,
    this.maxMp = 100,
    this.baseAtk = 40,
    this.isReady = false,
    this.isBotCompanion = false,
    this.isEmptySlot = false,
  });

  final String alias;
  final String heroId;
  final String roleVi;
  int hp;
  final int maxHp;
  int mp;
  final int maxMp;
  final int baseAtk;
  bool isReady;
  final bool isBotCompanion;
  final bool isEmptySlot;
}

/// Màn hình Tổ Đội Boss Raid 16-Bit (Co-op 2–4 & Solo) + Đấu Nhóm Thời Gian Thực (`1v1 / 2v2 / 3v3` — `T138`).
class CafeRpgBattleAndTeamPvpDialog extends StatefulWidget {
  const CafeRpgBattleAndTeamPvpDialog({
    super.key,
    this.initialSubjectCode = 'TOAN',
    this.initialTab = 0,
    this.bossLevel = 2,
    this.fastCritOverride,
    this.bossBatchFetcher,
  });

  final String initialSubjectCode;
  final int initialTab; // 0 = Boss Raid Co-op/Solo, 1 = Team PvP 1v1/2v2/3v3
  final int bossLevel;
  final bool? fastCritOverride;
  final BossBatchFetcher? bossBatchFetcher;

  @override
  State<CafeRpgBattleAndTeamPvpDialog> createState() =>
      _CafeRpgBattleAndTeamPvpDialogState();
}

class _CafeRpgBattleAndTeamPvpDialogState
    extends State<CafeRpgBattleAndTeamPvpDialog> {
  late int _activeTab;
  late String _subjectCode;

  // --- Boss Raid 16-Bit State ---
  int _partySize = 1; // Mặc định Đánh Đơn 1 mình (không tự chèn Bot khi chưa mời); 2..4 = Co-op
  bool _includeAiAllies = false;
  bool _inRaidBattle = false;
  late int _bossMaxHp;
  late int _bossHp;
  int _partyCombo = 0;
  int _raidQuestionCount = 0;
  late final BossQuestionPoolController _bossPool;
  late final BossQuestionPoolController _pvpPool;
  bool _armedUltimate = false;
  String _combatFeedVi =
      'Chọn môn/Boss -> Mời Tổ đội 2–4 người -> Sẵn sàng -> Xuất trận!';
  String _lastVisualEvent = 'IDLE';
  bool _aoeWarningActive = true;
  bool _shieldEvadeActive = false;
  late List<CafeRaidPartyMemberState> _party;
  DateTime _questionOpenedAt = DateTime.now();

  // --- Team PvP (1v1 / 2v2 / 3v3) State ---
  String _pvpFormat = '2v2';
  bool _inPvpRace = false;
  bool _pvpFinished = false;
  int _pvpQuestionIdx = 0;
  int _alphaScore = 0;
  int _omegaScore = 0;
  String _pvpRewardSummaryVi = '';
  int _bossAnimTick = 0;
  Timer? _bossAnimTimer;

  static Color _bossElementColor(String code) {
    switch (code.trim().toUpperCase()) {
      case 'TOAN':
        return const Color(0xFF2DD4BF);
      case 'VAT_LY':
        return const Color(0xFF38BDF8);
      case 'HOA_HOC':
        return const Color(0xFFC084FC);
      case 'SINH_HOC':
        return const Color(0xFF4ADE80);
      case 'NGU_VAN':
        return const Color(0xFFFBBF24);
      case 'LICH_SU':
        return const Color(0xFFFB7185);
      case 'DIA_LY':
        return const Color(0xFF22D3EE);
      case 'TIN_HOC':
        return const Color(0xFF34D399);
      case 'TIENG_ANH':
        return const Color(0xFFFB923C);
      default:
        return const Color(0xFFF4B95F);
    }
  }

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
    _subjectCode = widget.initialSubjectCode;
    final bool keepFirstZero =
        widget.fastCritOverride == true && widget.bossBatchFetcher == null;
    _bossPool = BossQuestionPoolController(
      subjectCode: _subjectCode,
      bossLevel: widget.bossLevel,
      batchFetcher: widget.bossBatchFetcher,
      forceFirstIndexZeroForTest: keepFirstZero,
    );
    _pvpPool = BossQuestionPoolController(
      subjectCode: _subjectCode,
      bossLevel: widget.bossLevel,
      batchFetcher: widget.bossBatchFetcher,
      forceFirstIndexZeroForTest: keepFirstZero,
    );
    _rebuildRaidLobby();
    _bossAnimTimer = Timer.periodic(const Duration(milliseconds: 520), (_) {
      if (!mounted) return;
      setState(() {
        _bossAnimTick = (_bossAnimTick + 1) % 16;
      });
    });
  }

  @override
  void dispose() {
    _bossAnimTimer?.cancel();
    super.dispose();
  }

  void _rebuildRaidLobby() {
    final int scaleHp =
        _partySize == 1 ? 130 : (_partySize == 2 ? 190 : (_partySize == 3 ? 240 : 290));
    _bossMaxHp = scaleHp + (widget.bossLevel - 1) * 30;
    _bossHp = _bossMaxHp;
    _partyCombo = 0;
    _raidQuestionCount = 0;
    _inRaidBattle = false;
    _armedUltimate = false;
    _lastVisualEvent = 'IDLE';
    _aoeWarningActive = true;
    _shieldEvadeActive = false;
    _bossPool.switchSubject(
      _subjectCode,
      bossLevel: widget.bossLevel,
      onBatchArrived: () {
        if (mounted) setState(() {});
      },
    );
    _pvpPool.switchSubject(
      _subjectCode,
      bossLevel: widget.bossLevel,
      onBatchArrived: () {
        if (mounted) setState(() {});
      },
    );
    _party = <CafeRaidPartyMemberState>[
      CafeRaidPartyMemberState(
        alias: 'Đội trưởng (Bạn)',
        heroId: 'an-nhien',
        roleVi: 'Kiếm Sư Tốc Độ',
        baseAtk: 46,
        isReady: false,
      ),
      if (_partySize >= 2)
        _includeAiAllies
            ? CafeRaidPartyMemberState(
                alias: 'Gia Huy [AI]',
                heroId: 'gia-huy',
                roleVi: 'Hộ Vệ Giáp Sắt · AI Đồng hành',
                hp: 115,
                maxHp: 115,
                baseAtk: 34,
                isReady: true,
                isBotCompanion: true,
              )
            : CafeRaidPartyMemberState(
                alias: 'Vị trí #2 · Trống',
                heroId: '',
                roleVi: 'Chờ mời bạn bè hoặc bật + Ghép AI Đồng hành',
                baseAtk: 0,
                isReady: false,
                isEmptySlot: true,
              ),
      if (_partySize >= 3)
        _includeAiAllies
            ? CafeRaidPartyMemberState(
                alias: 'Linh Bạn Học [AI]',
                heroId: 'linh-ban-hoc',
                roleVi: 'Pháp Sư Giải Đề · AI Đồng hành',
                hp: 95,
                maxHp: 95,
                baseAtk: 38,
                isReady: true,
                isBotCompanion: true,
              )
            : CafeRaidPartyMemberState(
                alias: 'Vị trí #3 · Trống',
                heroId: '',
                roleVi: 'Chờ mời bạn bè hoặc bật + Ghép AI Đồng hành',
                baseAtk: 0,
                isReady: false,
                isEmptySlot: true,
              ),
      if (_partySize >= 4)
        _includeAiAllies
            ? CafeRaidPartyMemberState(
                alias: 'Minh Khôi [AI]',
                heroId: 'khoi-chuyen-sinh',
                roleVi: 'Chiến Thuật Gia · AI Đồng hành',
                hp: 105,
                maxHp: 105,
                baseAtk: 36,
                isReady: true,
                isBotCompanion: true,
              )
            : CafeRaidPartyMemberState(
                alias: 'Vị trí #4 · Trống',
                heroId: '',
                roleVi: 'Chờ mời bạn bè hoặc bật + Ghép AI Đồng hành',
                baseAtk: 0,
                isReady: false,
                isEmptySlot: true,
              ),
    ];
  }

  bool get _allPartyReady =>
      _party.isNotEmpty &&
      _party.every((CafeRaidPartyMemberState m) => m.isReady && !m.isEmptySlot);

  void _handleDodgeAoe() {
    setState(() {
      _shieldEvadeActive = true;
      _aoeWarningActive = false;
      _lastVisualEvent = 'DODGE_SHIELD';
      _combatFeedVi =
          'LƯỚT NÉ + KHIÊN CHẮN! Đã thoát khỏi Vòng Đỏ Đập Đất của Đại Boss (0 sát thương)!';
    });
  }

  void _handleRaidAnswer(int chosenIndex) {
    final CafeBossQuestionSpec q = _bossPool.currentQuestion;
    final bool isOk = chosenIndex == q.correctIndex;
    final int elapsedMs = DateTime.now().difference(_questionOpenedAt).inMilliseconds;
    final bool isCrit =
        isOk && (widget.fastCritOverride ?? (elapsedMs <= 18000));

    setState(() {
      final CafeRaidPartyMemberState leader = _party.first;
      if (isOk) {
        _partyCombo += 1;
        bool didUlt = false;
        if (_armedUltimate && leader.mp >= 100) {
          didUlt = true;
          leader.mp = 0;
          for (final CafeRaidPartyMemberState m in _party) {
            if (m.hp > 0) m.hp = (m.hp + 12).clamp(0, m.maxHp);
          }
        } else {
          leader.mp = (leader.mp + (isCrit ? 35 : 30)).clamp(0, leader.maxMp);
        }
        _armedUltimate = false;
        final double mult = (isCrit ? 1.5 : 1.0) *
            (didUlt ? 2.0 : 1.0) *
            (1.0 + (_partyCombo - 1) * 0.14);
        final int allyBonus = (_party.length - 1) * 16;
        final int dmg = (leader.baseAtk * mult).round() + allyBonus;
        _bossHp = (_bossHp - dmg).clamp(0, _bossMaxHp);
        final bool interruptedAoe = _aoeWarningActive;
        _aoeWarningActive = false;
        _shieldEvadeActive = false;
        _lastVisualEvent = 'CRIT_SLASH';
        _combatFeedVi =
            '${interruptedAoe ? "PHÁ CHIÊU + " : ""}${didUlt ? "TUYỆT KỸ TỔ ĐỘI 2.0x" : (isCrit ? "ĐÒN CHÍ MẠNG CRIT 1.5x" : "Đòn đánh chuẩn")}! -$dmg HP Boss · Chuỗi Combo x$_partyCombo!';
      } else {
        final int lostCombo = _partyCombo;
        _partyCombo = 0;
        final int counter = _shieldEvadeActive ? 0 : (18 + widget.bossLevel * 3);
        for (final CafeRaidPartyMemberState m in _party) {
          m.hp = (m.hp - counter).clamp(0, m.maxHp);
        }
        _aoeWarningActive = true;
        _shieldEvadeActive = false;
        _lastVisualEvent = 'BOSS_COUNTER';
        _combatFeedVi =
            'BOSS PHẢN ĐÒN! Trả lời sai làm mất Combo x$lostCombo & trừ -$counter HP cả đội!';
      }
      _raidQuestionCount += 1;
      _bossPool.advanceToNextQuestion(onBatchArrived: () {
        if (mounted) setState(() {});
      });
      _questionOpenedAt = DateTime.now();
    });
  }

  void _handlePvpAnswer(int chosenIndex) {
    final CafeBossQuestionSpec q = _pvpPool.currentQuestion;
    final bool isOk = chosenIndex == q.correctIndex;
    final int elapsedMs =
        DateTime.now().difference(_questionOpenedAt).inMilliseconds;
    final int accPts = isOk ? 100 : 0;
    final int spdPts =
        isOk ? (40 * (1.0 - (elapsedMs / 45000.0)).clamp(0.15, 1.0)).round() : 0;
    final int teamSize = int.parse(_pvpFormat[0]);

    setState(() {
      _alphaScore += (accPts + spdPts) + (teamSize - 1) * 115;
      _omegaScore += teamSize * 95;
      if (_pvpQuestionIdx + 1 >= 2) {
        _pvpFinished = true;
        final bool alphaWon = _alphaScore >= _omegaScore;
        _pvpRewardSummaryVi = alphaWon
            ? 'ĐỘI ĐỎ · ALPHA CHIẾN THẮNG ($_alphaScore vs $_omegaScore điểm)! Chia thưởng: +55 EXP · +32 Xu · Vật phẩm [Trà Đào Hồi Sức 16-Bit]!'
            : 'ĐỘI XANH · OMEGA THẮNG ($_omegaScore vs $_alphaScore điểm)! Thưởng nỗ lực: +25 EXP · +16 Xu!';
      } else {
        _pvpQuestionIdx += 1;
        _pvpPool.advanceToNextQuestion(onBatchArrived: () {
          if (mounted) setState(() {});
        });
        _questionOpenedAt = DateTime.now();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final CafeBossSpec boss = CafeGameCatalog.bossForSubject(_subjectCode);
    return Dialog(
      key: const ValueKey<String>('cafe-rpg-battle-dialog'),
      backgroundColor: CafeStudyPalette.backdropNight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(
          color: CafeStudyPalette.hudBorderSubtle,
          width: 1.5,
        ),
      ),
      insetPadding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    ChoiceChip(
                      key: const ValueKey<String>('rpg-tab-boss-raid'),
                      backgroundColor: CafeStudyPalette.hudSurface,
                      selectedColor: CafeStudyPalette.sunriseGold,
                      side: const BorderSide(
                        color: CafeStudyPalette.hudBorderSubtle,
                      ),
                      label: Text(
                        'Tổ Đội Săn Boss (1–4)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _activeTab == 0
                              ? CafeStudyPalette.studyInk
                              : CafeStudyPalette.hudText,
                        ),
                      ),
                      selected: _activeTab == 0,
                      onSelected: (_) => setState(() => _activeTab = 0),
                    ),
                    ChoiceChip(
                      key: const ValueKey<String>('rpg-tab-team-pvp'),
                      backgroundColor: CafeStudyPalette.hudSurface,
                      selectedColor: CafeStudyPalette.sunriseGold,
                      side: const BorderSide(
                        color: CafeStudyPalette.hudBorderSubtle,
                      ),
                      label: Text(
                        'Đấu Nhóm 1v1 / 2v2 / 3v3',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _activeTab == 1
                              ? CafeStudyPalette.studyInk
                              : CafeStudyPalette.hudText,
                        ),
                      ),
                      selected: _activeTab == 1,
                      onSelected: (_) => setState(() => _activeTab = 1),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close,
                        color: CafeStudyPalette.hudText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Chọn nhanh Môn học trước khi vào phòng:',
                  style: TextStyle(
                    color: CafeStudyPalette.sunriseGold,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: CafeGameCatalog.bossesBySubject.keys
                      .map(
                        (String code) => ChoiceChip(
                          key: ValueKey<String>('rpg-subject-$code'),
                          backgroundColor: CafeStudyPalette.hudSurface,
                          selectedColor: CafeStudyPalette.studyTeal,
                          side: BorderSide(
                            color: _subjectCode == code
                                ? CafeStudyPalette.studyTealBright
                                : CafeStudyPalette.hudBorderSubtle,
                          ),
                          label: Text(
                            CafeGameCatalog.bossForSubject(code).subjectNameVi,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _subjectCode == code
                                  ? Colors.white
                                  : CafeStudyPalette.hudText,
                            ),
                          ),
                          selected: _subjectCode == code,
                          onSelected: (_) => setState(() {
                            _subjectCode = code;
                            _rebuildRaidLobby();
                          }),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                if (_activeTab == 0)
                  _buildRaidView(mc, boss)
                else
                  _buildTeamPvpView(mc, boss),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRaidView(MindClockTheme mc, CafeBossSpec boss) {
    if (!_inRaidBattle) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'PHÒNG TỔ ĐỘI SĂN BOSS — ${boss.bossNameVi} (HP $_bossMaxHp)',
            style: mc.sectionTitleStyle.copyWith(color: mc.sunrise),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <int>[1, 2, 3, 4]
                .map(
                  (int sz) => ChoiceChip(
                    key: ValueKey<String>('raid-party-size-$sz'),
                    backgroundColor: CafeStudyPalette.hudSurface,
                    selectedColor: CafeStudyPalette.sunriseGold,
                    side: const BorderSide(
                      color: CafeStudyPalette.hudBorderSubtle,
                    ),
                    label: Text(
                      sz == 1 ? 'Solo (1)' : 'Tổ đội $sz người',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _partySize == sz
                            ? CafeStudyPalette.studyInk
                            : CafeStudyPalette.hudText,
                      ),
                    ),
                    selected: _partySize == sz,
                    onSelected: (_) => setState(() {
                      _partySize = sz;
                      _rebuildRaidLobby();
                    }),
                  ),
                )
                .toList(),
          ),
          if (_partySize >= 2) ...<Widget>[
            const SizedBox(height: 8),
            ActionChip(
              key: const ValueKey<String>('raid-ai-allies-toggle'),
              backgroundColor: _includeAiAllies
                  ? CafeStudyPalette.studyTeal
                  : CafeStudyPalette.hudSurfaceElevated,
              side: BorderSide(
                color: _includeAiAllies
                    ? CafeStudyPalette.studyTealBright
                    : CafeStudyPalette.hudBorderSubtle,
              ),
              label: Text(
                _includeAiAllies
                    ? 'Đã ghép AI Đồng hành (Bấm tắt)'
                    : '+ Ghép AI Đồng hành (${_partySize - 1} Bot)',
                style: const TextStyle(
                  color: CafeStudyPalette.hudText,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              onPressed: () => setState(() {
                _includeAiAllies = !_includeAiAllies;
                _rebuildRaidLobby();
              }),
            ),
          ],
          const SizedBox(height: 10),
          for (int i = 0; i < _party.length; i++)
            Container(
              key: ValueKey<String>('raid-member-card-$i'),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _party[i].isEmptySlot
                    ? CafeStudyPalette.backdropNight
                    : CafeStudyPalette.hudSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _party[i].isReady
                      ? CafeStudyPalette.studyTealBright
                      : CafeStudyPalette.hudBorderSubtle,
                ),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _party[i].isEmptySlot
                          ? '${_party[i].alias} · ${_party[i].roleVi}'
                          : '${_party[i].alias} · ${_party[i].roleVi} (HP ${_party[i].hp}/${_party[i].maxHp} · MP ${_party[i].mp}/100)',
                      style: TextStyle(
                        color: _party[i].isEmptySlot
                            ? CafeStudyPalette.hudTextMuted
                            : CafeStudyPalette.hudText,
                      ),
                    ),
                  ),
                  Text(
                    _party[i].isEmptySlot
                        ? 'CHỜ BẠN'
                        : (_party[i].isReady ? 'SẴN SÀNG' : 'CHƯA SẴN SÀNG'),
                    style: TextStyle(
                      color: _party[i].isEmptySlot
                          ? CafeStudyPalette.hudTextMuted
                          : (_party[i].isReady
                              ? CafeStudyPalette.studyTealBright
                              : CafeStudyPalette.sunriseGold),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              ElevatedButton(
                key: const ValueKey<String>('raid-ready-toggle-btn'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(150, 48),
                  backgroundColor: CafeStudyPalette.hudSurfaceElevated,
                  foregroundColor: CafeStudyPalette.hudText,
                  side: const BorderSide(
                    color: CafeStudyPalette.hudBorderWarm,
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => setState(() {
                  _party.first.isReady = !_party.first.isReady;
                }),
                child: Text(
                  _party.first.isReady ? 'Hủy Sẵn sàng' : 'Bấm Sẵn sàng',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              ElevatedButton(
                key: const ValueKey<String>('raid-start-battle-btn'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(220, 48),
                  backgroundColor: CafeStudyPalette.studyTeal,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: CafeStudyPalette.hudSurface,
                  disabledForegroundColor: CafeStudyPalette.hudTextMuted,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _allPartyReady
                    ? () => setState(() {
                          _inRaidBattle = true;
                          _questionOpenedAt = DateTime.now();
                        })
                    : null,
                child: const Text(
                  'Vào Màn Chiến Đấu Chính Thức',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
      );
    }

    final CafeBossQuestionSpec curQ = _bossPool.currentQuestion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Container(
              key: const ValueKey<String>('raid-question-scope-badge'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: CafeStudyPalette.studyTeal,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: CafeStudyPalette.studyTealBright,
                  width: 1.0,
                ),
              ),
              child: Text(
                curQ.scopeBadgeVi.isNotEmpty
                    ? curQ.scopeBadgeVi
                    : '${boss.subjectNameVi} 12 • Mức: Vận dụng',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              'Câu #${_raidQuestionCount + 1} · Còn ${_bossPool.remainingUnaskedCount} câu chưa hỏi${curQ.isAiGenerated ? " · Gemini AI" : ""}',
              style: const TextStyle(
                color: CafeStudyPalette.hudTextMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                key: const ValueKey<String>('raid-boss-hp-label'),
                '${boss.bossNameVi} — HP: $_bossHp / $_bossMaxHp',
                style: mc.sectionTitleStyle.copyWith(
                  color: CafeStudyPalette.sunriseGold,
                ),
              ),
            ),
            Text(
              key: const ValueKey<String>('raid-combo-label'),
              'COMBO x$_partyCombo',
              style: const TextStyle(
                color: CafeStudyPalette.studyTealBright,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: _bossHp / _bossMaxHp,
          minHeight: 10,
          color: CafeStudyPalette.alertCoral,
          backgroundColor: CafeStudyPalette.hudSurfaceElevated,
        ),
        const SizedBox(height: 8),
        // Sân Khấu Đánh Boss 16-Bit Trực Tiếp Trên Map (Focus Midnight Indigo + Hào quang dịu mắt theo môn)
        Container(
          key: const ValueKey<String>('raid-live-arena-stage'),
          width: double.infinity,
          height: 204,
          decoration: BoxDecoration(
            color: CafeStudyPalette.hudSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _lastVisualEvent == 'BOSS_COUNTER'
                  ? CafeStudyPalette.alertCoral
                  : (_lastVisualEvent == 'CRIT_SLASH'
                      ? CafeStudyPalette.sunriseGold
                      : CafeStudyPalette.hudBorderSubtle),
              width: 2,
            ),
            image: const DecorationImage(
              image: AssetImage('assets/cafe_v2/maps/boss-arena.png'),
              fit: BoxFit.cover,
              opacity: 0.62,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              // Vầng hào quang nguyên tố riêng theo từng môn
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 126 + (_bossAnimTick % 2) * 10.0,
                height: 126 + (_bossAnimTick % 2) * 10.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _bossElementColor(_subjectCode).withValues(alpha: 0.16),
                  border: Border.all(
                    color:
                        _bossElementColor(_subjectCode).withValues(alpha: 0.72),
                    width: 2.2,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: _bossElementColor(_subjectCode)
                          .withValues(alpha: 0.42),
                      blurRadius: 24,
                      spreadRadius: 3,
                    ),
                  ],
                ),
              ),
              if (_aoeWarningActive)
                Positioned(
                  bottom: 18,
                  child: Container(
                    key: const ValueKey<String>('raid-aoe-telegraph-zone'),
                    width: 210,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.redAccent, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'VÒNG ĐỎ BOSS ĐẬP ĐẤT — NÉ RA!',
                      style: TextStyle(
                        color: Color(0xFFFFD6D6),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeInOut,
                top: (_lastVisualEvent == 'BOSS_COUNTER' ? 24.0 : 12.0) +
                    math.sin(_bossAnimTick * 0.7) * 5.0,
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 160),
                  scale: _lastVisualEvent == 'CRIT_SLASH' ? 0.94 : 1.0,
                  child: ColorFiltered(
                    colorFilter: _lastVisualEvent == 'CRIT_SLASH'
                        ? const ColorFilter.mode(
                            Color(0x66FFE066),
                            BlendMode.srcATop,
                          )
                        : const ColorFilter.mode(
                            Colors.transparent,
                            BlendMode.dst,
                          ),
                    child: Image.asset(
                      boss.spritePath(
                        _lastVisualEvent == 'BOSS_COUNTER' ||
                                _bossAnimTick % 4 == 0
                            ? 'cast-${_bossAnimTick % 2}'
                            : 'idle-${_bossAnimTick % 4}',
                      ),
                      key: const ValueKey<String>('raid-titan-boss-sprite'),
                      height: 104,
                      filterQuality: FilterQuality.none,
                      errorBuilder:
                          (BuildContext ctx, Object err, StackTrace? st) =>
                              Image.asset(
                        'assets/cafe_v2/bosses/titan-raid-boss.png',
                        height: 104,
                        filterQuality: FilterQuality.none,
                      ),
                    ),
                  ),
                ),
              ),
              if (_lastVisualEvent != 'IDLE')
                Positioned(
                  top: 8,
                  right: 10,
                  child: Container(
                    key: const ValueKey<String>('raid-live-fx-banner'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: CafeStudyPalette.hudSurfaceTranslucent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _lastVisualEvent == 'BOSS_COUNTER'
                            ? CafeStudyPalette.alertCoral
                            : CafeStudyPalette.studyTealBright,
                      ),
                    ),
                    child: Text(
                      _lastVisualEvent == 'CRIT_SLASH'
                          ? 'TIA SÁNG TỔ ĐỘI + CHÉM CRIT!'
                          : (_lastVisualEvent == 'BOSS_COUNTER'
                              ? 'ĐẠI BOSS CHỒM XUỐNG PHẢN ĐÒN!'
                              : 'KHIÊN LƯỚT NÉ VÒNG ĐỎ!'),
                      style: TextStyle(
                        color: _lastVisualEvent == 'BOSS_COUNTER'
                            ? const Color(0xFFFF9EA8)
                            : CafeStudyPalette.sunriseGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 6,
                child: Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  spacing: 8,
                  runSpacing: 6,
                  children: _party
                      .map(
                        (CafeRaidPartyMemberState m) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: CafeStudyPalette.hudSurfaceTranslucent,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _shieldEvadeActive
                                  ? CafeStudyPalette.studyTealBright
                                  : CafeStudyPalette.hudBorderSubtle,
                            ),
                          ),
                          child: Text(
                            '${m.alias}: HP ${m.hp}/${m.maxHp} · MP ${m.mp}',
                            style: const TextStyle(
                              color: CafeStudyPalette.hudText,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            OutlinedButton(
              key: const ValueKey<String>('raid-dodge-aoe-btn'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(180, 48),
                backgroundColor: CafeStudyPalette.hudSurface,
                foregroundColor: CafeStudyPalette.hudText,
                side: const BorderSide(
                  color: CafeStudyPalette.hudBorderSubtle,
                  width: 1.2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _bossHp > 0 ? _handleDodgeAoe : null,
              child: Text(
                _shieldEvadeActive
                    ? 'Đang bật Khiên Né Vòng Đỏ'
                    : 'Lướt Né / Khiên Đỡ Vòng Đỏ',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (_party.first.mp >= 100)
              ElevatedButton(
                key: const ValueKey<String>('raid-ultimate-btn'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(200, 48),
                  backgroundColor: CafeStudyPalette.sunriseGold,
                  foregroundColor: CafeStudyPalette.studyInk,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () =>
                    setState(() => _armedUltimate = !_armedUltimate),
                child: Text(
                  _armedUltimate
                      ? 'ĐÃ BẬT TUYỆT KỸ 2.0x!'
                      : 'Kích hoạt Tuyệt Kỹ Tổ Đội (100 MP)',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          key: const ValueKey<String>('raid-combat-feed'),
          _combatFeedVi,
          style: const TextStyle(
            color: CafeStudyPalette.sunriseGold,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          key: const ValueKey<String>('raid-bottom-question-dock'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: CafeStudyPalette.studyPaper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: CafeStudyPalette.studyTeal,
              width: 1.4,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                curQ.promptVi,
                style: const TextStyle(
                  color: CafeStudyPalette.studyInk,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Column(
                children: <Widget>[
                  for (int i = 0; i < curQ.options.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                          bottom: i == curQ.options.length - 1 ? 0 : 10),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          key: ValueKey<String>('raid-answer-option-$i'),
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            minimumSize: const Size.fromHeight(48),
                            backgroundColor: CafeStudyPalette.studyCard,
                            foregroundColor: CafeStudyPalette.studyInk,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            side: const BorderSide(
                              color: CafeStudyPalette.studyOutline,
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed:
                              _bossHp > 0 ? () => _handleRaidAnswer(i) : null,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${<String>["A", "B", "C", "D"][i % 4]}. ${curQ.options[i]}',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTeamPvpView(MindClockTheme mc, CafeBossSpec boss) {
    final CafeBossQuestionSpec curQ = _pvpPool.currentQuestion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          key: const ValueKey<String>('team-pvp-scope-badge'),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: CafeStudyPalette.studyTeal,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: CafeStudyPalette.studyTealBright,
              width: 1.0,
            ),
          ),
          child: Text(
            curQ.scopeBadgeVi.isNotEmpty
                ? curQ.scopeBadgeVi
                : '${boss.subjectNameVi} 12 • Mức: Vận dụng',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <String>['1v1', '2v2', '3v3']
              .map(
                (String fmt) => ChoiceChip(
                  key: ValueKey<String>('team-pvp-format-$fmt'),
                  backgroundColor: CafeStudyPalette.hudSurface,
                  selectedColor: CafeStudyPalette.sunriseGold,
                  side: const BorderSide(
                    color: CafeStudyPalette.hudBorderSubtle,
                  ),
                  label: Text(
                    'Đấu $fmt',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _pvpFormat == fmt
                          ? CafeStudyPalette.studyInk
                          : CafeStudyPalette.hudText,
                    ),
                  ),
                  selected: _pvpFormat == fmt,
                  onSelected: !_inPvpRace
                      ? (_) => setState(() => _pvpFormat = fmt)
                      : null,
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 10),
        Text(
          key: const ValueKey<String>('team-pvp-scoreboard'),
          'Đội Đỏ Alpha: $_alphaScore điểm  | VS |  Đội Xanh Omega: $_omegaScore điểm (Chính xác + Tốc độ)',
          style: mc.sectionTitleStyle.copyWith(
            color: CafeStudyPalette.sunriseGold,
          ),
        ),
        const SizedBox(height: 10),
        if (!_inPvpRace)
          ElevatedButton(
            key: const ValueKey<String>('team-pvp-start-btn'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(240, 48),
              backgroundColor: CafeStudyPalette.studyTeal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => setState(() {
              _inPvpRace = true;
              _pvpFinished = false;
              _alphaScore = 0;
              _omegaScore = 0;
              _pvpQuestionIdx = 0;
              _questionOpenedAt = DateTime.now();
            }),
            child: Text(
              'Khai Cuộc Đấu $_pvpFormat · Chung Bộ Đề QĐ 764',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          )
        else if (_pvpFinished)
          Text(
            key: const ValueKey<String>('team-pvp-reward-summary'),
            _pvpRewardSummaryVi,
            style: const TextStyle(
              color: CafeStudyPalette.studyTealBright,
              fontWeight: FontWeight.w700,
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: CafeStudyPalette.studyPaper,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: CafeStudyPalette.studyTeal,
                width: 1.4,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  curQ.promptVi,
                  style: const TextStyle(
                    color: CafeStudyPalette.studyInk,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                for (int i = 0; i < curQ.options.length; i++)
                  Padding(
                    padding: EdgeInsets.only(
                        bottom: i == curQ.options.length - 1 ? 0 : 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        key: ValueKey<String>('team-pvp-option-$i'),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          minimumSize: const Size.fromHeight(48),
                          backgroundColor: CafeStudyPalette.studyCard,
                          foregroundColor: CafeStudyPalette.studyInk,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          side: const BorderSide(
                            color: CafeStudyPalette.studyOutline,
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => _handlePvpAnswer(i),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${<String>["A", "B", "C", "D"][i % 4]}. ${curQ.options[i]}',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
