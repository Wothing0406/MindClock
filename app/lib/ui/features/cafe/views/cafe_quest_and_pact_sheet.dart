import 'package:flutter/material.dart';

import '../../../../domain/game/solo_training_question_bank.dart';
import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/models/subject_catalog.dart';
import '../../../../domain/services/cafe_npc_gateway.dart';
import '../../../../domain/services/cafe_realtime_dialogue_service.dart';
import '../../../../domain/services/cafe_subject_quiz_service.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../guest_shell/view_models/guest_workspace_view_model.dart';
import 'retro_typewriter_vietsub_box.dart';

/// Mở hộp thoại/sheet **Bảng Nhiệm Vụ, Cảm Xúc & 3 Luồng Khế Ước Quán Cafe** (`T100`).
Future<void> showCafeQuestAndPactSheet({
  required BuildContext context,
  required GuestWorkspaceViewModel viewModel,
  CafeNpcGateway? cafeNpcGateway,
  String? initialSubjectCode,
  CafePactMode initialPactMode = CafePactMode.deep60,
  bool openPactRunnerTab = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.mc.paper,
    builder: (BuildContext sheetContext) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        builder: (BuildContext ctx, ScrollController scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            padding: EdgeInsets.all(ctx.mc.space16),
            child: CafeQuestAndPactPanel(
              viewModel: viewModel,
              cafeNpcGateway: cafeNpcGateway,
              initialSubjectCode: initialSubjectCode,
              initialPactMode: initialPactMode,
              initialTabIndex: openPactRunnerTab ? 1 : 0,
              onClose: () => Navigator.of(sheetContext).pop(),
            ),
          );
        },
      );
    },
  );
}

enum _PactStage {
  idle,
  answering,
  deepFailedChoice,
  breakNagging,
  rescueInvoiceChoice,
  rescueCarryQuestion,
  resolved,
}

/// Bảng tương tác chung:
/// 1) Ví **Xu Cafe**, **8 Cảm xúc nhân vật** & thoại Pixel `<= 44` ký tự/dòng.
/// 2) **Bảng Nhiệm Vụ** (Dậy đúng giờ, Chăm vào phòng học, Chốt sổ 60%, Gánh bạn Trà Sữa).
/// 3) Trình chạy **3 luồng Khế ước** theo **đúng môn + lớp THPT (10/11/12)**.
class CafeQuestAndPactPanel extends StatefulWidget {
  const CafeQuestAndPactPanel({
    super.key,
    required this.viewModel,
    this.cafeNpcGateway,
    this.initialSubjectCode,
    this.initialPactMode = CafePactMode.deep60,
    this.initialTabIndex = 0,
    this.onClose,
  });

  final GuestWorkspaceViewModel viewModel;
  final CafeNpcGateway? cafeNpcGateway;
  final String? initialSubjectCode;
  final CafePactMode initialPactMode;
  final int initialTabIndex;
  final VoidCallback? onClose;

  @override
  State<CafeQuestAndPactPanel> createState() => _CafeQuestAndPactPanelState();
}

class _CafeQuestAndPactPanelState extends State<CafeQuestAndPactPanel> {
  late int _sectionTab; // 0: Bảng Nhiệm Vụ, 1: Khế ước & Đề đúng môn
  late String _selectedSubjectCode;
  late String _selectedGradeLevel;
  late CafePactMode _selectedPactMode;

  _PactStage _stage = _PactStage.idle;
  CafeSubjectQuizSelection? _activeSelection;
  int _questionCursor = 0;
  int _correctCount = 0;
  bool _showHint = false;
  int _nagIndex = 0;
  int _seedCounter = 1;
  int _groupFundPoolCoins = 6;
  bool _teammateMissedSimulated = true;
  bool _resolvedPassed = false;
  List<String> _bubbleLines = const <String>[
    'Sẵn sàng mở bàn Cafe! Chọn nhiệm vụ hoặc thử đề.',
  ];
  String _speakerName = 'Minh Barista';

  @override
  void initState() {
    super.initState();
    _sectionTab = widget.initialTabIndex.clamp(0, 1);
    _selectedPactMode = widget.initialPactMode;
    final List<String> userSubjects =
        widget.viewModel.profile.selectedSubjectCodes;
    final String rawSubj = widget.initialSubjectCode ??
        (userSubjects.isNotEmpty ? userSubjects.first : 'math');
    _selectedSubjectCode = SubjectCatalog.normalizeCode(rawSubj);
    _selectedGradeLevel = CafeSubjectQuizService.normalizeGradeLevel(
      widget.viewModel.profile.gradeLevel,
    );
    _bubbleLines = CafePactDialogues.deepEntryLines(
      SubjectCatalog.nameFor(_selectedSubjectCode),
      _selectedGradeLevel,
    );
    final CafeNpcGateway? gw = widget.cafeNpcGateway;
    if (gw is CafeDynamicLineGateway) {
      CafeRealtimeDialogueService.instance.prewarmScenarios(
        gateway: gw,
        npcId: 'minh-barista',
        gradeLevel: _selectedGradeLevel,
        subjectCode: _selectedSubjectCode,
      );
      CafeRealtimeDialogueService.instance.prewarmScenarios(
        gateway: gw,
        npcId: 'linh-ban-hoc',
        gradeLevel: _selectedGradeLevel,
        subjectCode: _selectedSubjectCode,
      );
    }
  }

