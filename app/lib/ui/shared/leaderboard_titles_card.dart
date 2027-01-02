import 'package:flutter/material.dart';

import '../core/theme/mindclock_theme.dart';
import '../core/widgets/mindclock_cards.dart';

enum LeaderboardTabKind { weekly, monthly, streak, boss, subject }

class TitleBadgeOption {
  const TitleBadgeOption({
    required this.titleId,
    required this.nameVi,
    required this.periodLabelVi,
    required this.conditionVi,
    required this.unlocked,
  });

  final String titleId;
  final String nameVi;
  final String periodLabelVi;
  final String conditionVi;
  final bool unlocked;
}

class LeaderboardRowData {
  const LeaderboardRowData({
    required this.rank,
    required this.alias,
    required this.badgeLabelVi,
    this.equippedTitleVi,
    this.isSelf = false,
  });

  final int rank;
  final String alias;
  final String badgeLabelVi;
  final String? equippedTitleVi;
  final bool isSelf;
}

class LeaderboardTitlesCard extends StatefulWidget {
  const LeaderboardTitlesCard({
    super.key,
    required this.selfAlias,
    required this.selfStreakDays,
    required this.selfBossWins,
    required this.selfPoints,
    this.equippedTitleId,
    this.onEquipTitle,
    this.entriesByTab,
  });

  final String selfAlias;
  final int selfStreakDays;
  final int selfBossWins;
  final int selfPoints;
  final String? equippedTitleId;
  final ValueChanged<TitleBadgeOption>? onEquipTitle;
  final Map<LeaderboardTabKind, List<LeaderboardRowData>>? entriesByTab;

  static const List<({LeaderboardTabKind kind, String labelVi})> tabs =
      <({LeaderboardTabKind kind, String labelVi})>[
    (kind: LeaderboardTabKind.weekly, labelVi: 'Tuần'),
    (kind: LeaderboardTabKind.monthly, labelVi: 'Tháng'),
    (kind: LeaderboardTabKind.streak, labelVi: 'Chuỗi'),
    (kind: LeaderboardTabKind.boss, labelVi: 'Săn Boss'),
    (kind: LeaderboardTabKind.subject, labelVi: 'Theo môn'),
  ];

  static List<TitleBadgeOption> buildTitles({
    required int streakDays,
    required int bossWins,
    required int points,
  }) =>
      <TitleBadgeOption>[
        TitleBadgeOption(
          titleId: 'sao_binh_minh',
          nameVi: 'Sao Bình Minh',
          periodLabelVi: 'Tuần',
          conditionVi: 'Đạt từ 3 ngày chuỗi hoặc 100 điểm học',
          unlocked: streakDays >= 3 || points >= 100,
        ),
        TitleBadgeOption(
          titleId: 'sat_thu_lo_hong',
          nameVi: 'Gỡ Lỗi Bền Bỉ',
          periodLabelVi: 'Tuần',
          conditionVi: 'Hạ từ 1 Boss ôn tập trở lên',
          unlocked: bossWins >= 1,
        ),
        TitleBadgeOption(
          titleId: 'chinh_phuc_459',
          nameVi: 'Chinh Phục 4:59',
          periodLabelVi: 'Tháng',
          conditionVi: 'Hạ từ 3 Boss trong tháng',
          unlocked: bossWins >= 3,
        ),
      ];

  @override
  State<LeaderboardTitlesCard> createState() => _LeaderboardTitlesCardState();
}

class _LeaderboardTitlesCardState extends State<LeaderboardTitlesCard> {
  LeaderboardTabKind _activeTab = LeaderboardTabKind.weekly;
  String? _localEquippedId;

  String? get _effectiveEquippedId => _localEquippedId ?? widget.equippedTitleId;

