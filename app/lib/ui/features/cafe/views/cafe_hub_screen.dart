import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../data/repositories/local_study_focus_repository.dart';
import '../../../../data/services/local_key_value_store.dart';
import '../../../../domain/cafe/cafe_playable_roster.dart';
import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/models/study_focus_models.dart';
import '../../../../domain/services/diagnostic_question_bank.dart';
import '../../../../domain/services/study_focus_bridge.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/math_formula_text.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../../shared/leaderboard_titles_card.dart';
import '../../../shared/topic_selector_bar.dart';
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
    this.initialSubjectCode,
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
  final String? initialSubjectCode;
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
          initialSubjectCode: initialSubjectCode,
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
            initialSubjectCode: initialSubjectCode,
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
              const SizedBox(height: 10),
              _CafeParityExtensionSection(
                initialGradeLevel: gradeLevel,
                initialSubjectCode: initialSubjectCode,
                workspaceViewModel: workspaceViewModel,
                personalViewModel: personalViewModel,
                studyViewModel: studyViewModel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CafeParityExtensionSection extends StatefulWidget {
  const _CafeParityExtensionSection({
    this.initialGradeLevel,
    this.initialSubjectCode,
    this.workspaceViewModel,
    this.personalViewModel,
    this.studyViewModel,
  });

  final String? initialGradeLevel;
  final String? initialSubjectCode;
  final GuestWorkspaceViewModel? workspaceViewModel;
  final PersonalFlowViewModel? personalViewModel;
  final StudyFocusViewModel? studyViewModel;

  @override
  State<_CafeParityExtensionSection> createState() =>
      _CafeParityExtensionSectionState();
}

class _CafeParityExtensionSectionState
    extends State<_CafeParityExtensionSection> {
  late int _grade;
  late String _subjectCode;
  late String _topicId;
  String? _equippedTitleId;

  @override
  void initState() {
    super.initState();
    final String rawGrade = widget.initialGradeLevel ?? '';
    _grade = rawGrade.contains('10')
        ? 10
        : (rawGrade.contains('11') ? 11 : 12);
    final String rawSubj = (widget.initialSubjectCode ?? 'TOAN').toUpperCase();
    _subjectCode = TopicSelectorBar.allSubjects.any((s) => s.code == rawSubj)
        ? rawSubj
        : 'TOAN';
    final List<CurriculumTopicOption> topics =
        TopicSelectorBar.topicsFor(_subjectCode);
    _topicId = topics.isNotEmpty ? topics.first.topicId : '';
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final String alias =
        widget.workspaceViewModel?.profile.alias ?? 'Học sinh MindClock';
    final int streakDays =
        widget.personalViewModel?.progressSummary.streak ??
            ((widget.workspaceViewModel?.hasCompletedAlarmToday ?? false)
                ? 1
                : 0);
    final int points = widget.personalViewModel?.progressSummary.xp ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TopicSelectorBar(
          gradeLevel: _grade,
          subjectCode: _subjectCode,
          topicId: _topicId,
          onGradeChanged: (int next) => setState(() => _grade = next),
          onSubjectChanged: (String next) {
            setState(() => _subjectCode = next);
            widget.studyViewModel?.setDraftSubjectCode(next);
          },
          onTopicChanged: (String next) => setState(() => _topicId = next),
        ),
        const SizedBox(height: 10),
        MindClockCard(
          key: const ValueKey<String>('t223-story-boss-summary-card'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Cốt truyện 4:59 sáng & Săn Boss', style: mc.sectionTitleStyle),
              const SizedBox(height: 6),
              Text(
                'Bốn chương tại Quán Học Bình Minh mở dần theo từng phiên học và trận Boss lỗi sai.',
                style: mc.captionStyle,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: const <String>[
                  'Thăm dò',
                  'Gây áp lực',
                  'Đánh điểm yếu',
                  'Cuồng nộ',
                  'Choáng x1,5',
                ]
                    .map(
                      (String lbl) => MindClockStatusPill(
                        label: lbl,
                        accentWarm: lbl == 'Cuồng nộ',
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        LeaderboardTitlesCard(
          selfAlias: alias,
          selfStreakDays: streakDays,
          selfBossWins: 0,
          selfPoints: points,
          equippedTitleId: _equippedTitleId,
          onEquipTitle: (TitleBadgeOption title) {
            setState(() => _equippedTitleId = title.titleId);
          },
        ),
      ],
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
  static const Map<String, String> _subjectLabelsVi = <String, String>{
    'TOAN': 'Toán',
    'VAT_LY': 'Vật lí',
    'HOA_HOC': 'Hóa học',
    'TIENG_ANH': 'Tiếng Anh',
  };

  static const Map<String, List<({String id, String label})>>
      _topicsBySubject = <String, List<({String id, String label})>>{
    'TOAN': <({String id, String label})>[
      (id: 'nguyen_ham_tich_phan', label: 'Nguyên hàm – Tích phân'),
      (id: 'khao_sat_ham_so', label: 'Đạo hàm & Cực trị'),
      (id: 'xac_suat_co_dieu_kien', label: 'Xác suất & Bayes'),
    ],
    'VAT_LY': <({String id, String label})>[
      (id: 'vat_ly_nhiet', label: 'Vật lí nhiệt'),
      (id: 'khi_ly_tuong', label: 'Khí lý tưởng'),
      (id: 'tu_truong_cam_ung', label: 'Cảm ứng điện từ'),
    ],
    'HOA_HOC': <({String id, String label})>[
      (id: 'este_lipid', label: 'Ester – Lipid'),
      (id: 'carbohydrate', label: 'Carbohydrate'),
      (id: 'dien_hoa_kim_loai', label: 'Pin điện & Điện phân'),
    ],
    'TIENG_ANH': <({String id, String label})>[
      (id: 'grammar_inversion', label: 'Đảo ngữ & Phân từ'),
      (id: 'leaflet_cloze', label: 'Đọc điền thông báo'),
    ],
  };

  StudyFocusViewModel? _ownedFallbackVm;
  bool _showBaristaMenu = false;
  String _selectedSubject = 'TOAN';
  String _selectedTopicId = 'nguyen_ham_tich_phan';

  final TextEditingController _chatController = TextEditingController();
  final List<String> _deskNotes = <String>[];

  bool _checkoutOpen = false;
  List<DiagnosticQuestion> _checkoutQuestions = const <DiagnosticQuestion>[];
  final Map<int, int> _checkoutChoices = <int, int>{};
  int _checkoutRemainingSec = 90;
  DateTime? _checkoutOpenedAt;
  Timer? _checkoutTimer;
  String? _lastCheckoutBannerVi;

  StudyFocusViewModel get _vm => widget.studyViewModel ?? _ownedFallbackVm!;

  String get _selectedTopicLabel {
    final List<({String id, String label})> list =
        _topicsBySubject[_selectedSubject] ?? const <({String id, String label})>[];
    for (final ({String id, String label}) item in list) {
      if (item.id == _selectedTopicId) {
        return item.label;
      }
    }
    return list.isNotEmpty ? list.first.label : 'Chuyên đề ôn tập';
  }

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
    _checkoutTimer?.cancel();
    _chatController.dispose();
    _ownedFallbackVm?.dispose();
    super.dispose();
  }

  String _formatClock(int totalSeconds) {
    final int safe = totalSeconds < 0 ? 0 : totalSeconds;
    final String m = (safe ~/ 60).toString().padLeft(2, '0');
    final String s = (safe % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  List<DiagnosticQuestion> _pickThreeMcqQuestions(String subjectCode) {
    final List<DiagnosticQuestion> subjectMcqs = DiagnosticQuestionBank.catalog
        .where(
          (DiagnosticQuestion q) =>
              q.subjectCode == subjectCode &&
              q.questionFormat == 'mcq' &&
              q.options.length >= 4,
        )
        .toList(growable: false);
    final List<DiagnosticQuestion> fallbackMcqs = DiagnosticQuestionBank.catalog
        .where(
          (DiagnosticQuestion q) =>
              q.questionFormat == 'mcq' && q.options.length >= 4,
        )
        .toList(growable: false);
    final List<DiagnosticQuestion> out = <DiagnosticQuestion>[];
    for (final DiagnosticQuestion q in <DiagnosticQuestion>[
      ...subjectMcqs,
      ...fallbackMcqs,
    ]) {
      if (!out.any((DiagnosticQuestion x) => x.id == q.id)) {
        out.add(q);
      }
      if (out.length == 3) {
        break;
      }
    }
    return out;
  }

  void _openShiftCheckout(StudyFocusSessionSnapshot snap) {
    _checkoutTimer?.cancel();
    setState(() {
      _checkoutOpen = true;
      _checkoutQuestions = _pickThreeMcqQuestions(_selectedSubject);
      _checkoutChoices.clear();
      _checkoutRemainingSec = 90;
      _checkoutOpenedAt = DateTime.now();
      _lastCheckoutBannerVi = null;
    });
    _checkoutTimer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted || !_checkoutOpen) {
        t.cancel();
        return;
      }
      final int elapsed = DateTime.now()
          .difference(_checkoutOpenedAt ?? DateTime.now())
          .inSeconds;
      final int nextRem = (90 - elapsed).clamp(0, 90);
      setState(() => _checkoutRemainingSec = nextRem);
      if (elapsed > 90) {
        t.cancel();
        _finalizeShiftCheckout(snap, timedOut: true);
      }
    });
  }

  Future<void> _finalizeShiftCheckout(
    StudyFocusSessionSnapshot snap, {
    bool timedOut = false,
    bool skipped = false,
  }) async {
    _checkoutTimer?.cancel();
    final int elapsedSec = timedOut
        ? 91
        : DateTime.now()
            .difference(_checkoutOpenedAt ?? DateTime.now())
            .inSeconds;
    int correctCount = 0;
    if (!skipped) {
      for (int i = 0; i < _checkoutQuestions.length; i++) {
        if (_checkoutChoices[i] == _checkoutQuestions[i].correctIndex) {
          correctCount += 1;
        }
      }
    }
    double ratio = 0.0;
    if (!skipped && elapsedSec <= 90) {
      if (correctCount >= 2) {
        ratio = 1.0;
      } else if (correctCount == 1) {
        ratio = 0.5;
      }
    }
    final int mins = snap.durationMinutes;
    final int awardedMins = (mins * ratio).round();
    final int awardedCoins = (mins * ratio).round();
    final GuestWorkspaceViewModel? wvm = widget.workspaceViewModel;
    if (wvm != null && awardedMins > 0) {
      await wvm.addMindClockFocusMinutes(awardedMins);
      await wvm.recordPactOutcome(
        mode: CafePactMode.deep60,
        rewardCoins: awardedCoins,
        reasonVi: 'Chốt ca ${awardedMins}p ($_selectedTopicLabel)',
        nextEmotion: CafeCharacterEmotion.proud,
      );
    }
    if (!snap.status.isTerminal) {
      await _vm.finishSession(early: ratio == 0.0);
    }
    if (awardedMins > 0) {
      await _vm.saveFinishedSession();
    } else {
      await _vm.discardActiveSession();
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _checkoutOpen = false;
      _checkoutQuestions = const <DiagnosticQuestion>[];
      _checkoutChoices.clear();
      if (awardedCoins > 0) {
        _lastCheckoutBannerVi =
            'Chốt ca đúng $correctCount/3 câu · +$awardedMins phút học thật & +$awardedCoins Xu!';
      } else if (timedOut) {
        _lastCheckoutBannerVi =
            'Quá 90 giây chốt ca nên ca này nhận 0 phút học thật và 0 Xu.';
      } else {
        _lastCheckoutBannerVi =
            'Chưa đạt bài chốt ca ($correctCount/3 câu) nên ca này nhận 0 phút học thật và 0 Xu.';
      }
    });
  }

  void _sendDeskNote(bool chatLocked) {
    if (chatLocked) {
      return;
    }
    final String text = _chatController.text.trim();
    if (text.isEmpty) {
      return;
    }
    setState(() {
      _deskNotes.add(text);
      if (_deskNotes.length > 3) {
        _deskNotes.removeAt(0);
      }
      _chatController.clear();
    });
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
        final bool chatLocked =
            active && snap.status == StudyFocusStatus.running;
        final List<({String id, String label})> topics =
            _topicsBySubject[_selectedSubject] ??
                const <({String id, String label})>[];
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
              if (_lastCheckoutBannerVi != null) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  key: const ValueKey<String>('cafe-checkout-result-banner'),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: CafeStudyPalette.hudSurfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _lastCheckoutBannerVi!,
                    style: mc.bodyStyle.copyWith(
                      color: CafeStudyPalette.hudText,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (active) ...<Widget>[
                Container(
                  key: const ValueKey<String>('cafe-inroom-clock-bar'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: CafeStudyPalette.hudSurfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      MathFormulaText(
                        '${_subjectLabelsVi[_selectedSubject] ?? _selectedSubject} · $_selectedTopicLabel',
                        style: mc.captionStyle.copyWith(
                          color: CafeStudyPalette.hudTextMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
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
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              ActionChip(
                                key: const ValueKey<String>(
                                  'cafe-burn-pause-toggle-btn',
                                ),
                                label: Text(
                                  chatLocked ? 'Nghỉ giải lao' : 'Học tiếp',
                                ),
                                onPressed: () {
                                  if (chatLocked) {
                                    _vm.pauseSession();
                                  } else {
                                    _vm.resumeSession();
                                  }
                                },
                              ),
                              MindClockButton(
                                key: const ValueKey<String>(
                                  'cafe-burn-finish-btn',
                                ),
                                label: 'Chốt ca 3 câu',
                                icon: MindClockIconKind.check,
                                expand: false,
                                onPressed: () => _openShiftCheckout(snap),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_checkoutOpen) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    key: const ValueKey<String>('cafe-checkout-90s-panel'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: CafeStudyPalette.hudSurfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: CafeStudyPalette.sunriseGold),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Chốt ca 3 câu · Còn ${_checkoutRemainingSec}s (đúng từ 2/3 câu nhận đủ +${snap.durationMinutes} Xu)',
                          style: mc.bodyStrongStyle.copyWith(
                            color: CafeStudyPalette.sunriseGold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (int qi = 0;
                            qi < _checkoutQuestions.length;
                            qi++) ...<Widget>[
                          MathFormulaText(
                            'Câu ${qi + 1}: ${_checkoutQuestions[qi].prompt}',
                            style: mc.bodyStyle.copyWith(
                              color: CafeStudyPalette.hudText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: List<Widget>.generate(
                              4,
                              (int oi) => ChoiceChip(
                                key: ValueKey<String>(
                                  'cafe-checkout-q$qi-opt-$oi',
                                ),
                                label: MathFormulaText(
                                  '${const <String>['A', 'B', 'C', 'D'][oi]}. ${_checkoutQuestions[qi].options[oi]}',
                                  style: mc.bodyStrongStyle.copyWith(fontSize: 13.5),
                                ),
                                selected: _checkoutChoices[qi] == oi,
                                onSelected: (_) =>
                                    setState(() => _checkoutChoices[qi] = oi),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            MindClockButton(
                              key: const ValueKey<String>(
                                'cafe-checkout-submit-btn',
                              ),
                              label: 'Nộp chốt ca',
                              icon: MindClockIconKind.check,
                              expand: false,
                              onPressed: _checkoutChoices.length <
                                      _checkoutQuestions.length
                                  ? null
                                  : () => _finalizeShiftCheckout(snap),
                            ),
                            MindClockButton(
                              key: const ValueKey<String>(
                                'cafe-checkout-skip-btn',
                              ),
                              label: 'Bỏ ca (0 Xu)',
                              variant: MindClockButtonVariant.secondary,
                              expand: false,
                              onPressed: () => _finalizeShiftCheckout(
                                snap,
                                skipped: true,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ] else ...<Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _subjectLabelsVi.entries.map((
                    MapEntry<String, String> entry,
                  ) {
                    return ChoiceChip(
                      key: ValueKey<String>('cafe-focus-subj-${entry.key}'),
                      label: Text(entry.value),
                      selected: _selectedSubject == entry.key,
                      onSelected: (_) {
                        final List<({String id, String label})> nextTopics =
                            _topicsBySubject[entry.key] ??
                                const <({String id, String label})>[];
                        setState(() {
                          _selectedSubject = entry.key;
                          if (nextTopics.isNotEmpty) {
                            _selectedTopicId = nextTopics.first.id;
                          }
                        });
                        _vm.setDraftSubjectCode(entry.key);
                      },
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: topics.map((({String id, String label}) t) {
                    return ChoiceChip(
                      key: ValueKey<String>('cafe-focus-topic-${t.id}'),
                      label: Text(t.label),
                      selected: _selectedTopicId == t.id,
                      onSelected: (_) =>
                          setState(() => _selectedTopicId = t.id),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 10),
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
                  onPressed: () {
                    _vm.setDraftSubjectCode(_selectedSubject);
                    _vm.startSession(
                      overrideTaskTitle:
                          '${_subjectLabelsVi[_selectedSubject] ?? _selectedSubject} · $_selectedTopicLabel',
                    );
                  },
                ),
              ],
              const SizedBox(height: 12),
              Container(
                key: const ValueKey<String>('cafe-desk-chat-box'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CafeStudyPalette.hudSurfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      chatLocked
                          ? 'Trò chuyện bàn học · Đang khóa khi đồng hồ chạy'
                          : 'Trò chuyện bàn học',
                      style: mc.captionStyle.copyWith(
                        color: CafeStudyPalette.hudTextMuted,
                      ),
                    ),
                    for (final String note in _deskNotes)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '• $note',
                          style: mc.bodyStyle.copyWith(
                            color: CafeStudyPalette.hudText,
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            key: const ValueKey<String>('cafe-desk-chat-input'),
                            controller: _chatController,
                            enabled: !chatLocked,
                            onSubmitted: (_) => _sendDeskNote(chatLocked),
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: chatLocked
                                  ? 'Đang tập trung — mở lại khi nghỉ giải lao'
                                  : 'Nhắn trao đổi bài tập...',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        MindClockButton(
                          key: const ValueKey<String>(
                            'cafe-desk-chat-send-btn',
                          ),
                          label: chatLocked ? 'Khóa' : 'Gửi',
                          expand: false,
                          onPressed:
                              chatLocked ? null : () => _sendDeskNote(false),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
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
