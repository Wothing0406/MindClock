import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/guest_workspace.dart';
import '../../guest_shell/view_models/guest_workspace_view_model.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../../study_focus/view_models/study_focus_view_model.dart';
import '../cafe_palette.dart';
import 'cafe_hub_screen.dart';
import 'godot_cafe_fullscreen_host.dart';

class CafeLandscapeGameScreen extends StatefulWidget {
  const CafeLandscapeGameScreen({
    super.key,
    required this.cafeSettings,
    this.workspaceViewModel,
    this.personalViewModel,
    this.studyViewModel,
    this.gradeLevel,
    this.initialSubjectCode,
    this.isAuthenticated = false,
    this.onUpdateCafeSettings,
    this.onOpenFriendRooms,
  });

  final CafeGraphicsSettings cafeSettings;
  final GuestWorkspaceViewModel? workspaceViewModel;
  final PersonalFlowViewModel? personalViewModel;
  final StudyFocusViewModel? studyViewModel;
  final String? gradeLevel;
  final String? initialSubjectCode;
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
    Widget buildBody() {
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
                  initialSubjectCode: widget.initialSubjectCode,
                  onUpdateCafeSettings: widget.onUpdateCafeSettings,
                  onToggleLandscape: _exitToApp,
                  isLandscapeFullscreen: true,
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: CafeBurnClockDock(
                    immersiveLandscape: true,
                    workspaceViewModel: vm,
                    studyViewModel: widget.studyViewModel,
                    onOpenFriendRooms: widget.onOpenFriendRooms,
                    onExitLandscape: _exitToApp,
                  ),
                ),
        ),
      );
    }

    if (vm != null) {
      return ListenableBuilder(listenable: vm, builder: (_, __) => buildBody());
    }
    return buildBody();
  }
}
