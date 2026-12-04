import 'package:flutter/material.dart';

import '../../../../data/debug/debug_fixture_cafe_npc_gateway.dart';
import '../../../../domain/cafe/cafe_map_spec.dart';
import '../../../../domain/cafe/cafe_playable_roster.dart';
import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/models/study_focus_models.dart';
import '../../../../domain/services/cafe_npc_gateway.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../guest_shell/view_models/guest_workspace_view_model.dart';
import '../../study_focus/view_models/study_focus_view_model.dart';
import 'cafe_game_settings_panel.dart';
import 'cafe_landscape_game_screen.dart';
import 'cafe_playable_canvas.dart';
import 'cafe_quest_and_pact_sheet.dart';

/// Màn hình Game 2D MindClock Study Cafe (sạch 100% form app cũ, tập trung hoàn toàn vào thế giới Game,
/// chọn 14 nhân vật, Menu Order Barista, Đấu Boss theo môn & Xoay Ngang Toàn Màn Hình 16:9).
class CafeHubScreen extends StatelessWidget {
  const CafeHubScreen({
    super.key,
    required this.cafeSettings,
    this.workspaceViewModel,
    this.studyViewModel,
    this.cafeNpcGateway,
    this.mediaPickerGateway,
    this.gradeLevel,
    this.isAuthenticated = false,
    this.onUpdateCafeSettings,
    this.onOpenStudySpace,
    this.onOpenFriendRooms,
    this.onOpenArena,
    this.onOpenSettingsTab,
  });

  final CafeGraphicsSettings cafeSettings;
  final GuestWorkspaceViewModel? workspaceViewModel;
  final StudyFocusViewModel? studyViewModel;
  final CafeNpcGateway? cafeNpcGateway;
  final MediaPickerGateway? mediaPickerGateway;
  final String? gradeLevel;
  final bool isAuthenticated;
  final ValueChanged<CafeGraphicsSettings>? onUpdateCafeSettings;
  final VoidCallback? onOpenStudySpace;
  final VoidCallback? onOpenFriendRooms;
  final VoidCallback? onOpenArena;
  final VoidCallback? onOpenSettingsTab;

