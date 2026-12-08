import 'package:flutter/material.dart';

import '../../../../data/debug/debug_fixture_cafe_npc_gateway.dart';
import '../../../../domain/cafe/cafe_map_spec.dart';
import '../../../../domain/cafe/cafe_playable_roster.dart' hide CafeBossSpec;
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/services/cafe_npc_gateway.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../../domain/services/study_speech_gateway.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../cafe_palette.dart';
import '../../guest_shell/view_models/guest_workspace_view_model.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../../study_focus/view_models/study_focus_view_model.dart';
import 'cafe_game_settings_panel.dart';
import 'cafe_in_game_overlays.dart';
import 'cafe_landscape_game_screen.dart';
import 'cafe_playable_canvas.dart';
import 'cafe_quest_and_pact_sheet.dart';
import 'godot_cafe_fullscreen_host.dart';

/// Màn hình chính `Game Cafe` (trung tâm Đồng hồ Đốt giờ + Thế giới Cafe 2D + Order Nước + Sân Boss).
///
/// Sạch 100% thẻ form cũ và chip chữ rối mắt:
/// 1. Thanh Đỉnh RPG gọn (chọn 14 Tướng qua modal pixel, số Xu, Cài đặt Game, Xoay Ngang 16:9).
/// 2. Khung Thế giới 2D & Bảng Đồng hồ Đốt giờ thật (`StudyFocusViewModel`) gắn liền một mạch.
class CafeHubScreen extends StatelessWidget {
  const CafeHubScreen({
    super.key,
    required this.cafeSettings,
    this.workspaceViewModel,
    this.personalViewModel,
    this.studyViewModel,
    this.cafeNpcGateway,
    this.mediaPickerGateway,
    this.speechGateway,
    this.gradeLevel,
    this.isAuthenticated = false,
    this.onRequireOnlineAuth,
    this.onUpdateCafeSettings,
    this.onOpenFriendRooms,
    this.onOpenSettingsTab,
  });

  final CafeGraphicsSettings cafeSettings;
  final GuestWorkspaceViewModel? workspaceViewModel;
  final PersonalFlowViewModel? personalViewModel;
  final StudyFocusViewModel? studyViewModel;
  final CafeNpcGateway? cafeNpcGateway;
  final MediaPickerGateway? mediaPickerGateway;
  final StudySpeechGateway? speechGateway;
  final String? gradeLevel;
  final bool isAuthenticated;
  final VoidCallback? onRequireOnlineAuth;
  final ValueChanged<CafeGraphicsSettings>? onUpdateCafeSettings;
  final VoidCallback? onOpenFriendRooms;
  final VoidCallback? onOpenSettingsTab;

