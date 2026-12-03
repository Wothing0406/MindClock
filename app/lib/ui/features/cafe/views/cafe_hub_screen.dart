import 'package:flutter/material.dart';

import '../../../../data/debug/debug_fixture_cafe_npc_gateway.dart';
import '../../../../domain/cafe/cafe_map_spec.dart';
import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/models/study_focus_models.dart';
import '../../../../domain/services/cafe_npc_gateway.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../guest_shell/view_models/guest_workspace_view_model.dart';
import '../../study_focus/view_models/study_focus_view_model.dart';
import 'cafe_game_settings_panel.dart';
import 'cafe_playable_canvas.dart';
import 'cafe_quest_and_pact_sheet.dart';

/// Tab `Quán Cafe` (`V2-01` + `T097`): bản đồ 2D có logic va chạm/chống cấn góc & 14 NPC Gemini.
///
/// Bảo toàn mọi đồng hồ tập trung đang chạy và hiển thị nhanh cài đặt đồ họa/FPS hiện tại.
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
  final VoidCallback? onOpenSettingsTab;

  String _qualityLabelVi(String q) => switch (q) {
        'low' => 'Thấp',
        'high' => 'Cao',
        _ => 'Trung bình',
      };

  String _characterLabelVi(String id) =>
      id == 'gia-huy' ? 'Gia Huy (Nam)' : 'An Nhiên (Nữ)';

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final StudyFocusSessionSnapshot? activeStudy =
        studyViewModel?.activeSnapshot;
    final bool hasOngoingTimer =
        activeStudy != null && activeStudy.status.isOngoing;

    return SingleChildScrollView(
      key: const ValueKey<String>('cafe-hub-screen'),
      padding: EdgeInsets.all(mc.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text('Quán Cafe MindClock', style: mc.screenTitleStyle),
              MindClockStatusPill(
                label:
                    '${_qualityLabelVi(cafeSettings.graphicsQuality)} · ${cafeSettings.targetFps} FPS',
                accentWarm: false,
              ),
              ActionChip(
                key: const ValueKey<String>('cafe-quick-mute-toggle'),
                backgroundColor:
                    cafeSettings.audioMuted ? mc.sunriseSoft : mc.primarySoft,
                side: BorderSide(
                  color: cafeSettings.audioMuted ? mc.sunrise : mc.primary,
                ),
                label: Text(
                  cafeSettings.audioMuted
                      ? 'Âm Cafe: Tắt'
                      : 'BGM ${(cafeSettings.bgmVolume * 100).round()}% · SFX ${(cafeSettings.sfxVolume * 100).round()}%',
                  style: mc.chipLabelStyle,
                ),
                onPressed: onUpdateCafeSettings != null
                    ? () => onUpdateCafeSettings!(
                          cafeSettings.copyWith(
                            audioMuted: !cafeSettings.audioMuted,
                          ),
                        )
                    : onOpenSettingsTab,
              ),
            ],
          ),
          SizedBox(height: mc.space8),
          Text(
            'Học một mình, ghép bàn cùng bạn bè và hỏi bài 10+ NPC theo môn THPT/ĐGNL.',
            style: mc.captionStyle,
          ),
          SizedBox(height: mc.space16),
          MindClockCard(
            highlighted: hasOngoingTimer,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    MindClockIcon(MindClockIconKind.book, color: mc.primary),
                    SizedBox(width: mc.space8),
                    Expanded(
                      child: Text(
                        hasOngoingTimer
                            ? 'Phiên học đang mở: ${activeStudy.taskTitle}'
                            : 'Vào bàn học & Đồng hồ tập trung',
                        style: mc.sectionTitleStyle,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: mc.space8),
                Text(
                  hasOngoingTimer
                      ? 'Trạng thái: ${activeStudy.status == StudyFocusStatus.interrupted ? "Tạm gián đoạn" : "Đang chạy"} · Mở lại ngay mà không mất thời gian đã học.'
                      : 'Chọn nhịp Học ngắt quãng (25p) hoặc Chuyên sâu, kèm ghép phòng học mở theo môn.',
                  style: mc.bodyStyle,
                ),
                SizedBox(height: mc.space12),
                MindClockButton(
                  key: const ValueKey<String>('cafe-open-study-space'),
                  label: hasOngoingTimer
                      ? 'Quay lại đồng hồ đang học'
                      : 'Vào Quán Cafe & Bắt đầu học',
                  icon: MindClockIconKind.play,
                  onPressed: onOpenStudySpace,
                ),
              ],
            ),
          ),
          SizedBox(height: mc.space16),
          if (workspaceViewModel != null) ...<Widget>[
            _CafeEconomyAndQuestCard(
              viewModel: workspaceViewModel!,
              cafeNpcGateway: cafeNpcGateway,
            ),
            SizedBox(height: mc.space16),
          ],
          CafePlayableStageCard(
            cafeSettings: cafeSettings,
            npcGateway: cafeNpcGateway ?? const DebugFixtureCafeNpcGateway(),
            mediaPickerGateway: mediaPickerGateway,
            gradeLevel: gradeLevel,
            isAuthenticated: isAuthenticated,
            onInteractZone: (CafeInteractionZone zone) {
              if (workspaceViewModel != null &&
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
          SizedBox(height: mc.space16),
          MindClockCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Nhân vật & Khung hình 2D', style: mc.sectionTitleStyle),
                SizedBox(height: mc.space8),
                Text(
                  'Nhân vật đang chọn: ${_characterLabelVi(cafeSettings.cafeCharacterId)}',
                  style: mc.bodyStyle,
                ),
                SizedBox(height: mc.space4),
                Text(
                  'Cấu hình hiển thị: ${_qualityLabelVi(cafeSettings.graphicsQuality)} · ${cafeSettings.targetFps} FPS${cafeSettings.reduceMotion ? " · Giảm chuyển động" : ""}',
                  style: mc.captionStyle,
                ),
                SizedBox(height: mc.space12),
                const MindClockNoticeBanner(
                  message:
                      'Bản đồ 2D đã tích hợp va chạm bàn chân (Foot-Hitbox), chống cấn góc & 14 NPC Gemini theo môn. Chạm/kéo trên sàn hoặc nhấn D-pad để di chuyển qua 4 phòng.',
                  isWarm: false,
                ),
                if (onUpdateCafeSettings != null) ...<Widget>[
                  SizedBox(height: mc.space12),
                  MindClockButton(
                    key: const ValueKey<String>('cafe-open-game-settings-sheet'),
                    label: 'Cài đặt Game tại đây (Âm lượng & Đồ họa)',
                    icon: MindClockIconKind.volumeOn,
                    variant: MindClockButtonVariant.primary,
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
                ],
                if (onOpenSettingsTab != null) ...<Widget>[
                  SizedBox(height: mc.space8),
                  MindClockButton(
                    key: const ValueKey<String>('cafe-open-settings-tab'),
                    label: 'Mở Cài đặt App & Hồ sơ ở tab Tôi',
                    icon: MindClockIconKind.user,
                    variant: MindClockButtonVariant.secondary,
                    onPressed: onOpenSettingsTab,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CafeEconomyAndQuestCard extends StatelessWidget {
  const _CafeEconomyAndQuestCard({
    required this.viewModel,
    this.cafeNpcGateway,
  });

  final GuestWorkspaceViewModel viewModel;
  final CafeNpcGateway? cafeNpcGateway;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (BuildContext context, _) {
        final CafeEconomyState economy = viewModel.cafeEconomy;
        final List<CafeQuestViewItem> quests = viewModel.cafeQuests;
        final int claimableCount =
            quests.where((CafeQuestViewItem q) => q.canClaim).length;
        return MindClockCard(
          key: const ValueKey<String>('cafe-economy-summary-card'),
          highlighted: claimableCount > 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: mc.space8,
                runSpacing: mc.space8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text('Nhiệm vụ & Xu Cafe', style: mc.sectionTitleStyle),
                  MindClockStatusPill(
                    key: const ValueKey<String>('cafe-hub-coins-pill'),
                    label: '${economy.cafeCoins} Xu Cafe',
                    accentWarm: true,
                  ),
                  MindClockStatusPill(
                    key: const ValueKey<String>('cafe-hub-emotion-pill'),
                    label: 'Tâm trạng: ${economy.currentEmotion.labelVi}',
                    accentWarm: false,
                  ),
                ],
              ),
              SizedBox(height: mc.space8),
              Text(
                claimableCount > 0
                    ? 'Có $claimableCount nhiệm vụ sẵn sàng nhận thưởng! Dậy đúng giờ & chăm vào phòng học đều tích Xu.'
                    : 'Dậy đúng giờ (+10..15 Xu), chăm vào phòng học (+8 Xu) và bật Quỹ Trà Sữa / Chốt sổ 60% theo môn lớp bạn.',
                style: mc.captionStyle,
              ),
              SizedBox(height: mc.space12),
              Wrap(
                spacing: mc.space8,
                runSpacing: mc.space8,
                children: <Widget>[
                  MindClockButton(
                    key: const ValueKey<String>('cafe-open-quest-board'),
                    label: claimableCount > 0
                        ? 'Nhận thưởng Nhiệm vụ ($claimableCount)'
                        : 'Mở Bảng Nhiệm Vụ',
                    icon: MindClockIconKind.sunrise,
                    expand: false,
                    onPressed: () => showCafeQuestAndPactSheet(
                      context: context,
                      viewModel: viewModel,
                      cafeNpcGateway: cafeNpcGateway,
                      openPactRunnerTab: false,
                    ),
                  ),
                  MindClockButton(
                    key: const ValueKey<String>('cafe-open-pact-runner'),
                    label: 'Đề 60% · Cầu cứu 5p · Quỹ Trà Sữa',
                    icon: MindClockIconKind.book,
                    variant: MindClockButtonVariant.secondary,
                    expand: false,
                    onPressed: () => showCafeQuestAndPactSheet(
                      context: context,
                      viewModel: viewModel,
                      cafeNpcGateway: cafeNpcGateway,
                      initialPactMode: CafePactMode.milkTeaGroupFund,
                      openPactRunnerTab: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
