import 'package:flutter/material.dart';

import '../../../core/theme/mindclock_theme.dart';

/// Khung thoại Vietsub game cổ (SNES/GBA) gõ chữ từng ký tự theo AnimationController VSync,
/// giới hạn chuẩn pixel (mặc định 2 dòng, <= 44 ký tự/dòng), hỗ trợ chạm để hiện
/// ngay toàn bộ câu & tuân thủ `Reduce Motion` (hiện 100% lập tức khi bật).
class RetroTypewriterVietsubBox extends StatefulWidget {
  const RetroTypewriterVietsubBox({
    super.key,
    required this.speakerLabel,
    required this.lines,
    this.badgeText,
    this.charInterval = const Duration(milliseconds: 24),
    this.reduceMotion = false,
    this.borderColor,
    this.speakerColor,
    this.maxLines = 2,
    this.boxKey,
    this.onTapToReveal,
  });

  final String speakerLabel;
  final List<String> lines;
  final String? badgeText;
  final Duration charInterval;
  final bool reduceMotion;
  final Color? borderColor;
  final Color? speakerColor;
  final int maxLines;
  final Key? boxKey;
  final VoidCallback? onTapToReveal;

  @override
  State<RetroTypewriterVietsubBox> createState() =>
      _RetroTypewriterVietsubBoxState();
}

class _RetroTypewriterVietsubBoxState extends State<RetroTypewriterVietsubBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<String> _displayLines;
  int _totalChars = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _syncTargetLines();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shouldSkipAnimation() && _controller.value < 1.0) {
      _revealImmediately();
    }
  }

  @override
  void didUpdateWidget(covariant RetroTypewriterVietsubBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool linesChanged =
        !_listEquals(oldWidget.lines, widget.lines) ||
            oldWidget.maxLines != widget.maxLines ||
            oldWidget.charInterval != widget.charInterval;
    if (linesChanged) {
      _syncTargetLines();
      if (_shouldSkipAnimation()) {
        _revealImmediately();
      }
    } else if (oldWidget.reduceMotion != widget.reduceMotion &&
        _shouldSkipAnimation()) {
      _revealImmediately();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  bool _shouldSkipAnimation() {
    if (widget.reduceMotion) return true;
    final MediaQueryData? mq = MediaQuery.maybeOf(context);
    return mq?.disableAnimations ?? false;
  }

  void _syncTargetLines() {
    _displayLines = widget.lines
        .map((String s) => s.trimRight())
        .where((String s) => s.isNotEmpty)
        .take(widget.maxLines)
        .toList();
    _totalChars = _displayLines.fold<int>(
      0,
      (int sum, String line) => sum + line.runes.length,
    );
    if (_totalChars <= 1 || widget.reduceMotion) {
      _controller.duration = Duration.zero;
      _controller.value = 1.0;
      return;
    }
    _controller.duration = Duration(
      milliseconds:
          (_totalChars * widget.charInterval.inMilliseconds).clamp(120, 4500),
    );
    _controller.forward(from: 0.0);
  }

  void _revealImmediately() {
    if (_controller.value < 1.0) {
      _controller.value = 1.0;
    }
  }

  int _revealedCountFor(double progress) {
    if (_totalChars <= 0) return 0;
    if (progress >= 1.0) return _totalChars;
    return (1 + (progress * (_totalChars - 1)).floor()).clamp(1, _totalChars);
  }

  List<String> _buildVisibleLines(int revealedChars) {
    if (revealedChars >= _totalChars) return _displayLines;
    int remaining = revealedChars;
    final List<String> out = <String>[];
    for (final String line in _displayLines) {
      if (remaining <= 0) break;
      final List<int> runes = line.runes.toList();
      if (remaining >= runes.length) {
        out.add(line);
        remaining -= runes.length;
      } else {
        out.add(String.fromCharCodes(runes.take(remaining)));
        remaining = 0;
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final Color border = widget.borderColor ?? mc.sunrise;
    final Color speakerTint = widget.speakerColor ?? mc.sunrise;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (_controller.value < 1.0) {
          _revealImmediately();
        }
        widget.onTapToReveal?.call();
      },
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, _) {
          final int revealed = _revealedCountFor(_controller.value);
          final bool isCompleted = revealed >= _totalChars;
          final List<String> visibleLines = _buildVisibleLines(revealed);

          return Container(
            key: widget.boxKey ?? const ValueKey<String>('retro-typewriter-box'),
            width: double.infinity,
            padding: EdgeInsets.all(mc.space12),
            decoration: BoxDecoration(
              color: mc.night,
              borderRadius: BorderRadius.circular(mc.radiusControl),
              border: Border.all(color: border, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      widget.speakerLabel,
                      style: mc.captionStyle.copyWith(
                        color: speakerTint,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (widget.badgeText != null && widget.badgeText!.isNotEmpty)
                      Text(
                        widget.badgeText!,
                        style: mc.captionStyle.copyWith(
                          color: mc.nightText.withValues(alpha: 0.72),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: mc.space8),
                for (int i = 0; i < visibleLines.length; i++)
                  Text(
                    !isCompleted && i == visibleLines.length - 1
                        ? '${visibleLines[i]}▌'
                        : visibleLines[i],
                    style: mc.bodyStrongStyle.copyWith(
                      color: mc.nightText,
                      fontFamily: 'monospace',
                      fontSize: 14,
                      height: 1.38,
                    ),
                  ),
                if (isCompleted && visibleLines.isNotEmpty)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '▼',
                      style: mc.captionStyle.copyWith(
                        color: speakerTint,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
