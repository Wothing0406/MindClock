import 'package:flutter/material.dart';

import '../theme/mindclock_theme.dart';
import 'mindclock_cards.dart';
import 'mindclock_icon.dart';

class MindClockStreakFlameBanner extends StatefulWidget {
  const MindClockStreakFlameBanner({
    super.key,
    required this.streakDays,
    required this.streakShields,
    this.bestStreakDays = 0,
    this.lostStreakDays = 0,
    this.todayCompleted,
    this.recentCompletedFlags,
    this.shieldCostCoins = 45,
    this.cafeCoins = 0,
    this.onBuyShield,
    this.onRecoverWithShield,
    this.onRecoverWithQuest,
    this.onSparkToday,
    this.pillKey,
  });

  final int streakDays;
  final int streakShields;
  final int bestStreakDays;
  final int lostStreakDays;
  final bool? todayCompleted;
  final List<bool>? recentCompletedFlags;
  final int shieldCostCoins;
  final int cafeCoins;
  final VoidCallback? onBuyShield;
  final VoidCallback? onRecoverWithShield;
  final VoidCallback? onRecoverWithQuest;
  final VoidCallback? onSparkToday;
  final Key? pillKey;

  @override
  State<MindClockStreakFlameBanner> createState() =>
      _MindClockStreakFlameBannerState();
}