  void _launchLandscapeGame(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CafeLandscapeGameScreen(
          cafeSettings: cafeSettings,
          workspaceViewModel: workspaceViewModel,
          cafeNpcGateway: cafeNpcGateway,
          mediaPickerGateway: mediaPickerGateway,
          gradeLevel: gradeLevel,
          isAuthenticated: isAuthenticated,
          onUpdateCafeSettings: onUpdateCafeSettings,
          onOpenStudySpace: onOpenStudySpace,
          onOpenArena: onOpenArena,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final CafePlayableCharacter activeHero =
        CafePlayableRoster.byId(cafeSettings.cafeCharacterId);
    final StudyFocusSessionSnapshot? activeStudy =
        studyViewModel?.activeSnapshot;
    final bool hasOngoingTimer =
        activeStudy != null && activeStudy.status.isOngoing;

    return ColoredBox(
      color: const Color(0xFF1B1512),
      child: SingleChildScrollView(
        key: const ValueKey<String>('cafe-hub-screen'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Thanh HUD Game RPG trên cùng (Gỗ - Đồng ấm áp như bản Web)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF281F19),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF8D6B46), width: 1.4),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: const Color(0xFF3A2D23),
                              borderRadius: BorderRadius.circular(12),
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
                          const SizedBox(width: 10),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  activeHero.nameVi,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: mc.bodyStrongStyle.copyWith(
                                    color: const Color(0xFFFDF6E9),
                                  ),
                                ),
                                Text(
                                  '${activeHero.skill1NameVi} · ${activeHero.skill2NameVi}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: mc.captionStyle.copyWith(
                                    color: const Color(0xFFD7C2AA),
                                  ),
                                ),
                                if (workspaceViewModel != null)
                                  ListenableBuilder(
                                    listenable: workspaceViewModel!,
                                    builder: (_, __) {
                                      final CafeEconomyState eco =
                                          workspaceViewModel!.cafeEconomy;
                                      return Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: <Widget>[
                                          MindClockStatusPill(
                                            key: const ValueKey<String>(
                                                'cafe-hub-coins-pill'),
                                            label: '${eco.cafeCoins} Xu',
                                            accentWarm: true,
                                          ),
                                          MindClockStatusPill(
                                            key: const ValueKey<String>(
                                                'cafe-hub-emotion-pill'),
                                            label: eco.currentEmotion.labelVi,
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          ActionChip(
                            key: const ValueKey<String>(
                                'cafe-quick-mute-toggle'),
                            visualDensity: VisualDensity.compact,
                            backgroundColor: const Color(0xFF3A2D23),
                            side: BorderSide(color: mc.sunrise),
                            label: Text(
                              cafeSettings.audioMuted ? '🔇' : '🔊',
                              style: const TextStyle(fontSize: 13),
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
                              visualDensity: VisualDensity.compact,
                              backgroundColor: const Color(0xFF3A2D23),
                              side: const BorderSide(color: Color(0xFF8D6B46)),
                              label: Text(
                                '⚙ ${cafeSettings.targetFps} FPS',
                                style: mc.chipLabelStyle.copyWith(
                                  color: const Color(0xFFFDF6E9),
                                ),
                              ),
                              onPressed: () => showCafeGameSettingsSheet(
                                context: context,
                                initialSettings: cafeSettings,
                                onChanged: onUpdateCafeSettings!,
                                listenable: workspaceViewModel,
                                currentSettingsReader:
                                    workspaceViewModel != null
                                        ? () => workspaceViewModel!.cafeSettings
                                        : null,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      key: const ValueKey<String>('cafe-launch-landscape-btn'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: mc.sunrise,
                        foregroundColor: const Color(0xFF1D140E),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 11,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _launchLandscapeGame(context),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(Icons.screen_rotation_alt_rounded, size: 18),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'CHƠI MÀN NGANG (16:9)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Dải 14 nhân vật game gọn trong khung RPG
                  SingleChildScrollView(
                    key: const ValueKey<String>('cafe-lobby-roster-card'),
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: CafePlayableRoster.playableCharacters
                          .map((CafePlayableCharacter c) {
                        final bool selected = c.id == activeHero.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            key: ValueKey<String>('cafe-lobby-char-${c.id}'),
                            visualDensity: VisualDensity.compact,
                            selected: selected,
                            backgroundColor: const Color(0xFF33271F),
                            selectedColor: mc.sunriseSoft,
                            avatar: Image.asset(
                              c.portraitAssetPath,
                              width: 22,
                              height: 22,
                              filterQuality: FilterQuality.none,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox.shrink(),
                            ),
                            label: Text(
                              c.shortLabelVi,
                              style: mc.chipLabelStyle.copyWith(
                                color: selected
                                    ? const Color(0xFF1F1610)
                                    : const Color(0xFFEBDCCB),
                              ),
                            ),
                            onSelected: onUpdateCafeSettings != null
                                ? (_) => onUpdateCafeSettings!(
                                      cafeSettings.copyWith(
                                        cafeCharacterId: c.id,
                                      ),
                                    )
                                : null,
                          ),
                        );
                      }).toList(growable: false),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Sân khấu Game 2D trực tiếp (có Sảnh Cafe, Phòng Solo, Phòng Nhóm, Sân Đấu Boss, Menu Order, FX)
            CafePlayableStageCard(
              cafeSettings: cafeSettings,
              coins: workspaceViewModel?.cafeEconomy.cafeCoins,
              npcGateway: cafeNpcGateway ?? const DebugFixtureCafeNpcGateway(),
              mediaPickerGateway: mediaPickerGateway,
              gradeLevel: gradeLevel,
              isAuthenticated: isAuthenticated,
              onOpenArena: onOpenArena,
              onInteractZone: (CafeInteractionZone zone) {
                if (onOpenArena != null &&
                    (zone.id.contains('portal') ||
                        zone.id.contains('boss') ||
                        zone.id.contains('arena'))) {
                  onOpenArena!();
                } else if (workspaceViewModel != null &&
                    (zone.id.contains('barista') ||
                        zone.id.contains('jukebox') ||
                        zone.id.contains('table'))) {
                  showCafeQuestAndPactSheet(
                    context: context,
                    viewModel: workspaceViewModel!,
                    cafeNpcGateway: cafeNpcGateway,
                    initialPactMode: zone.id.contains('group')
                        ? CafePactMode.milkTeaGroupFund
                        : CafePactMode.deep60,
                    openPactRunnerTab: !zone.id.contains('barista'),
                  );
                } else {
                  onOpenStudySpace?.call();
                }
              },
            ),
            const SizedBox(height: 10),

            // Thanh phím tắt Game gọn dưới đáy
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  if (workspaceViewModel != null) ...<Widget>[
                    ActionChip(
                      key: const ValueKey<String>('cafe-open-quest-board'),
                      backgroundColor: const Color(0xFF2D221B),
                      side: BorderSide(color: mc.sunrise),
                      label: Text(
                        '📜 Nhiệm vụ',
                        style: mc.chipLabelStyle.copyWith(
                          color: const Color(0xFFFDF6E9),
                        ),
                      ),
                      onPressed: () => showCafeQuestAndPactSheet(
                        context: context,
                        viewModel: workspaceViewModel!,
                        cafeNpcGateway: cafeNpcGateway,
                        openPactRunnerTab: false,
                      ),
                    ),
                    const SizedBox(width: 6),
                    ActionChip(
                      key: const ValueKey<String>('cafe-open-pact-runner'),
                      backgroundColor: const Color(0xFF2D221B),
                      side: const BorderSide(color: Color(0xFF8D6B46)),
                      label: Text(
                        '🧋 Khế ước Nhóm',
                        style: mc.chipLabelStyle.copyWith(
                          color: const Color(0xFFFDF6E9),
                        ),
                      ),
                      onPressed: () => showCafeQuestAndPactSheet(
                        context: context,
                        viewModel: workspaceViewModel!,
                        cafeNpcGateway: cafeNpcGateway,
                        initialPactMode: CafePactMode.milkTeaGroupFund,
                        openPactRunnerTab: true,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (onOpenArena != null) ...<Widget>[
                    ActionChip(
                      key: const ValueKey<String>('cafe-open-arena-from-cafe'),
                      backgroundColor: const Color(0xFF2D221B),
                      side: BorderSide(color: mc.primary),
                      label: Text(
                        '⚔ Võ Đài 1v1',
                        style: mc.chipLabelStyle.copyWith(
                          color: const Color(0xFFFDF6E9),
                        ),
                      ),
                      onPressed: onOpenArena,
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (onOpenFriendRooms != null) ...<Widget>[
                    ActionChip(
                      key: const ValueKey<String>('cafe-open-friend-rooms'),
                      backgroundColor: const Color(0xFF2D221B),
                      side: const BorderSide(color: Color(0xFF8D6B46)),
                      label: Text(
                        '👥 Phòng Bạn Bè',
                        style: mc.chipLabelStyle.copyWith(
                          color: const Color(0xFFFDF6E9),
                        ),
                      ),
                      onPressed: onOpenFriendRooms,
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (onOpenStudySpace != null)
                    ActionChip(
                      key: const ValueKey<String>('cafe-open-study-space'),
                      backgroundColor: const Color(0xFF2D221B),
                      side: const BorderSide(color: Color(0xFF8D6B46)),
                      label: Text(
                        hasOngoingTimer ? '⏱ Đang chạy giờ' : '⏱ Hẹn giờ rời',
                        style: mc.chipLabelStyle.copyWith(
                          color: const Color(0xFFFDF6E9),
                        ),
                      ),
                      onPressed: onOpenStudySpace,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