  String _speakerForMode(CafePactMode mode) => switch (mode) {
        CafePactMode.deep60 => 'Thầy Kiên / Bảo Thách Thức',
        CafePactMode.intervalBreak5m => 'Linh Bạn Học',
        CafePactMode.milkTeaGroupFund => 'Minh Barista',
      };

  Future<void> _startPactRun(CafePactMode mode) async {
    final int qCount = switch (mode) {
      CafePactMode.deep60 => 3,
      CafePactMode.intervalBreak5m => 1,
      CafePactMode.milkTeaGroupFund => 3,
    };

    if (mode == CafePactMode.milkTeaGroupFund) {
      final bool contributed = await widget.viewModel.spendCafeCoins(
        cost: CafeEconomyState.milkTeaMemberAnteCost,
        reasonVi: 'Góp Quỹ Trà Sữa Bàn Học (3 bạn)',
        nextEmotion: CafeCharacterEmotion.focused,
        category: 'pact',
      );
      if (!contributed && mounted) {
        setState(() {
          _selectedPactMode = mode;
          _speakerName = 'Minh Barista';
          _bubbleLines = wrapPixelLines44(
            'Chưa đủ 2 Xu góp quỹ! Làm 1 phiên học hoặc nhận thưởng nhiệm vụ nhé.',
          );
        });
        return;
      }
      _groupFundPoolCoins = CafeEconomyState.milkTeaMemberAnteCost * 3;
    } else {
      await widget.viewModel.setCharacterEmotion(CafeCharacterEmotion.focused);
    }

    final CafeSubjectQuizSelection selection =
        CafeSubjectQuizService.selectQuestions(
      subjectCode: _selectedSubjectCode,
      gradeLevel: _selectedGradeLevel,
      count: qCount,
      seed: _seedCounter++,
    );
    if (!mounted) return;
    setState(() {
      _selectedPactMode = mode;
      _activeSelection = selection;
      _questionCursor = 0;
      _correctCount = 0;
      _showHint = false;
      _nagIndex = 0;
      _resolvedPassed = false;
      _teammateMissedSimulated = true;
      _stage = _PactStage.answering;
      _speakerName = _speakerForMode(mode);
      _bubbleLines = switch (mode) {
        CafePactMode.deep60 => CafePactDialogues.deepEntryLines(
            selection.subjectNameVi,
            selection.requestedGradeLabel,
          ),
        CafePactMode.intervalBreak5m => CafePactDialogues.breakAskLines(
            selection.subjectNameVi,
            selection.requestedGradeLabel,
          ),
        CafePactMode.milkTeaGroupFund => wrapPixelLines44(
            'Đã góp 2 Xu vào Quỹ $_groupFundPoolCoins Xu! Giải đề ${selection.subjectNameVi} ${selection.requestedGradeLabel}.',
          ),
      };
    });
  }

