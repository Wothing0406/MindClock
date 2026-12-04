import 'package:flutter/material.dart';

import '../../../../domain/cafe/cafe_playable_roster.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';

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

class CafeBossQuestionSpec {
  const CafeBossQuestionSpec({
    required this.subjectCode,
    required this.promptVi,
    required this.options,
    required this.correctIndex,
  });

  final String subjectCode;
  final String promptVi;
  final List<String> options;
  final int correctIndex;
}

class CafeBossSpec {
  const CafeBossSpec({
    required this.subjectCode,
    required this.subjectNameVi,
    required this.bossNameVi,
    required this.bossSlug,
    required this.mentorSlug,
    required this.questions,
  });

  final String subjectCode;
  final String subjectNameVi;
  final String bossNameVi;
  final String bossSlug;
  final String mentorSlug;
  final List<CafeBossQuestionSpec> questions;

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
      bossNameVi: 'Hộ Vệ Đạo Hàm',
      bossSlug: 'boss-dao-ham',
      mentorSlug: 'thay-kien-toan',
      questions: <CafeBossQuestionSpec>[
        CafeBossQuestionSpec(
          subjectCode: 'TOAN',
          promptVi: 'Đạo hàm của f(x) = x³ - 3x + 2 tại x = 2 bằng bao nhiêu?',
          options: <String>['9', '6', '12', '3'],
          correctIndex: 0,
        ),
        CafeBossQuestionSpec(
          subjectCode: 'TOAN',
          promptVi: 'Nghiệm của phương trình 2^x = 16 là:',
          options: <String>['x = 3', 'x = 4', 'x = 8', 'x = 2'],
          correctIndex: 1,
        ),
      ],
    ),
    'NGU_VAN': CafeBossSpec(
      subjectCode: 'NGU_VAN',
      subjectNameVi: 'Ngữ Văn',
      bossNameVi: 'Mê Cung Ngữ Pháp',
      bossSlug: 'boss-ngu-phap',
      mentorSlug: 'ong-hoa-ngu-van',
      questions: <CafeBossQuestionSpec>[
        CafeBossQuestionSpec(
          subjectCode: 'NGU_VAN',
          promptVi: 'Biện pháp tu từ nổi bật trong "Mặt trời của mẹ em nằm trên lưng"?',
          options: <String>['Ẩn dụ', 'Hoán dụ', 'Nói quá', 'Liệt kê'],
          correctIndex: 0,
        ),
      ],
    ),
    'TIENG_ANH': CafeBossSpec(
      subjectCode: 'TIENG_ANH',
      subjectNameVi: 'Tiếng Anh',
      bossNameVi: 'Kỵ Sĩ Mệnh Đề',
      bossSlug: 'boss-ngu-phap',
      mentorSlug: 'ms-vy-anh',
      questions: <CafeBossQuestionSpec>[
        CafeBossQuestionSpec(
          subjectCode: 'TIENG_ANH',
          promptVi: 'If she ___ earlier, she would not have missed the bus.',
          options: <String>['had woken', 'woke', 'wakes', 'has woken'],
          correctIndex: 0,
        ),
      ],
    ),
    'VAT_LY': CafeBossSpec(
      subjectCode: 'VAT_LY',
      subjectNameVi: 'Vật Lý',
      bossNameVi: 'Lõi Sóng Điện Từ',
      bossSlug: 'boss-dao-ham',
      mentorSlug: 'anh-hai-ly',
      questions: <CafeBossQuestionSpec>[
        CafeBossQuestionSpec(
          subjectCode: 'VAT_LY',
          promptVi: 'Chu kỳ dao động con lắc lò xo T = 2π√(m/k) tăng mấy lần khi m tăng 4 lần?',
          options: <String>['Tăng 2 lần', 'Tăng 4 lần', 'Giảm 2 lần', 'Không đổi'],
          correctIndex: 0,
        ),
      ],
    ),
    'HOA_HOC': CafeBossSpec(
      subjectCode: 'HOA_HOC',
      subjectNameVi: 'Hóa Học',
      bossNameVi: 'Giả Kim Phản Ứng',
      bossSlug: 'boss-phan-ung',
      mentorSlug: 'chi-trang-hoa',
      questions: <CafeBossQuestionSpec>[
        CafeBossQuestionSpec(
          subjectCode: 'HOA_HOC',
          promptVi: 'Kim loại nào tác dụng mãnh liệt với nước ở nhiệt độ thường?',
          options: <String>['Na', 'Cu', 'Ag', 'Fe'],
          correctIndex: 0,
        ),
      ],
    ),
    'SINH_HOC': CafeBossSpec(
      subjectCode: 'SINH_HOC',
      subjectNameVi: 'Sinh Học',
      bossNameVi: 'Thủ Lĩnh Phiên Mã',
      bossSlug: 'boss-phan-ung',
      mentorSlug: 'anh-nam-sinh',
      questions: <CafeBossQuestionSpec>[
        CafeBossQuestionSpec(
          subjectCode: 'SINH_HOC',
          promptVi: 'Bào quan thực hiện chức năng hô hấp tạo ATP trong tế bào nhân thực?',
          options: <String>['Ti thể', 'Ribosome', 'Bộ máy Golgi', 'Không bào'],
          correctIndex: 0,
        ),
      ],
    ),
    'LICH_SU': CafeBossSpec(
      subjectCode: 'LICH_SU',
      subjectNameVi: 'Lịch Sử',
      bossNameVi: 'Chiến Thần Sử Biên',
      bossSlug: 'boss-ngu-phap',
      mentorSlug: 'bac-minh-su',
      questions: <CafeBossQuestionSpec>[
        CafeBossQuestionSpec(
          subjectCode: 'LICH_SU',
          promptVi: 'Chiến thắng Điện Biên Phủ kết thúc thắng lợi vào năm nào?',
          options: <String>['1954', '1945', '1968', '1975'],
          correctIndex: 0,
        ),
      ],
    ),
    'DIA_LY': CafeBossSpec(
      subjectCode: 'DIA_LY',
      subjectNameVi: 'Địa Lý',
      bossNameVi: 'Bão Gió Mùa Đông',
      bossSlug: 'boss-dao-ham',
      mentorSlug: 'co-ha-dia',
      questions: <CafeBossQuestionSpec>[
        CafeBossQuestionSpec(
          subjectCode: 'DIA_LY',
          promptVi: 'Đặc điểm khí hậu miền Bắc Việt Nam có mùa đông lạnh là do:',
          options: <String>[
            'Gió mùa Đông Bắc',
            'Tín phong bán cầu Nam',
            'Gió Tây khô nóng',
            'Dòng biển nóng'
          ],
          correctIndex: 0,
        ),
      ],
    ),
    'TIN_HOC': CafeBossSpec(
      subjectCode: 'TIN_HOC',
      subjectNameVi: 'Tin Học',
      bossNameVi: 'Kiến Trúc Đệ Quy',
      bossSlug: 'boss-dao-ham',
      mentorSlug: 'anh-khoa-it',
      questions: <CafeBossQuestionSpec>[
        CafeBossQuestionSpec(
          subjectCode: 'TIN_HOC',
          promptVi: 'Độ phức tạp thời gian của Tìm kiếm nhị phân trên mảng n phần tử đã sắp xếp?',
          options: <String>['O(log n)', 'O(n²)', 'O(n!)', 'O(2^n)'],
          correctIndex: 0,
        ),
      ],
    ),
    'GDCD': CafeBossSpec(
      subjectCode: 'GDCD',
      subjectNameVi: 'GDCD',
      bossNameVi: 'Phán Quan Pháp Chế',
      bossSlug: 'boss-ngu-phap',
      mentorSlug: 'coach-an-dgnl',
      questions: <CafeBossQuestionSpec>[
        CafeBossQuestionSpec(
          subjectCode: 'GDCD',
          promptVi: 'Công dân sử dụng đúng đắn các quyền của mình là hình thức thực hiện pháp luật nào?',
          options: <String>[
            'Sử dụng pháp luật',
            'Thi hành pháp luật',
            'Tuân thủ pháp luật',
            'Áp dụng pháp luật'
          ],
          correctIndex: 0,
        ),
      ],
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
                  child: ColoredBox(color: Color(0xFF231B16)),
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
                                color: const Color(0xFFFDF6E9),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3A2C1E),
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
                              color: Color(0xFFFDF6E9),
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
                                color: const Color(0xFF2F241D),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFF8C6B48),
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
                                                color: const Color(0xFFFDF6E9),
                                                fontSize: 14,
                                              ),
                                            ),
                                            Text(
                                              item.effectVi,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: mc.captionStyle.copyWith(
                                                color: const Color(0xFFD9C7B2),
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
                                        foregroundColor: const Color(0xFF1F1610),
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
      color: const Color(0xEB120F16),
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
      color: const Color(0xEB120F16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Container(
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF251D17),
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
              color: const Color(0xFF231B16),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF8D6B46), width: 1.5),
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
                          color: const Color(0xFFFDF6E9),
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
                            ? const Color(0xFF433223)
                            : const Color(0xFF2E231C),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: selected
                                ? mc.sunrise
                                : const Color(0xFF5E4735),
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
                                    color: Color(0xFFFDF6E9),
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
                                    color: Color(0xFFD7C2AA),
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