  List<LeaderboardRowData> _rowsForActiveTab(List<TitleBadgeOption> titles) {
    final List<LeaderboardRowData>? provided =
        widget.entriesByTab?[_activeTab];
    if (provided != null) {
      return provided;
    }
    TitleBadgeOption? equipped;
    for (final TitleBadgeOption t in titles) {
      if (t.titleId == _effectiveEquippedId) {
        equipped = t;
        break;
      }
    }
    final String scoreLabel = switch (_activeTab) {
      LeaderboardTabKind.weekly => '${widget.selfPoints} điểm',
      LeaderboardTabKind.monthly => '${widget.selfPoints} điểm',
      LeaderboardTabKind.streak => '${widget.selfStreakDays} ngày',
      LeaderboardTabKind.boss => '${widget.selfBossWins} Boss',
      LeaderboardTabKind.subject => '${widget.selfPoints} điểm',
    };
    return <LeaderboardRowData>[
      LeaderboardRowData(
        rank: 1,
        alias: widget.selfAlias.isEmpty ? 'Bạn' : widget.selfAlias,
        badgeLabelVi: scoreLabel,
        equippedTitleVi: equipped?.nameVi,
        isSelf: true,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final List<TitleBadgeOption> titles = LeaderboardTitlesCard.buildTitles(
      streakDays: widget.selfStreakDays,
      bossWins: widget.selfBossWins,
      points: widget.selfPoints,
    );
    final List<LeaderboardRowData> rows = _rowsForActiveTab(titles);

    return MindClockCard(
      key: const ValueKey<String>('t223-leaderboard-titles-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Bảng vàng & Danh hiệu', style: mc.sectionTitleStyle),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: LeaderboardTitlesCard.tabs.map((tab) {
              final bool selected = tab.kind == _activeTab;
              return ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: ChoiceChip(
                  key: ValueKey<String>('lb-tab-${tab.kind.name}'),
                  label: Text(tab.labelVi),
                  selected: selected,
                  selectedColor: mc.primarySoft,
                  labelStyle: mc.chipLabelStyle.copyWith(
                    color: selected ? mc.primary : mc.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  side: BorderSide(color: selected ? mc.primary : mc.outline),
                  onSelected: (_) => setState(() => _activeTab = tab.kind),
                ),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 10),
          if (rows.isEmpty)
            Text(
              'Chưa có dữ liệu bảng xếp hạng. Hoàn thành 1 phiên học để ghi tên nhé.',
              style: mc.captionStyle,
            )
          else
            Column(
              children: rows.map((LeaderboardRowData r) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: r.isSelf ? mc.primarySoft : mc.paper,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: r.isSelf ? mc.primary : mc.outline,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Text(
                        '#${r.rank}',
                        style: mc.bodyStrongStyle.copyWith(color: mc.primary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              r.isSelf ? '${r.alias} (Bạn)' : r.alias,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: mc.bodyStrongStyle,
                            ),
                            if (r.equippedTitleVi != null &&
                                r.equippedTitleVi!.isNotEmpty)
                              Text(
                                r.equippedTitleVi!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: mc.captionStyle.copyWith(
                                  color: mc.inkMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        r.badgeLabelVi,
                        style: mc.captionStyle.copyWith(
                          color: mc.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(growable: false),
            ),
          const SizedBox(height: 10),
          Text('Danh hiệu Tuần & Tháng', style: mc.bodyStrongStyle),
          const SizedBox(height: 6),
          for (final TitleBadgeOption t in titles)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _effectiveEquippedId == t.titleId
                    ? mc.sunriseSoft
                    : mc.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _effectiveEquippedId == t.titleId
                      ? mc.sunrise
                      : mc.outline,
                ),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${t.nameVi} · ${t.periodLabelVi}',
                          style: mc.bodyStrongStyle,
                        ),
                        Text(
                          t.conditionVi,
                          style: mc.captionStyle,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (t.unlocked)
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: ElevatedButton(
                        key: ValueKey<String>('equip-title-${t.titleId}'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _effectiveEquippedId == t.titleId
                              ? mc.outline
                              : mc.primary,
                          foregroundColor: _effectiveEquippedId == t.titleId
                              ? mc.ink
                              : mc.onPrimary,
                          minimumSize: const Size(84, 44),
                        ),
                        onPressed: _effectiveEquippedId == t.titleId
                            ? null
                            : () {
                                setState(() => _localEquippedId = t.titleId);
                                widget.onEquipTitle?.call(t);
                              },
                        child: Text(
                          _effectiveEquippedId == t.titleId
                              ? 'Đang đeo'
                              : 'Đeo ngay',
                        ),
                      ),
                    )
                  else
                    const MindClockStatusPill(
                      label: 'Chưa mở',
                      accentWarm: false,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
