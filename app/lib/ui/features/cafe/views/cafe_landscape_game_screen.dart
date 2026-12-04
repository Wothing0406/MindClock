import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/debug/debug_fixture_cafe_npc_gateway.dart';
import '../../../../domain/cafe/cafe_map_spec.dart';
import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/services/cafe_npc_gateway.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../guest_shell/view_models/guest_workspace_view_model.dart';
import 'cafe_game_settings_panel.dart';
import 'cafe_playable_canvas.dart';
import 'cafe_quest_and_pact_sheet.dart';

/// Màn hình Chơi Quán Cafe 2D Xoay Ngang Toàn Màn Hình (`16:9 Landscape RPG`).
///
/// Tự động chuyển hướng thiết bị sang ngang (`landscapeLeft`/`landscapeRight`) khi vào
/// và khôi phục dọc (`portraitUp`) khi thoát về ứng dụng.
class CafeLandscapeGameScreen extends StatefulWidget {
  const CafeLandscapeGameScreen({
    super.key,
    required this.cafeSettings,
    this.workspaceViewModel,
    this.cafeNpcGateway,
    this.mediaPickerGateway,
    this.gradeLevel,
    this.isAuthenticated = false,
    this.onUpdateCafeSettings,
    this.onOpenStudySpace,
    this.onOpenArena,
  });

  final CafeGraphicsSettings cafeSettings;
  final GuestWorkspaceViewModel? workspaceViewModel;
  final CafeNpcGateway? cafeNpcGateway;
  final MediaPickerGateway? mediaPickerGateway;
  final String? gradeLevel;
  final bool isAuthenticated;
  final ValueChanged<CafeGraphicsSettings>? onUpdateCafeSettings;
  final VoidCallback? onOpenStudySpace;
  final VoidCallback? onOpenArena;

  @override
  State<CafeLandscapeGameScreen> createState() => _CafeLandscapeGameScreenState();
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
    } catch (_) {
      // Giữ an toàn trong môi trường widget test không có SystemChrome native.
    }
  }

  Future<void> _restorePortraitMode() async {
    try {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
        DeviceOrientation.portraitUp,
      ]);
    } catch (_) {
      // Giữ an toàn trong môi trường widget test.
    }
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
          backgroundColor: const Color(0xFF1F1A17),
          body: SafeArea(
            child: CafePlayableStageCard(
              immersiveLandscape: true,
              cafeSettings: currentSettings,
              coins: vm?.cafeEconomy.cafeCoins,
              npcGateway:
                  widget.cafeNpcGateway ?? const DebugFixtureCafeNpcGateway(),
              mediaPickerGateway: widget.mediaPickerGateway,
              gradeLevel: widget.gradeLevel,
              isAuthenticated: widget.isAuthenticated,
              onOpenQuests: vm != null
                  ? () => showCafeQuestAndPactSheet(
                        context: ctx,
                        viewModel: vm,
                        cafeNpcGateway: widget.cafeNpcGateway,
                        openPactRunnerTab: false,
                      )
                  : null,
              onOpenArena: widget.onOpenArena != null
                  ? () async {
                      await _exitToApp();
                      widget.onOpenArena?.call();
                    }
                  : null,
              onOpenGameSettings: (widget.onUpdateCafeSettings ?? vm?.saveCafeSettings) != null
                  ? () => showCafeGameSettingsSheet(
                        context: ctx,
                        initialSettings: currentSettings,
                        onChanged:
                            (widget.onUpdateCafeSettings ?? vm!.saveCafeSettings),
                        listenable: vm,
                        currentSettingsReader:
                            vm != null ? () => vm.cafeSettings : null,
                      )
                  : null,
              onExitLandscape: _exitToApp,
              onInteractZone: (CafeInteractionZone zone) async {
                if (widget.onOpenArena != null &&
                    (zone.id.contains('portal') ||
                        zone.id.contains('boss') ||
                        zone.id.contains('arena'))) {
                  await _exitToApp();
                  widget.onOpenArena!();
                } else if (vm != null &&
                    (zone.id.contains('barista') ||
                        zone.id.contains('jukebox') ||
                        zone.id.contains('table'))) {
                  await showCafeQuestAndPactSheet(
                    context: ctx,
                    viewModel: vm,
                    cafeNpcGateway: widget.cafeNpcGateway,
                    initialPactMode: zone.id.contains('group')
                        ? CafePactMode.milkTeaGroupFund
                        : CafePactMode.deep60,
                    openPactRunnerTab: !zone.id.contains('barista'),
                  );
                } else if (widget.onOpenStudySpace != null) {
                  await _exitToApp();
                  widget.onOpenStudySpace!();
                }
              },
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