  Future<void> _submitChoice(SoloApprovedQuestion q, SoloQuickChoice choice) async {
    final bool isRight =
        q.acceptedAnswers.any((String a) => a.trim() == choice.answerValue.trim());

    if (_stage == _PactStage.rescueCarryQuestion) {
      if (isRight) {
        await widget.viewModel.recordPactOutcome(
          mode: CafePactMode.milkTeaGroupFund,
          rewardCoins: CafeEconomyState.groupHeroRewardCoins +
              CafeEconomyState.milkTeaMemberAnteCost,
          reasonVi: 'Gánh đồng đội thành công · Quỹ Trà Sữa',
          nextEmotion: CafeCharacterEmotion.heroicSave,
          countDailyPact: true,
          countGroupHero: true,
        );
        if (!mounted) return;
        setState(() {
          _stage = _PactStage.resolved;
          _resolvedPassed = true;
          _speakerName = 'Minh Barista';
          _bubbleLines = CafeRealtimeDialogueService.instance.nextDynamicLines(
            npcId: 'minh-barista',
            scenario: 'milk_tea_hero',
            subjectCode: _selectedSubjectCode,
            gradeLevel: _selectedGradeLevel,
            subjectNameVi: SubjectCatalog.nameFor(_selectedSubjectCode),
          );
        });
      } else {
        await widget.viewModel.setCharacterEmotion(CafeCharacterEmotion.relieved);
        if (!mounted) return;
        setState(() {
          _stage = _PactStage.resolved;
          _resolvedPassed = false;
          _speakerName = 'Minh Barista';
          _bubbleLines = CafePactDialogues.groupPaidFundLines();
        });
      }
      return;
    }

    if (_stage == _PactStage.deepFailedChoice) {
      // Đang làm câu gỡ Chốt sổ 1 câu
      if (isRight) {
        await widget.viewModel.recordPactOutcome(
          mode: CafePactMode.deep60,
          rewardCoins: 8,
          reasonVi: 'Giải gỡ thành công đề Chốt sổ',
          nextEmotion: CafeCharacterEmotion.proud,
          countDailyPact: true,
        );
        if (!mounted) return;
        setState(() {
          _stage = _PactStage.resolved;
          _resolvedPassed = true;
          _speakerName = 'Thầy Kiên';
          _bubbleLines = CafePactDialogues.deepPassedLines(67, 8);
        });
      } else {
        await widget.viewModel.setCharacterEmotion(CafeCharacterEmotion.pleading);
        if (!mounted) return;
        setState(() {
          _bubbleLines = CafePactDialogues.deepFailedLines(33);
        });
      }
      return;
    }

    final int nextCorrect = _correctCount + (isRight ? 1 : 0);
    final List<SoloApprovedQuestion> questions =
        _activeSelection?.questions ?? const <SoloApprovedQuestion>[];
    final bool hasMore = (_questionCursor + 1) < questions.length;
    if (hasMore) {
      setState(() {
        _correctCount = nextCorrect;
        _questionCursor += 1;
        _showHint = false;
      });
      return;
    }

    final CafeMiniQuizScore score = CafeSubjectQuizService.evaluateScore(
      correctCount: nextCorrect,
      totalCount: questions.length,
    );

    if (_selectedPactMode == CafePactMode.deep60) {
      if (score.passed60) {
        await widget.viewModel.recordPactOutcome(
          mode: CafePactMode.deep60,
          rewardCoins: CafeEconomyState.deep60RewardCoins,
          reasonVi: 'Chốt sổ ${score.percent}% (${_activeSelection?.subjectNameVi})',
          nextEmotion: CafeCharacterEmotion.proud,
          countDailyPact: true,
        );
        if (!mounted) return;
        setState(() {
          _correctCount = nextCorrect;
          _stage = _PactStage.resolved;
          _resolvedPassed = true;
          _bubbleLines = CafeRealtimeDialogueService.instance.nextDynamicLines(
            npcId: 'thay-kien-toan',
            scenario: 'deep60_pass',
            subjectCode: _selectedSubjectCode,
            gradeLevel: _selectedGradeLevel,
            subjectNameVi: _activeSelection?.subjectNameVi,
          );
        });
      } else {
        await widget.viewModel.setCharacterEmotion(CafeCharacterEmotion.pleading);
        if (!mounted) return;
        setState(() {
          _correctCount = nextCorrect;
          _stage = _PactStage.deepFailedChoice;
          _bubbleLines = CafeRealtimeDialogueService.instance.nextDynamicLines(
            npcId: 'thay-kien-toan',
            scenario: 'deep60_fail',
            subjectCode: _selectedSubjectCode,
            gradeLevel: _selectedGradeLevel,
            subjectNameVi: _activeSelection?.subjectNameVi,
          );
        });
      }
      return;
    }

    if (_selectedPactMode == CafePactMode.intervalBreak5m) {
      if (score.passed60) {
        await widget.viewModel.recordPactOutcome(
          mode: CafePactMode.intervalBreak5m,
          rewardCoins: CafeEconomyState.breakSaveRewardCoins,
          reasonVi: 'Giải cứu Linh giờ nghỉ 5p',
          nextEmotion: CafeCharacterEmotion.happy,
          countDailyPact: true,
        );
        if (!mounted) return;
        setState(() {
          _correctCount = nextCorrect;
          _stage = _PactStage.resolved;
          _resolvedPassed = true;
          _bubbleLines = CafePactDialogues.breakSolvedLines();
        });
      } else {
        await widget.viewModel.setCharacterEmotion(CafeCharacterEmotion.nagging);
        if (!mounted) return;
        setState(() {
          _correctCount = nextCorrect;
          _stage = _PactStage.breakNagging;
          _nagIndex = 0;
          _bubbleLines = CafePactDialogues.breakWrongBribePromptLines();
        });
      }
      return;
    }

    // Luồng C: Quỹ Trà Sữa Bàn Học
    if (score.passed60 && !_teammateMissedSimulated) {
      await widget.viewModel.recordPactOutcome(
        mode: CafePactMode.milkTeaGroupFund,
        rewardCoins: CafeEconomyState.groupAllPassBonusCoins +
            CafeEconomyState.milkTeaMemberAnteCost,
        reasonVi: 'Cả bàn Trà Sữa qua >= 60%',
        nextEmotion: CafeCharacterEmotion.proud,
        countDailyPact: true,
        countGroupHero: true,
      );
      if (!mounted) return;
      setState(() {
        _correctCount = nextCorrect;
        _stage = _PactStage.resolved;
        _resolvedPassed = true;
        _bubbleLines = CafePactDialogues.groupAllPassLines();
      });
    } else {
      await widget.viewModel.setCharacterEmotion(CafeCharacterEmotion.pleading);
      if (!mounted) return;
      setState(() {
        _correctCount = nextCorrect;
        _stage = _PactStage.rescueInvoiceChoice;
        _bubbleLines = CafePactDialogues.groupInvoiceLines(_groupFundPoolCoins);
      });
    }
  }

