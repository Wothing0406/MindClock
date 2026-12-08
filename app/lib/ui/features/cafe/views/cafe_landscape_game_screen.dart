import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/debug/debug_fixture_cafe_npc_gateway.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/services/cafe_npc_gateway.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../../domain/services/study_speech_gateway.dart';
import '../../guest_shell/view_models/guest_workspace_view_model.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../../study_focus/view_models/study_focus_view_model.dart';
import 'cafe_game_settings_panel.dart';
import '../cafe_palette.dart';
import 'cafe_playable_canvas.dart';
import 'cafe_quest_and_pact_sheet.dart';
import 'godot_cafe_fullscreen_host.dart';

/// Màn hình Chơi Game Cafe 2D Xoay Ngang Toàn Màn Hình (`16:9 Landscape`).
///
/// Dùng chung `StudyFocusViewModel` nên xoay ngang/dọc vẫn giữ nguyên từng giây đốt giờ.
class CafeLandscapeGameScreen extends StatefulWidget {
  const CafeLandscapeGameScreen({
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
    this.onUpdateCafeSettings,
    this.onOpenFriendRooms,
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
  final ValueChanged<CafeGraphicsSettings>? onUpdateCafeSettings;
  final VoidCallback? onOpenFriendRooms;

  @override
  State<CafeLandscapeGameScreen> createState() =>
      _CafeLandscapeGameScreenState();
}

class _CafeLandscapeGameScreenState extends State<CafeLandscapeGameScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(_enterLandscapeMode());
  }

  @override
  void dispose() {
    unawaited(_restorePortraitMode());
    super.dispose();
  }

  Future<void> _enterLandscapeMode() async {
    try {
      await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } catch (_) {}
  }

  Future<void> _restorePortraitMode() async {
    try {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
        DeviceOrientation.portraitUp,
      ]);
    } catch (_) {}
  }

  Future<void> _exitToApp() async {
    unawaited(_restorePortraitMode());
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final GuestWorkspaceViewModel? vm = widget.workspaceViewModel;
    final Widget content = Builder(
      builder: (BuildContext ctx) {
        final CafeGraphicsSettings currentSettings =
            vm?.cafeSettings ?? widget.cafeSettings;
        return Scaffold(
          key: const ValueKey<String>('cafe-landscape-game-screen'),
          backgroundColor: CafeStudyPalette.backdropNight,
          body: SafeArea(
            child: GodotCafeFullscreenHost.shouldUseNativeGodotView
                ? GodotCafeFullscreenHost(
                    cafeSettings: currentSettings,
                    workspaceViewModel: vm,
                    personalViewModel: widget.personalViewModel,
                    studyViewModel: widget.studyViewModel,
                    gradeLevel: widget.gradeLevel,
                    onUpdateCafeSettings: widget.onUpdateCafeSettings,
                    onToggleLandscape: _exitToApp,
                    isLandscapeFullscreen: true,
                  )
                : CafePlayableStageCard(
              immersiveLandscape: true,
              cafeSettings: currentSettings,
              workspaceViewModel: vm,
              studyViewModel: widget.studyViewModel,
              coins: vm?.cafeEconomy.cafeCoins,
              npcGateway:
                  widget.cafeNpcGateway ?? const DebugFixtureCafeNpcGateway(),
              mediaPickerGateway: widget.mediaPickerGateway,
              speechGateway: widget.speechGateway,
              gradeLevel: widget.gradeLevel,
              isAuthenticated: widget.isAuthenticated,
              onOpenFriendRooms: widget.onOpenFriendRooms,
              onOpenQuests: vm != null
                  ? () => showCafeQuestAndPactSheet(
                        context: ctx,
                        viewModel: vm,
                        cafeNpcGateway: widget.cafeNpcGateway,
                        openPactRunnerTab: false,
                      )
                  : null,
              onOpenGameSettings: widget.onUpdateCafeSettings != null
                  ? () => showCafeGameSettingsSheet(
                        context: ctx,
                        initialSettings: currentSettings,
                        onChanged: widget.onUpdateCafeSettings!,
                        listenable: vm,
                        currentSettingsReader:
                            vm != null ? () => vm.cafeSettings : null,
                      )
                  : null,
              onExitLandscape: _exitToApp,
            ),
          ),
        );
      },
    );

    if (vm != null) {
      return ListenableBuilder(listenable: vm, builder: (_, __) => content);
    }
    return content;
  }
}
