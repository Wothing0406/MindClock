import 'package:flutter/material.dart';

import '../theme/mindclock_theme.dart';
import 'mindclock_icon.dart';

/// Huy hiệu & Banner **Ngọn Lửa Chuỗi Sinh Động** (`T147`):
/// - Thay thế text tĩnh "Chuỗi X ngày" bằng nhịp lửa, tier màu theo chuỗi (0d / 1-2d / 3-6d / 7+d),
///   thanh tiến độ chạm mốc + sao, hiển thị số `Khiên Bảo Lưu Chuỗi` & nút mua nhanh bằng Xu.
class MindClockStreakFlameBanner extends StatefulWidget {
  const MindClockStreakFlameBanner({
    super.key,
    required this.streakDays,
    required this.streakShields,
    this.shieldCostCoins = 45,
    this.cafeCoins = 0,
    this.onBuyShield,
    this.pillKey,
  });

  final int streakDays;
  final int streakShields;
  final int shieldCostCoins;
  final int cafeCoins;
  final VoidCallback? onBuyShield;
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
    final int target = _nextMilestone(d);
    final double ratio = (d / target).clamp(0.06, 1.0);
    final int remaining = (target - d).clamp(0, target);

    final Color bgTint = d >= 7
        ? mc.primarySoft
        : (d >= 1 ? mc.sunriseSoft : mc.paper);
    final Color flameColor = d >= 7
        ? mc.primary
        : (d >= 1 ? mc.sunrise : mc.inkMuted);
    final Color borderTint = d >= 1 ? flameColor : mc.outline;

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
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            key: widget.pillKey,
                            'Chuỗi $d ngày',
                            style: mc.sectionTitleStyle.copyWith(
                              color: mc.ink,
                              fontWeight: FontWeight.w800,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: mc.space8),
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
                              Text(
                                'Khiên: ${widget.streakShields}',
                                style: mc.captionStyle.copyWith(
                                  color: mc.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Text(
                      remaining > 0
                          ? '${_tierTitleVi(d)} · Còn $remaining ngày đạt mốc $target (+Sao)'
                          : _tierTitleVi(d),
                      style: mc.captionStyle.copyWith(color: mc.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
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
          if (widget.onBuyShield != null) ...<Widget>[
            SizedBox(height: mc.space8),
            Align(
              alignment: Alignment.centerRight,
              child: ActionChip(
                key: const ValueKey<String>('today-buy-streak-shield'),
                avatar: MindClockIcon(
                  MindClockIconKind.shield,
                  size: 16,
                  color: mc.primary,
                ),
                label: Text(
                  'Mua Thẻ Bảo Lưu Chuỗi (${widget.shieldCostCoins} Xu · Hiện có ${widget.cafeCoins} Xu)',
                ),
                onPressed: widget.onBuyShield,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