  Future<void> _bribeBacXiu() async {
    final bool ok = await widget.viewModel.spendCafeCoins(
      cost: CafeEconomyState.bacXiuBribeCost,
      reasonVi: 'Mời NPC ly Bạc Xỉu (gỡ Chốt sổ)',
      nextEmotion: CafeCharacterEmotion.relieved,
      category: 'bribe',
    );
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _bubbleLines = wrapPixelLines44(
          'Cần 5 Xu mời Bạc Xỉu — hoặc bấm Giải gỡ 1 câu miễn phí!',
        );
      });
      return;
    }
    setState(() {
      _stage = _PactStage.resolved;
      _resolvedPassed = true;
      _bubbleLines = CafePactDialogues.deepBribedLines();
    });
  }

  Future<void> _bribeCroissant() async {
    final bool ok = await widget.viewModel.spendCafeCoins(
      cost: CafeEconomyState.croissantBribeCost,
      reasonVi: 'Mời Bánh sừng bò ngắt càm ràm',
      nextEmotion: CafeCharacterEmotion.relieved,
      category: 'bribe',
    );
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _bubbleLines = wrapPixelLines44(
          'Chưa đủ 3 Xu bánh sừng bò — bấm Vào block học để kết thúc nghỉ nhé!',
        );
      });
      return;
    }
    setState(() {
      _stage = _PactStage.resolved;
      _resolvedPassed = true;
      _bubbleLines = wrapPixelLines44(
        'Ngon quá! Cảm ơn chiếc bánh sừng bò nhé, chúc học tốt!',
      );
    });
  }

  Future<void> _startCarryTeammateQuestion() async {
    final CafeSubjectQuizSelection extra =
        CafeSubjectQuizService.selectQuestions(
      subjectCode: _selectedSubjectCode,
      gradeLevel: _selectedGradeLevel,
      count: 1,
      seed: _seedCounter++,
    );
    await widget.viewModel.setCharacterEmotion(CafeCharacterEmotion.focused);
    if (!mounted) return;
    setState(() {
      _activeSelection = extra;
      _questionCursor = 0;
      _showHint = false;
      _stage = _PactStage.rescueCarryQuestion;
      _speakerName = 'Minh Barista';
      _bubbleLines = wrapPixelLines44(
        'Nút Gánh bạn bật sáng! Giải đúng 1 câu cứu Quỹ $_groupFundPoolCoins Xu!',
      );
    });
  }

  Future<void> _startRecoverySingleQuestion() async {
    final CafeSubjectQuizSelection extra =
        CafeSubjectQuizService.selectQuestions(
      subjectCode: _selectedSubjectCode,
      gradeLevel: _selectedGradeLevel,
      count: 1,
      seed: _seedCounter++,
    );
    await widget.viewModel.setCharacterEmotion(CafeCharacterEmotion.focused);
    if (!mounted) return;
    setState(() {
      _activeSelection = extra;
      _questionCursor = 0;
      _showHint = false;
      _stage = _PactStage.deepFailedChoice;
      _bubbleLines = wrapPixelLines44(
        'Làm gọn 1 câu gỡ để giữ điểm Chốt sổ nào!',
      );
    });
  }

  Color _emotionBg(MindClockTheme mc, CafeCharacterEmotion emotion) {
    return switch (emotion) {
      CafeCharacterEmotion.proud ||
      CafeCharacterEmotion.happy ||
      CafeCharacterEmotion.heroicSave =>
        mc.primarySoft,
      CafeCharacterEmotion.pleading ||
      CafeCharacterEmotion.nagging =>
        mc.sunriseSoft,
      _ => mc.paper,
    };
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (BuildContext context, _) {
        final CafeEconomyState economy = widget.viewModel.cafeEconomy;
        final List<CafeQuestViewItem> quests = widget.viewModel.cafeQuests;
        final CafeCharacterEmotion emotion = economy.currentEmotion;
        final GuestWorkspace ws = widget.viewModel.workspace;
        final String characterName =
            ws.cafeSettings.cafeCharacterId == 'gia-huy'
                ? 'Gia Huy'
                : 'An Nhiên';

        return Column(
          key: const ValueKey<String>('cafe-quest-pact-panel'),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // 1. Thanh tiêu đề + Xu Cafe + Cảm xúc nhân vật
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Nhiệm vụ & Khế ước Quán Cafe',
                        style: mc.sectionTitleStyle,
                      ),
                      SizedBox(height: mc.space4),
                      Wrap(
                        spacing: mc.space8,
                        runSpacing: mc.space4,
                        children: <Widget>[
                          MindClockStatusPill(
                            key: const ValueKey<String>('cafe-coin-balance-pill'),
                            label: '${economy.cafeCoins} Xu Cafe',
                            accentWarm: true,
                          ),
                          Container(
                            key: const ValueKey<String>('cafe-emotion-badge'),
                            padding: EdgeInsets.symmetric(
                              horizontal: mc.space8,
                              vertical: mc.space4,
                            ),
                            decoration: BoxDecoration(
                              color: _emotionBg(mc, emotion),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: mc.outline),
                            ),
                            child: Text(
                              '$characterName · ${emotion.labelVi} (${emotion.spriteClip})',
                              style: mc.chipLabelStyle,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (widget.onClose != null)
                  IconButton(
                    key: const ValueKey<String>('cafe-quest-close'),
                    tooltip: 'Đóng',
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
            SizedBox(height: mc.space12),

            // 2. Khung thoại Pixel <= 44 ký tự/dòng (chạy chữ typewriter cổ điển)
            RetroTypewriterVietsubBox(
              boxKey: const ValueKey<String>('cafe-pixel-dialogue-box'),
              speakerLabel: '$_speakerName · Cảm xúc: ${emotion.labelVi}',
              lines: _bubbleLines,
              reduceMotion: ws.cafeSettings.reduceMotion,
              borderColor: mc.primary,
              speakerColor: mc.sunriseSoft,
              maxLines: 2,
            ),
            SizedBox(height: mc.space12),

            // 3. Chọn 2 góc nhìn: Bảng Nhiệm Vụ vs Khế ước Đúng Môn/Lớp
            Wrap(
              spacing: mc.space8,
              runSpacing: mc.space8,
              children: <Widget>[
                ChoiceChip(
                  key: const ValueKey<String>('cafe-tab-quests'),
                  selected: _sectionTab == 0,
                  selectedColor: mc.primarySoft,
                  label: Text('Bảng Nhiệm Vụ (${quests.where((q) => q.canClaim).length} chờ nhận)',
                      style: mc.chipLabelStyle),
                  onSelected: (_) => setState(() => _sectionTab = 0),
                ),
                ChoiceChip(
                  key: const ValueKey<String>('cafe-tab-pacts'),
                  selected: _sectionTab == 1,
                  selectedColor: mc.sunriseSoft,
                  label: Text('3 Luồng Khế ước & Đề đúng lớp',
                      style: mc.chipLabelStyle),
                  onSelected: (_) => setState(() => _sectionTab = 1),
                ),
              ],
            ),
            SizedBox(height: mc.space12),

            if (_sectionTab == 0)
              _buildQuestBoardSection(mc, economy, quests)
            else
              _buildPactSection(mc, economy),
          ],
        );
      },
    );
  }

  Widget _buildQuestBoardSection(
    MindClockTheme mc,
    CafeEconomyState economy,
    List<CafeQuestViewItem> quests,
  ) {
    return Column(
      key: const ValueKey<String>('cafe-quest-board-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        MindClockCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Cơ chế kiếm Xu Cafe (0 VND)', style: mc.sectionTitleStyle),
              SizedBox(height: mc.space4),
              Text(
                '• Dậy đúng giờ / vượt chuông sáng: +${CafeEconomyState.wakeBaseRewardCoins}..+${CafeEconomyState.wakeBaseRewardCoins + CafeEconomyState.wakeChallengeBonusCoins} Xu/ngày.',
                style: mc.bodyStyle,
              ),
              Text(
                '• Chăm vào phòng học (>= 5p): +${CafeEconomyState.studyCheckinRewardCoins} Xu/phiên (tối đa ${CafeEconomyState.maxStudyCheckinsRewardedPerDay} phiên/ngày).',
                style: mc.bodyStyle,
              ),
              Text(
                '• Vượt đề Chốt sổ 60% / Cứu bạn Trà Sữa: +5..+15 Xu.',
                style: mc.bodyStyle,
              ),
            ],
          ),
        ),
        SizedBox(height: mc.space12),
        for (final CafeQuestViewItem q in quests) ...<Widget>[
          MindClockCard(
            key: ValueKey<String>('cafe-quest-card-${q.definition.id}'),
            highlighted: q.canClaim,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: mc.space8,
                        runSpacing: mc.space4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(q.definition.titleVi, style: mc.bodyStrongStyle),
                          MindClockStatusPill(
                            label: q.definition.isWeekly ? 'Tuần' : 'Hôm nay',
                            accentWarm: q.definition.isWeekly,
                          ),
                        ],
                      ),
                      SizedBox(height: mc.space4),
                      Text(q.definition.descriptionVi, style: mc.captionStyle),
                      SizedBox(height: mc.space4),
                      Text(
                        'Tiến độ: ${q.currentCount}/${q.definition.targetCount} · Thưởng +${q.definition.rewardCoins} Xu',
                        style: mc.captionStyle.copyWith(
                          color: mc.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: mc.space8),
                MindClockButton(
                  key: ValueKey<String>('claim-quest-${q.definition.id}'),
                  label: q.claimed
                      ? 'Đã nhận'
                      : (q.canClaim
                          ? 'Nhận +${q.definition.rewardCoins}'
                          : 'Chưa xong'),
                  expand: false,
                  variant: q.canClaim
                      ? MindClockButtonVariant.primary
                      : MindClockButtonVariant.secondary,
                  onPressed: q.canClaim
                      ? () async {
                          final int reward = await widget.viewModel
                              .claimCafeQuest(q.definition.id);
                          if (!mounted || reward <= 0) return;
                          setState(() {
                            _speakerName = 'Minh Barista';
                            _bubbleLines = wrapPixelLines44(
                              'Nhận +$reward Xu từ "${q.definition.titleVi}"!',
                            );
                          });
                        }
                      : null,
                ),
              ],
            ),
          ),
          SizedBox(height: mc.space8),
        ],
        if (economy.transactions.isNotEmpty) ...<Widget>[
          SizedBox(height: mc.space4),
          Text('Sổ thu chi Xu gần đây', style: mc.bodyStrongStyle),
          SizedBox(height: mc.space4),
          for (final CafeCoinTransaction tx in economy.transactions.take(4))
            Padding(
              padding: EdgeInsets.only(bottom: mc.space4),
              child: Text(
                '${tx.delta >= 0 ? "+${tx.delta}" : tx.delta} Xu · ${tx.reasonVi}',
                style: mc.captionStyle,
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildPactSection(MindClockTheme mc, CafeEconomyState economy) {
    final List<String> profileSubjects =
        widget.viewModel.profile.selectedSubjectCodes;
    final List<String> subjectChoices = <String>{
      ...profileSubjects.map(SubjectCatalog.normalizeCode),
      'math',
      'literature',
      'english',
      'physics',
      'chemistry',
      'biology',
    }.toList(growable: false);

    return Column(
      key: const ValueKey<String>('cafe-pact-runner-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Đề chuẩn theo đúng môn & lớp của bạn', style: mc.bodyStrongStyle),
        SizedBox(height: mc.space8),
        Wrap(
          spacing: mc.space4,
          runSpacing: mc.space4,
          children: <Widget>[
            for (final String grade in SubjectCatalog.thptGradeLevels)
              ChoiceChip(
                key: ValueKey<String>('pact-grade-$grade'),
                selected: _selectedGradeLevel == grade,
                selectedColor: mc.primarySoft,
                label: Text(grade, style: mc.chipLabelStyle),
                onSelected: (_) => setState(() => _selectedGradeLevel = grade),
              ),
          ],
        ),
        SizedBox(height: mc.space8),
        Wrap(
          spacing: mc.space4,
          runSpacing: mc.space4,
          children: <Widget>[
            for (final String code in subjectChoices)
              ChoiceChip(
                key: ValueKey<String>('pact-subject-$code'),
                selected: _selectedSubjectCode == code,
                selectedColor: mc.sunriseSoft,
                label: Text(SubjectCatalog.nameFor(code),
                    style: mc.chipLabelStyle),
                onSelected: (_) => setState(() => _selectedSubjectCode = code),
              ),
          ],
        ),
        SizedBox(height: mc.space12),

        // 3 luồng Khế ước (bật/tắt + chạy ngay)
        _buildPactModeCard(
          mc: mc,
          mode: CafePactMode.deep60,
          enabled: economy.deep60PactEnabled,
          summaryVi:
              'Xong chặng sâu giải 3 câu >= 60% nhận +15 Xu. Dưới 60% mời Bạc Xỉu (5 Xu) hoặc làm gỡ 1 câu.',
          ctaLabel: 'Mở Chốt sổ 60% (3 câu)',
          ctaKey: 'start-pact-deep60',
        ),
        SizedBox(height: mc.space8),
        _buildPactModeCard(
          mc: mc,
          mode: CafePactMode.intervalBreak5m,
          enabled: economy.interval5mPactEnabled,
          summaryVi:
              'Vào 5p nghỉ giải cứu Linh/Khoa 1 câu 30s (+5 Xu). Trả lời sai sẽ càm ràm vui tới khi mời Bánh (3 Xu) hoặc hết giờ nghỉ.',
          ctaLabel: 'Mở Cầu cứu 5p nghỉ',
          ctaKey: 'start-pact-break5m',
        ),
        SizedBox(height: mc.space8),
        _buildPactModeCard(
          mc: mc,
          mode: CafePactMode.milkTeaGroupFund,
          enabled: economy.milkTeaGroupPactEnabled,
          summaryVi:
              'Đừng phạt nặng bạn yếu: góp 2 Xu Quỹ Trà Sữa; nếu 1 bạn hụt < 60%, đồng đội >= 80% bấm Gánh 1 câu cứu cả quỹ (+6 Xu)!',
          ctaLabel: 'Mở Quỹ Trà Sữa (2 Xu)',
          ctaKey: 'start-pact-milk-tea',
          extraWidget: Row(
            children: <Widget>[
              Checkbox(
                key: const ValueKey<String>('milk-tea-simulate-teammate-miss'),
                value: _teammateMissedSimulated,
                onChanged: (bool? v) {
                  setState(() => _teammateMissedSimulated = v ?? true);
                },
              ),
              Expanded(
                child: Text(
                  'Mô phỏng tình huống có 1 bạn hụt < 60% để bật nút Gánh đồng đội',
                  style: mc.captionStyle,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: mc.space12),

        if (_stage != _PactStage.idle) _buildActiveStageCard(mc, economy),
      ],
    );
  }

  Widget _buildPactModeCard({
    required MindClockTheme mc,
    required CafePactMode mode,
    required bool enabled,
    required String summaryVi,
    required String ctaLabel,
    required String ctaKey,
    Widget? extraWidget,
  }) {
    return MindClockCard(
      highlighted: _selectedPactMode == mode && _stage != _PactStage.idle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${mode.titleVi} · ${mode.subtitleVi}',
                  style: mc.bodyStrongStyle,
                ),
              ),
              Switch(
                key: ValueKey<String>('switch-pact-${mode.wireValue}'),
                value: enabled,
                onChanged: (bool v) {
                  widget.viewModel.setPactEnabled(mode: mode, enabled: v);
                },
              ),
            ],
          ),
          Text(summaryVi, style: mc.captionStyle),
          if (extraWidget != null) extraWidget,
          SizedBox(height: mc.space8),
          MindClockButton(
            key: ValueKey<String>(ctaKey),
            label: ctaLabel,
            icon: MindClockIconKind.play,
            expand: false,
            onPressed: enabled ? () => _startPactRun(mode) : null,
          ),
        ],
      ),
    );
  }

  Widget _buildActiveStageCard(MindClockTheme mc, CafeEconomyState economy) {
    final CafeSubjectQuizSelection? sel = _activeSelection;

    if (_stage == _PactStage.answering ||
        _stage == _PactStage.rescueCarryQuestion ||
        (_stage == _PactStage.deepFailedChoice &&
            sel != null &&
            sel.questions.length == 1)) {
      if (sel == null || sel.questions.isEmpty) {
        return const SizedBox.shrink();
      }
      final SoloApprovedQuestion q = sel.questions[_questionCursor];
      final List<SoloQuickChoice> choices =
          SoloTrainingQuestionBank.quickChoicesFor(q);

      return MindClockCard(
        key: const ValueKey<String>('pact-active-question-card'),
        highlighted: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Câu ${_questionCursor + 1}/${sel.questions.length} · ${sel.subjectNameVi} (${q.gradeBand})',
              style: mc.captionStyle.copyWith(
                color: mc.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: mc.space8),
            Text(q.prompt, style: mc.bodyStrongStyle),
            SizedBox(height: mc.space8),
            TextButton(
              key: const ValueKey<String>('pact-hint-toggle'),
              onPressed: () => setState(() => _showHint = !_showHint),
              child: Text(_showHint ? 'Ẩn gợi ý 1 bước' : 'Xem gợi ý 1 bước'),
            ),
            if (_showHint)
              Padding(
                padding: EdgeInsets.only(bottom: mc.space8),
                child: Text(q.oneStepHintVi, style: mc.captionStyle),
              ),
            for (int i = 0; i < choices.length; i++) ...<Widget>[
              MindClockButton(
                key: ValueKey<String>('pact-choice-$i'),
                label: '${choices[i].label}: ${choices[i].answerValue}',
                variant: MindClockButtonVariant.secondary,
                onPressed: () => _submitChoice(q, choices[i]),
              ),
              SizedBox(height: mc.space4),
            ],
          ],
        ),
      );
    }

    if (_stage == _PactStage.deepFailedChoice) {
      return MindClockCard(
        key: const ValueKey<String>('pact-deep-failed-card'),
        highlighted: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Chưa chạm mốc 60% — Chọn cách gỡ êm', style: mc.bodyStrongStyle),
            SizedBox(height: mc.space8),
            Wrap(
              spacing: mc.space8,
              runSpacing: mc.space8,
              children: <Widget>[
                MindClockButton(
                  key: const ValueKey<String>('pact-bribe-bacxiu'),
                  label: 'Mời ly Bạc Xỉu (5 Xu)',
                  expand: false,
                  onPressed: _bribeBacXiu,
                ),
                MindClockButton(
                  key: const ValueKey<String>('pact-retry-one-question'),
                  label: 'Giải gỡ 1 câu',
                  variant: MindClockButtonVariant.secondary,
                  expand: false,
                  onPressed: _startRecoverySingleQuestion,
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (_stage == _PactStage.breakNagging) {
      return MindClockCard(
        key: const ValueKey<String>('pact-break-nagging-card'),
        highlighted: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Giờ nghỉ 5p · Càm ràm nhẹ', style: mc.bodyStrongStyle),
            SizedBox(height: mc.space8),
            Wrap(
              spacing: mc.space8,
              runSpacing: mc.space8,
              children: <Widget>[
                MindClockButton(
                  key: const ValueKey<String>('pact-next-nag-line'),
                  label: 'Nghe tiếp (${(_nagIndex % 3) + 1}/3)',
                  variant: MindClockButtonVariant.secondary,
                  expand: false,
                  onPressed: () {
                    setState(() {
                      _nagIndex = (_nagIndex + 1) % 3;
                      _bubbleLines =
                          CafeRealtimeDialogueService.instance.nextDynamicLines(
                        npcId: 'linh-ban-hoc',
                        scenario: 'break5m_nag',
                        subjectCode: _selectedSubjectCode,
                        gradeLevel: _selectedGradeLevel,
                        subjectNameVi:
                            SubjectCatalog.nameFor(_selectedSubjectCode),
                      );
                    });
                  },
                ),
                MindClockButton(
                  key: const ValueKey<String>('pact-bribe-croissant'),
                  label: 'Mời Bánh sừng bò (3 Xu)',
                  expand: false,
                  onPressed: _bribeCroissant,
                ),
                MindClockButton(
                  key: const ValueKey<String>('pact-end-break-now'),
                  label: 'Vào block học (tắt càm ràm)',
                  variant: MindClockButtonVariant.secondary,
                  expand: false,
                  onPressed: () async {
                    await widget.viewModel
                        .setCharacterEmotion(CafeCharacterEmotion.focused);
                    if (!mounted) return;
                    setState(() {
                      _stage = _PactStage.resolved;
                      _bubbleLines = CafePactDialogues.breakExitLines();
                    });
                  },
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (_stage == _PactStage.rescueInvoiceChoice) {
      final int totalCount = _activeSelection?.questions.length ?? 3;
      final CafeMiniQuizScore myScore = CafeSubjectQuizService.evaluateScore(
        correctCount: _correctCount,
        totalCount: totalCount,
      );
      return MindClockCard(
        key: const ValueKey<String>('pact-milk-tea-invoice-card'),
        highlighted: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Hóa đơn Quỹ Trà Sữa ($_groupFundPoolCoins Xu) · Điểm của bạn: ${myScore.percent}%',
              style: mc.bodyStrongStyle,
            ),
            SizedBox(height: mc.space8),
            Text(
              myScore.canCarryTeammate80
                  ? 'Bạn đạt >= 80%! Quyền Anh hùng mở khóa: bấm Gánh đồng đội để cứu quỹ cho cả bàn.'
                  : 'Mốc Gánh đồng đội cần >= 80%. Cả bàn có thể thanh toán quỹ chung êm đẹp.',
              style: mc.captionStyle,
            ),
            SizedBox(height: mc.space8),
            Wrap(
              spacing: mc.space8,
              runSpacing: mc.space8,
              children: <Widget>[
                if (myScore.canCarryTeammate80)
                  MindClockButton(
                    key: const ValueKey<String>('heroic-save-button'),
                    label: 'Gánh đồng đội (1 câu gỡ)',
                    icon: MindClockIconKind.sunrise,
                    expand: false,
                    onPressed: _startCarryTeammateQuestion,
                  ),
                MindClockButton(
                  key: const ValueKey<String>('pay-milk-tea-fund-button'),
                  label: 'Thanh toán Quỹ Trà Sữa',
                  variant: MindClockButtonVariant.secondary,
                  expand: false,
                  onPressed: () async {
                    await widget.viewModel
                        .setCharacterEmotion(CafeCharacterEmotion.relieved);
                    if (!mounted) return;
                    setState(() {
                      _stage = _PactStage.resolved;
                      _resolvedPassed = false;
                      _bubbleLines = CafePactDialogues.groupPaidFundLines();
                    });
                  },
                ),
              ],
            ),
          ],
        ),
      );
    }

    return MindClockCard(
      key: const ValueKey<String>('pact-resolved-card'),
      highlighted: _resolvedPassed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _resolvedPassed
                ? 'Đã hoàn tất chặng · Số dư: ${economy.cafeCoins} Xu'
                : 'Đã khép lại chặng êm đẹp',
            style: mc.bodyStrongStyle,
          ),
          SizedBox(height: mc.space8),
          MindClockButton(
            key: const ValueKey<String>('pact-reset-button'),
            label: 'Chọn Khế ước khác',
            variant: MindClockButtonVariant.secondary,
            expand: false,
            onPressed: () => setState(() => _stage = _PactStage.idle),
          ),
        ],
      ),
    );
  }
}
