import 'package:flutter/material.dart';

import '../../../../data/repositories/local_study_focus_repository.dart';
import '../../../../data/services/local_key_value_store.dart';
import '../../../../domain/cafe/cafe_playable_roster.dart';
import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/models/study_focus_models.dart';
import '../../../../domain/services/study_focus_bridge.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../guest_shell/view_models/guest_workspace_view_model.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../../study_focus/view_models/study_focus_view_model.dart';
import '../cafe_palette.dart';
import 'cafe_game_settings_panel.dart';
import 'cafe_landscape_game_screen.dart';
import 'godot_cafe_fullscreen_host.dart';

class CafeHubScreen extends StatelessWidget {
  const CafeHubScreen({
    super.key,
    required this.cafeSettings,
    this.workspaceViewModel,
    this.personalViewModel,
    this.studyViewModel,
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
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 40,
                          height: 40,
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
                          child: Text(
                            activeHero.shortLabelVi,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: mc.bodyStrongStyle.copyWith(
                              color: CafeStudyPalette.hudText,
                            ),
                          ),
                        ),
                      ],
                    ),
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
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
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
                            backgroundColor:
                                CafeStudyPalette.hudSurfaceElevated,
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
                          key: const ValueKey<String>(
                              'cafe-launch-landscape-btn'),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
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
              CafeBurnClockDock(
                workspaceViewModel: workspaceViewModel,
                studyViewModel: studyViewModel,
                onOpenFriendRooms: onOpenFriendRooms,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CafeBurnClockDock extends StatefulWidget {
  const CafeBurnClockDock({
    super.key,
    this.workspaceViewModel,
    this.studyViewModel,
    this.onOpenFriendRooms,
    this.onExitLandscape,
    this.immersiveLandscape = false,
  });

  final GuestWorkspaceViewModel? workspaceViewModel;
  final StudyFocusViewModel? studyViewModel;
  final VoidCallback? onOpenFriendRooms;
  final VoidCallback? onExitLandscape;
  final bool immersiveLandscape;

  @override
  State<CafeBurnClockDock> createState() => _CafeBurnClockDockState();
}

class _CafeBurnClockDockState extends State<CafeBurnClockDock> {
  StudyFocusViewModel? _ownedFallbackVm;
  bool _showBaristaMenu = false;

  StudyFocusViewModel get _vm => widget.studyViewModel ?? _ownedFallbackVm!;

  @override
  void initState() {
    super.initState();
    if (widget.studyViewModel == null) {
      _ownedFallbackVm = StudyFocusViewModel(
        repository: LocalStudyFocusRepository(store: InMemoryKeyValueStore()),
        bridge: const UnboundStudyFocusBridge(),
        enablePeriodicTicker: false,
      )..initialize();
    }
  }

  @override
  void dispose() {
    _ownedFallbackVm?.dispose();
    super.dispose();
  }

  String _formatClock(int totalSeconds) {
    final int safe = totalSeconds < 0 ? 0 : totalSeconds;
    final String m = (safe ~/ 60).toString().padLeft(2, '0');
    final String s = (safe % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _claimBurnReward(StudyFocusSessionSnapshot snap) async {
    final int mins = snap.durationMinutes;
    final GuestWorkspaceViewModel? wvm = widget.workspaceViewModel;
    if (wvm != null) {
      await wvm.addMindClockFocusMinutes(mins);
      await wvm.recordPactOutcome(
        mode: CafePactMode.deep60,
        rewardCoins: mins,
        reasonVi: 'Đốt giờ tập trung ${mins}p tại Quán Cafe',
        nextEmotion: CafeCharacterEmotion.proud,
      );
    }
    if (!snap.status.isTerminal) {
      await _vm.finishSession(early: false);
    }
    await _vm.saveFinishedSession();
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        _vm,
        if (widget.workspaceViewModel != null) widget.workspaceViewModel!,
      ]),
      builder: (BuildContext context, _) {
        final StudyFocusSessionSnapshot? snap = _vm.activeSnapshot;
        final bool active = snap != null;
        return Container(
          key: ValueKey<String>(
            widget.immersiveLandscape
                ? 'cafe-landscape-stage'
                : 'cafe-burn-clock-dock',
          ),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: CafeStudyPalette.hudSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: CafeStudyPalette.hudBorderSubtle),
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
                  Text(
                    'Bàn học tập trung',
                    style: mc.sectionTitleStyle.copyWith(
                      color: CafeStudyPalette.hudText,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: <Widget>[
                      ActionChip(
                        key: const ValueKey<String>('cafe-open-barista-btn'),
                        label: const Text('Gọi nước'),
                        onPressed: () =>
                            setState(() => _showBaristaMenu = !_showBaristaMenu),
                      ),
                      if (widget.onOpenFriendRooms != null)
                        ActionChip(
                          key: const ValueKey<String>('cafe-open-friend-rooms'),
                          label: const Text('Phòng bạn bè'),
                          onPressed: widget.onOpenFriendRooms,
                        ),
                      if (widget.onExitLandscape != null)
                        ActionChip(
                          key: const ValueKey<String>('cafe-exit-landscape-btn'),
                          label: const Text('Thu gọn'),
                          onPressed: widget.onExitLandscape,
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (active)
                Container(
                  key: const ValueKey<String>('cafe-inroom-clock-bar'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: CafeStudyPalette.hudSurfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        _formatClock(_vm.displayClockSeconds),
                        key: const ValueKey<String>('cafe-burn-live-clock'),
                        style: mc.screenTitleStyle.copyWith(
                          color: CafeStudyPalette.sunriseGold,
                        ),
                      ),
                      MindClockButton(
                        key: const ValueKey<String>('cafe-burn-finish-btn'),
                        label: 'Nhận +${snap.durationMinutes} Xu',
                        icon: MindClockIconKind.check,
                        expand: false,
                        onPressed: () => _claimBurnReward(snap),
                      ),
                    ],
                  ),
                )
              else ...<Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <int>[15, 25, 45, 60].map((int mins) {
                    return ChoiceChip(
                      key: ValueKey<String>('cafe-burn-dur-$mins'),
                      label: Text('$mins phút'),
                      selected: _vm.draftDurationMinutes == mins,
                      onSelected: (_) => _vm.setDurationMinutes(mins),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 12),
                MindClockButton(
                  key: const ValueKey<String>('cafe-burn-start-btn'),
                  label: 'Ngồi bàn bắt đầu học',
                  icon: MindClockIconKind.play,
                  onPressed: () => _vm.startSession(
                    overrideTaskTitle: 'Tập trung tại Quán Cafe',
                  ),
                ),
              ],
              if (_showBaristaMenu && widget.workspaceViewModel != null) ...<Widget>[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    ActionChip(
                      key: const ValueKey<String>('barista-buy-ca-phe-sua-da'),
                      label: const Text('Cà phê sữa đá · 10 Xu'),
                      onPressed: () => widget.workspaceViewModel!.spendCafeCoins(
                        cost: 10,
                        reasonVi: 'Gọi Cà phê sữa đá tại Quầy Barista',
                        category: 'cafe_menu_order',
                      ),
                    ),
                    ActionChip(
                      key: const ValueKey<String>('barista-buy-tra-dao'),
                      label: const Text('Trà đào cam sả · 12 Xu'),
                      onPressed: () => widget.workspaceViewModel!.spendCafeCoins(
                        cost: 12,
                        reasonVi: 'Gọi Trà đào cam sả tại Quầy Barista',
                        category: 'cafe_menu_order',
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
