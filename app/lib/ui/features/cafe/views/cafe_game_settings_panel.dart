import 'package:flutter/material.dart';

import '../../../../domain/cafe/cafe_playable_roster.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';

/// Mở modal sheet **Cài đặt Game & Quán Cafe 2D** trực tiếp ngay trong tab Quán Cafe (`T102`).
///
/// Chỉ chứa cấu hình đồ họa, FPS, nhân vật và âm lượng 3 bus của Game — hoàn toàn tách khỏi
/// cài đặt Ứng dụng & Báo thức OS.
Future<void> showCafeGameSettingsSheet({
  required BuildContext context,
  required CafeGraphicsSettings initialSettings,
  required ValueChanged<CafeGraphicsSettings> onChanged,
  Listenable? listenable,
  CafeGraphicsSettings Function()? currentSettingsReader,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.mc.paper,
    builder: (BuildContext sheetContext) {
      return StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setSheetState) {
          CafeGraphicsSettings localSettings = initialSettings;
          Widget buildBody(CafeGraphicsSettings current) {
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.86,
              ),
              child: Padding(
                padding: EdgeInsets.all(ctx.mc.space16),
                child: Column(
                  key: const ValueKey<String>('cafe-game-settings-sheet'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Cài đặt quán học',
                            style: ctx.mc.sectionTitleStyle,
                          ),
                        ),
                        IconButton(
                          key: const ValueKey<String>(
                              'cafe-game-settings-close'),
                          tooltip: 'Đóng',
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SizedBox(height: ctx.mc.space4),
                            const MindClockNoticeBanner(
                              message:
                                  'Tùy chỉnh hình ảnh và âm thanh riêng cho quán học; không ảnh hưởng chuông báo thức.',
                              isWarm: false,
                            ),
                            SizedBox(height: ctx.mc.space12),
                            CafeGameSettingsPanel(
                              settings: current,
                              onChanged: (CafeGraphicsSettings next) {
                                localSettings = next;
                                onChanged(next);
                                setSheetState(() {});
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (listenable != null && currentSettingsReader != null) {
            return ListenableBuilder(
              listenable: listenable,
              builder: (_, __) => buildBody(currentSettingsReader()),
            );
          }
          return buildBody(localSettings);
        },
      );
    },
  );
}

/// Bảng **Cài đặt Game Quán Cafe 2D & Đấu trường** dùng chung giữa tab `Tôi` và `Quán Cafe`.
class CafeGameSettingsPanel extends StatelessWidget {
  const CafeGameSettingsPanel({
    super.key,
    required this.settings,
    required this.onChanged,
    this.extraFooter,
  });

  final CafeGraphicsSettings settings;
  final ValueChanged<CafeGraphicsSettings> onChanged;
  final Widget? extraFooter;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return MindClockCard(
      key: const ValueKey<String>('me-graphics-settings-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Hình ảnh & Âm thanh',
            style: mc.sectionTitleStyle,
          ),
          SizedBox(height: mc.space12),
          Text('Độ nét hình ảnh', style: mc.bodyStrongStyle),
          SizedBox(height: mc.space8),
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            children: <Widget>[
              MindClockButton(
                key: const ValueKey<String>('me-gfx-low'),
                label: 'Thấp',
                variant: settings.graphicsQuality == 'low'
                    ? MindClockButtonVariant.primary
                    : MindClockButtonVariant.secondary,
                expand: false,
                onPressed: () =>
                    onChanged(settings.copyWith(graphicsQuality: 'low')),
              ),
              MindClockButton(
                key: const ValueKey<String>('me-gfx-medium'),
                label: 'Trung bình',
                variant: settings.graphicsQuality == 'medium'
                    ? MindClockButtonVariant.primary
                    : MindClockButtonVariant.secondary,
                expand: false,
                onPressed: () =>
                    onChanged(settings.copyWith(graphicsQuality: 'medium')),
              ),
              MindClockButton(
                key: const ValueKey<String>('me-gfx-high'),
                label: 'Cao',
                variant: settings.graphicsQuality == 'high'
                    ? MindClockButtonVariant.primary
                    : MindClockButtonVariant.secondary,
                expand: false,
                onPressed: () =>
                    onChanged(settings.copyWith(graphicsQuality: 'high')),
              ),
            ],
          ),
          SizedBox(height: mc.space12),
          Text('Độ mượt chuyển động', style: mc.bodyStrongStyle),
          SizedBox(height: mc.space8),
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            children: <Widget>[
              MindClockButton(
                key: const ValueKey<String>('me-fps-30'),
                label: 'Tiết kiệm pin',
                variant: settings.targetFps == 30
                    ? MindClockButtonVariant.primary
                    : MindClockButtonVariant.secondary,
                expand: false,
                onPressed: () => onChanged(settings.copyWith(targetFps: 30)),
              ),
              MindClockButton(
                key: const ValueKey<String>('me-fps-60'),
                label: 'Mượt',
                variant: settings.targetFps == 60
                    ? MindClockButtonVariant.primary
                    : MindClockButtonVariant.secondary,
                expand: false,
                onPressed: () => onChanged(settings.copyWith(targetFps: 60)),
              ),
            ],
          ),
          SizedBox(height: mc.space12),
          MindClockButton(
            key: const ValueKey<String>('me-reduce-motion-toggle'),
            label: settings.reduceMotion
                ? 'Giảm chuyển động: Bật'
                : 'Giảm chuyển động: Tắt',
            icon: MindClockIconKind.check,
            variant: settings.reduceMotion
                ? MindClockButtonVariant.primary
                : MindClockButtonVariant.subtle,
            onPressed: () => onChanged(
              settings.copyWith(reduceMotion: !settings.reduceMotion),
            ),
          ),
          SizedBox(height: mc.space12),
          Text('Nhân vật trong quán', style: mc.bodyStrongStyle),
          SizedBox(height: mc.space8),
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            children: CafePlayableRoster.playableCharacters
                .map((CafePlayableCharacter c) {
              final bool selected =
                  CafePlayableRoster.normalizeCharacterId(
                        settings.cafeCharacterId,
                      ) ==
                      c.id;
              return MindClockButton(
                key: ValueKey<String>('me-cafe-char-${c.id}'),
                label: c.shortLabelVi,
                variant: selected
                    ? MindClockButtonVariant.primary
                    : MindClockButtonVariant.secondary,
                expand: false,
                onPressed: () => onChanged(
                  settings.copyWith(cafeCharacterId: c.id),
                ),
              );
            }).toList(),
          ),
          if (extraFooter != null) ...<Widget>[
            SizedBox(height: mc.space12),
            extraFooter!,
          ],
          SizedBox(height: mc.space12),
          Text(
            'Âm lượng quán học',
            key: const ValueKey<String>('me-audio-settings-section'),
            style: mc.bodyStrongStyle,
          ),
          SizedBox(height: mc.space8),
          MindClockButton(
            key: const ValueKey<String>('me-audio-mute-toggle'),
            label: settings.audioMuted ? 'Bật tiếng quán' : 'Tắt tiếng quán',
            icon: settings.audioMuted
                ? MindClockIconKind.volumeOff
                : MindClockIconKind.volumeOn,
            variant: settings.audioMuted
                ? MindClockButtonVariant.secondary
                : MindClockButtonVariant.primary,
            onPressed: () =>
                onChanged(settings.copyWith(audioMuted: !settings.audioMuted)),
          ),
          SizedBox(height: mc.space8),
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            children: <Widget>[
              ChoiceChip(
                key: const ValueKey<String>('me-audio-preset-silent'),
                label: const Text('Yên tĩnh 0%'),
                selected: settings.audioMuted,
                onSelected: (_) => onChanged(settings.copyWith(audioMuted: true)),
              ),
              ChoiceChip(
                key: const ValueKey<String>('me-audio-preset-soft'),
                label: const Text('Học nhẹ 45%'),
                selected: !settings.audioMuted &&
                    (settings.bgmVolume - 0.45).abs() < 0.05,
                onSelected: (_) => onChanged(
                  settings.copyWith(
                    audioMuted: false,
                    bgmVolume: 0.45,
                    sfxVolume: 0.55,
                    voiceVolume: 0.70,
                  ),
                ),
              ),
              ChoiceChip(
                key: const ValueKey<String>('me-audio-preset-balanced'),
                label: const Text('Rõ nét 85%'),
                selected: !settings.audioMuted &&
                    (settings.bgmVolume - 0.65).abs() < 0.05 &&
                    (settings.voiceVolume - 0.85).abs() < 0.05,
                onSelected: (_) => onChanged(
                  settings.copyWith(
                    audioMuted: false,
                    bgmVolume: 0.65,
                    sfxVolume: 0.80,
                    voiceVolume: 0.85,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: mc.space8),
          _AudioBusSliderRow(
            sliderKey: const ValueKey<String>('me-bgm-volume-slider'),
            label: 'Nhạc nền',
            value: settings.bgmVolume,
            muted: settings.audioMuted,
            onChanged: (double v) => onChanged(
              settings.copyWith(bgmVolume: v, audioMuted: false),
            ),
          ),
          _AudioBusSliderRow(
            sliderKey: const ValueKey<String>('me-sfx-volume-slider'),
            label: 'Tiếng động',
            value: settings.sfxVolume,
            muted: settings.audioMuted,
            onChanged: (double v) => onChanged(
              settings.copyWith(sfxVolume: v, audioMuted: false),
            ),
          ),
          _AudioBusSliderRow(
            sliderKey: const ValueKey<String>('me-voice-volume-slider'),
            label: 'Giọng đọc',
            value: settings.voiceVolume,
            muted: settings.audioMuted,
            onChanged: (double v) => onChanged(
              settings.copyWith(voiceVolume: v, audioMuted: false),
            ),
          ),
        ],
      ),
    );
  }
}

class _AudioBusSliderRow extends StatelessWidget {
  const _AudioBusSliderRow({
    required this.sliderKey,
    required this.label,
    required this.value,
    required this.muted,
    required this.onChanged,
  });

  final Key sliderKey;
  final String label;
  final double value;
  final bool muted;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final int pct = muted ? 0 : (value * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Expanded(
              child: Text(label, style: mc.captionStyle.copyWith(color: mc.ink)),
            ),
            Text(
              '$pct%',
              style: mc.chipLabelStyle.copyWith(
                color: muted ? mc.inkMuted : mc.primary,
              ),
            ),
          ],
        ),
        Slider(
          key: sliderKey,
          value: value.clamp(0.0, 1.0),
          min: 0.0,
          max: 1.0,
          divisions: 20,
          activeColor: muted ? mc.outline : mc.primary,
          inactiveColor: mc.outline,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