class _MindClockStreakFlameBannerState extends State<MindClockStreakFlameBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  bool _reduceMotion = false;

  static bool get _isWidgetTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _syncPulseState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _syncPulseState();
  }

  @override
  void didUpdateWidget(covariant MindClockStreakFlameBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.streakDays > 0) != (widget.streakDays > 0)) {
      _syncPulseState();
    }
  }

  void _syncPulseState() {
    final bool shouldAnimate =
        widget.streakDays > 0 && !_reduceMotion && !_isWidgetTestBinding;
    if (shouldAnimate) {
      if (!_pulseCtrl.isAnimating) {
        _pulseCtrl.repeat(reverse: true);
      }
    } else {
      if (_pulseCtrl.isAnimating) {
        _pulseCtrl.stop();
      }
      _pulseCtrl.value = 0.0;
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  static int _nextMilestone(int d) {
    if (d < 3) return 3;
    if (d < 7) return 7;
    if (d < 14) return 14;
    if (d < 30) return 30;
    return ((d ~/ 15) + 1) * 15;
  }

  static String _tierTitleVi(int d) {
    if (d >= 14) return 'Ngọn lửa Bất Bại';
    if (d >= 7) return 'Hào quang Tuần Vàng (+5 Sao)';
    if (d >= 3) return 'Đang Bùng Nhịp Sáng';
    if (d >= 1) return 'Khởi Động Sáng Tươi';
    return 'Chưa Thắp Lửa Hôm Nay';
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = Theme.of(context).extension<MindClockTheme>()!;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final int d = widget.streakDays < 0 ? 0 : widget.streakDays;
    final int effectiveLost = widget.lostStreakDays > 0
        ? widget.lostStreakDays
        : (d == 0 && widget.bestStreakDays >= 2 ? widget.bestStreakDays : 0);
    final bool isBroken = effectiveLost > 0 && d == 0;
    final bool isAtRisk = !isBroken && d > 0 && widget.todayCompleted == false;
    final int target = _nextMilestone(d);
    final double ratio = (d / target).clamp(0.06, 1.0);
    final int remaining = (target - d).clamp(0, target);

    final Color bgTint = isBroken
        ? mc.error.withValues(alpha: 0.10)
        : (d >= 7 ? mc.primarySoft : (d >= 1 ? mc.sunriseSoft : mc.paper));
    final Color flameColor = isBroken
        ? mc.error
        : (d >= 7 ? mc.primary : (d >= 1 ? mc.sunrise : mc.inkMuted));
    final Color borderTint = (isBroken || d >= 1) ? flameColor : mc.outline;
    const List<String> weekLabels = <String>['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final List<bool> stripFlags =
        (widget.recentCompletedFlags != null && widget.recentCompletedFlags!.length >= 7)
            ? widget.recentCompletedFlags!.sublist(widget.recentCompletedFlags!.length - 7)
            : List<bool>.generate(7, (int idx) => idx >= 7 - (d > 7 ? 7 : d));
    final String statusSubtitle = isBroken
        ? 'Chuỗi $effectiveLost ngày vừa tắt hôm qua — cứu lại ngay trong hôm nay!'
        : (isAtRisk
            ? 'Chưa thắp lửa hôm nay — giải 1 câu để giữ chuỗi $d ngày'
            : (remaining > 0
                ? '${_tierTitleVi(d)} · Còn $remaining ngày đạt mốc $target (+Sao)'
                : _tierTitleVi(d)));

    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(top: mc.space12),
      padding: EdgeInsets.all(mc.space12),
      decoration: BoxDecoration(
        color: bgTint,
        borderRadius: BorderRadius.circular(mc.radiusCard),
        border: Border.all(color: borderTint, width: d >= 3 ? 1.5 : 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (BuildContext context, Widget? child) {
                  final double scale = (d > 0 && !reduceMotion)
                      ? 1.0 + (_pulseCtrl.value * 0.14)
                      : 1.0;
                  return Transform.scale(scale: scale, child: child);
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: flameColor.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: MindClockIcon(
                      MindClockIconKind.flame,
                      size: 22,
                      color: flameColor,
                    ),
                  ),
                ),
              ),
              SizedBox(width: mc.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          key: widget.pillKey,
                          'Chuỗi $d ngày',
                          style: mc.sectionTitleStyle.copyWith(
                            color: mc.ink,
                            fontWeight: FontWeight.w800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: mc.surface,
                            borderRadius: BorderRadius.circular(mc.radiusChip),
                            border: Border.all(color: mc.outline),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              MindClockIcon(
                                MindClockIconKind.shield,
                                size: 13,
                                color: mc.primary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Khiên: ${widget.streakShields}',
                                  style: mc.captionStyle.copyWith(
                                    color: mc.ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Text(
                      statusSubtitle,
                      style: mc.captionStyle.copyWith(
                        color: isBroken ? mc.error : mc.inkMuted,
                        fontWeight: isBroken ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: mc.space8),
          Row(
            children: List<Widget>.generate(7, (int idx) {
              final bool lit = stripFlags[idx];
              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: idx == 6 ? 0 : 4),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: lit ? mc.primarySoft : mc.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: lit ? mc.primary : mc.outline,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        weekLabels[idx],
                        style: mc.captionStyle.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: lit ? mc.primary : mc.inkMuted,
                        ),
                      ),
                      Text(
                        lit ? '●' : '·',
                        style: mc.captionStyle.copyWith(
                          fontSize: 10,
                          color: lit ? mc.primary : mc.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          SizedBox(height: mc.space8),
          ClipRRect(
            borderRadius: BorderRadius.circular(mc.radiusChip),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: mc.surface,
              valueColor: AlwaysStoppedAnimation<Color>(flameColor),
            ),
          ),
          if (isBroken &&
              (widget.onRecoverWithShield != null ||
                  widget.onRecoverWithQuest != null)) ...<Widget>[
            SizedBox(height: mc.space8),
            Wrap(
              spacing: mc.space8,
              runSpacing: mc.space8,
              children: <Widget>[
                if (widget.streakShields > 0 && widget.onRecoverWithShield != null)
                  MindClockButton(
                    key: const ValueKey<String>('streak-recover-shield-btn'),
                    label: 'Dùng Khiên cứu',
                    icon: MindClockIconKind.shield,
                    onPressed: widget.onRecoverWithShield,
                  ),
                if (widget.onRecoverWithQuest != null)
                  MindClockButton(
                    key: const ValueKey<String>('streak-recover-quest-btn'),
                    label: 'Cày 3 câu cứu',
                    icon: MindClockIconKind.flame,
                    variant: MindClockButtonVariant.secondary,
                    onPressed: widget.onRecoverWithQuest,
                  ),
              ],
            ),
          ] else if (isAtRisk && widget.onSparkToday != null) ...<Widget>[
            SizedBox(height: mc.space8),
            MindClockButton(
              key: const ValueKey<String>('streak-spark-today-btn'),
              label: 'Thắp lửa ngay',
              icon: MindClockIconKind.flame,
              onPressed: widget.onSparkToday,
            ),
          ],
          if (widget.onBuyShield != null) ...<Widget>[
            SizedBox(height: mc.space8),
            MindClockButton(
              key: const ValueKey<String>('today-buy-streak-shield'),
              label:
                  'Mua Thẻ Bảo Lưu Chuỗi (${widget.shieldCostCoins} Xu · Có ${widget.cafeCoins} Xu)',
              icon: MindClockIconKind.shield,
              variant: MindClockButtonVariant.secondary,
              onPressed: widget.onBuyShield,
            ),
          ],
        ],
      ),
    );
  }
}