  void _launchLandscapeGame(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CafeLandscapeGameScreen(
          cafeSettings: cafeSettings,
          workspaceViewModel: workspaceViewModel,
          personalViewModel: personalViewModel,
          studyViewModel: studyViewModel,
          cafeNpcGateway: cafeNpcGateway,
          mediaPickerGateway: mediaPickerGateway,
          speechGateway: speechGateway,
          gradeLevel: gradeLevel,
          isAuthenticated: isAuthenticated,
          onUpdateCafeSettings: onUpdateCafeSettings,
          onOpenFriendRooms: onOpenFriendRooms,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool requireOnlineLogin = personalViewModel != null &&
        !personalViewModel!.isDebugFixture &&
        !personalViewModel!.authSession.isAuthenticated;
    if (requireOnlineLogin) {
      final MindClockTheme mc = context.mc;
      return SizedBox.expand(
        key: const ValueKey<String>('cafe-online-auth-gate'),
        child: ColoredBox(
          color: CafeStudyPalette.backdropNight,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: MindClockCard(
                  highlighted: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const MindClockStatusPill(
                        label: 'Quán Cafe Học Tập',
                        accentWarm: true,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Đăng nhập để bước vào Quán Cafe',
                        style: mc.sectionTitleStyle,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Cùng vào sảnh Quán Cafe học tập trung, tích Xu Cafe, bật Mic Bàn học & hỏi bài cùng bạn học các môn THPT nhé!',
                        style: mc.bodyStyle,
                      ),
                      const SizedBox(height: 16),
                      MindClockButton(
                        key: const ValueKey<String>('cafe-gate-login-btn'),
                        label: 'Đăng nhập',
                        icon: MindClockIconKind.user,
                        onPressed: onRequireOnlineAuth,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (GodotCafeFullscreenHost.shouldUseNativeGodotView) {
      return SizedBox.expand(
        key: const ValueKey<String>('cafe-hub-screen'),
        child: ColoredBox(
          color: CafeStudyPalette.backdropNight,
          child: GodotCafeFullscreenHost(
            cafeSettings: cafeSettings,
            workspaceViewModel: workspaceViewModel,
            personalViewModel: personalViewModel,
            studyViewModel: studyViewModel,
            gradeLevel: gradeLevel,
            onUpdateCafeSettings: onUpdateCafeSettings,
            onToggleLandscape: () => _launchLandscapeGame(context),
          ),
        ),
      );
    }

    final MindClockTheme mc = context.mc;
    final CafePlayableCharacter activeHero =
        CafePlayableRoster.byId(cafeSettings.cafeCharacterId);

    return SizedBox.expand(
      child: ColoredBox(
        color: CafeStudyPalette.backdropNight,
        child: SingleChildScrollView(
          key: const ValueKey<String>('cafe-hub-screen'),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // 1. Thanh Đỉnh RPG gọn trên 1 thẻ duy nhất
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: CafeStudyPalette.hudSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: CafeStudyPalette.hudBorderSubtle,
                  width: 1.3,
                ),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  // Nút bấm vào Avatar để đổi 14 Tướng trong bảng hình pixel
                  InkWell(
                    key: const ValueKey<String>('cafe-open-roster-btn'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: onUpdateCafeSettings == null
                        ? null
                        : () => showCafeHeroRosterModal(
                              context: context,
                              selectedHeroId: activeHero.id,
                              onSelectHero: (CafePlayableCharacter c) {
                                onUpdateCafeSettings!(
                                  cafeSettings.copyWith(cafeCharacterId: c.id),
                                );
                              },
                            ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: CafeStudyPalette.hudSurfaceElevated,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: mc.sunrise, width: 1.5),
                          ),
                          child: Image.asset(
                            activeHero.portraitAssetPath,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.none,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Flexible(
                                    child: Text(
                                      activeHero.shortLabelVi,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: mc.bodyStrongStyle.copyWith(
                                        color: CafeStudyPalette.hudText,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.swap_horiz_rounded,
                                    size: 15,
                                    color: CafeStudyPalette.sunriseGold,
                                  ),
                                ],
                              ),
                              Text(
                                '${activeHero.skill1NameVi} · Đổi tướng',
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
                  ),

                  // Cụm Xu + Âm thanh + FPS + Xoay Ngang 16:9
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      if (workspaceViewModel != null)
                        ListenableBuilder(
                          listenable: workspaceViewModel!,
                          builder: (_, __) => MindClockStatusPill(
                            key: const ValueKey<String>('cafe-hub-coins-pill'),
                            label:
                                '${workspaceViewModel!.cafeEconomy.cafeCoins} Xu',
                            accentWarm: true,
                          ),
                        ),
                      ActionChip(
                        key: const ValueKey<String>('cafe-quick-mute-toggle'),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                        backgroundColor: CafeStudyPalette.hudSurfaceElevated,
                        side: BorderSide(color: mc.sunrise),
                        label: Text(
                          cafeSettings.audioMuted ? 'Tắt tiếng' : 'Âm thanh',
                          style: mc.chipLabelStyle.copyWith(
                            color: CafeStudyPalette.hudText,
                            fontSize: 11,
                          ),
                        ),
                        onPressed: onUpdateCafeSettings != null
                            ? () => onUpdateCafeSettings!(
                                  cafeSettings.copyWith(
                                    audioMuted: !cafeSettings.audioMuted,
                                  ),
                                )
                            : onOpenSettingsTab,
                      ),
                      if (onUpdateCafeSettings != null)
                        ActionChip(
                          key: const ValueKey<String>(
                              'cafe-open-game-settings-sheet'),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          labelPadding:
                              const EdgeInsets.symmetric(horizontal: 4),
                          backgroundColor: CafeStudyPalette.hudSurfaceElevated,
                          side: const BorderSide(
                            color: CafeStudyPalette.hudBorderSubtle,
                          ),
                          label: Text(
                            cafeSettings.targetFps == 30
                                ? 'Cài đặt · Tiết kiệm'
                                : 'Cài đặt quán',
                            style: mc.chipLabelStyle.copyWith(
                              color: CafeStudyPalette.hudText,
                              fontSize: 11,
                            ),
                          ),
                          onPressed: () => showCafeGameSettingsSheet(
                            context: context,
                            initialSettings: cafeSettings,
                            onChanged: onUpdateCafeSettings!,
                            listenable: workspaceViewModel,
                            currentSettingsReader: workspaceViewModel != null
                                ? () => workspaceViewModel!.cafeSettings
                                : null,
                          ),
                        ),
                      ActionChip(
                        key: const ValueKey<String>('cafe-launch-landscape-btn'),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                        backgroundColor: mc.sunrise,
                        side: BorderSide(color: mc.sunrise),
                        label: Text(
                          'Xoay ngang',
                          style: mc.chipLabelStyle.copyWith(
                            color: CafeStudyPalette.studyInk,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                        onPressed: () => _launchLandscapeGame(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // 2. Sân khấu Game 2D kết hợp trực tiếp Đồng hồ Đốt giờ thật (`StudyFocusViewModel`)
            CafePlayableStageCard(
              cafeSettings: cafeSettings,
              workspaceViewModel: workspaceViewModel,
              studyViewModel: studyViewModel,
              coins: workspaceViewModel?.cafeEconomy.cafeCoins,
              npcGateway: cafeNpcGateway ?? const DebugFixtureCafeNpcGateway(),
              mediaPickerGateway: mediaPickerGateway,
              speechGateway: speechGateway,
              gradeLevel: gradeLevel,
              isAuthenticated: isAuthenticated,
              onOpenFriendRooms: onOpenFriendRooms,
              onOpenQuests: workspaceViewModel != null
                  ? () => showCafeQuestAndPactSheet(
                        context: context,
                        viewModel: workspaceViewModel!,
                        cafeNpcGateway: cafeNpcGateway,
                        openPactRunnerTab: false,
                      )
                  : null,
              onInteractZone: (CafeInteractionZone zone) {
                if (workspaceViewModel != null &&
                    (zone.id.contains('jukebox') || zone.id.contains('quest'))) {
                  showCafeQuestAndPactSheet(
                    context: context,
                    viewModel: workspaceViewModel!,
                    cafeNpcGateway: cafeNpcGateway,
                    openPactRunnerTab: false,
                  );
                }
              },
            ),
          ],
        ),
        ),
      ),
    );
  }
}
