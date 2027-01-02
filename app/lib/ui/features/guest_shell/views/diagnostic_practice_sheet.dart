import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../data/services/personal_api_client.dart';
import '../../../../domain/game/solo_training_question_bank.dart';
import '../../../../domain/models/learning_progress_models.dart';
import '../../../../domain/services/camera_capture_gateway.dart';
import '../../../../domain/services/diagnostic_question_bank.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/math_formula_text.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../../core/widgets/question_diagram_card.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../view_models/guest_workspace_view_model.dart';

typedef DiagnosticExamFetcher = Future<Map<String, dynamic>?> Function({
  required String subjectCode,
  required String gradeLevel,
  required int playerLevel,
  required List<String> weakTopics,
  required bool timedExam,
});

typedef DiagnosticExamGrader = Future<Map<String, dynamic>?> Function({
  required List<Map<String, dynamic>> submissions,
  required int blurCount,
  required int totalElapsedMs,
});

typedef DiagnosticSubjectProfileFetcher = Future<SubjectLearningProfile?>
    Function({
  required String subjectCode,
  required String gradeLevel,
});

class _AndroidExamLaunchConfig {
  const _AndroidExamLaunchConfig({
    required this.subjectCode,
    required this.questionCount,
    required this.timedExam,
    required this.pacingScope,
  });

  final String subjectCode;
  final int questionCount;
  final bool timedExam;
  final String pacingScope;
}

class _AndroidExamSetupSheet extends StatefulWidget {
  const _AndroidExamSetupSheet({
    required this.initialSubjectCode,
    required this.initialQuestionCount,
    required this.initialTimedExam,
    required this.gradeLabel,
    this.initialPacingScope = 'auto',
  });

  final String initialSubjectCode;
  final int initialQuestionCount;
  final bool initialTimedExam;
  final String gradeLabel;
  final String initialPacingScope;

  @override
  State<_AndroidExamSetupSheet> createState() => _AndroidExamSetupSheetState();
}

class _AndroidExamSetupSheetState extends State<_AndroidExamSetupSheet> {
  static const List<String> _subjects = <String>[
    'TOAN',
    'VAT_LY',
    'HOA_HOC',
    'SINH_HOC',
    'NGU_VAN',
    'LICH_SU',
    'DIA_LY',
    'TIN_HOC',
    'TIENG_ANH',
    'GDKT_PL',
    'CONG_NGHE_CN',
    'CONG_NGHE_NN',
  ];

  static const List<MapEntry<String, String>> _pacingScopes =
      <MapEntry<String, String>>[
    MapEntry<String, String>('auto', 'Theo tuần học'),
    MapEntry<String, String>('hk1', 'Học kì 1'),
    MapEntry<String, String>('hk2', 'Học kì 2'),
    MapEntry<String, String>('full_year', 'Tổng ôn năm'),
  ];

  late String _subject;
  late int _count;
  late bool _timed;
  late String _pacingScope;

  @override
  void initState() {
    super.initState();
    _subject = DiagnosticQuestionBank.normalizeSubjectCode(
      widget.initialSubjectCode,
    );
    _count = widget.initialQuestionCount >= 6 ? widget.initialQuestionCount : 12;
    _timed = widget.initialTimedExam;
    _pacingScope = widget.initialPacingScope;
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return SafeArea(
      child: Padding(
        key: const ValueKey<String>('android-exam-setup-sheet'),
        padding: EdgeInsets.fromLTRB(
          mc.space16,
          mc.space16,
          mc.space16,
          mc.space20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Cấu hình bộ đề (${widget.gradeLabel})',
                      style: mc.sectionTitleStyle.copyWith(fontSize: 18.5),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              SizedBox(height: mc.space8),
              Text('Chọn môn học', style: mc.bodyStrongStyle),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _subjects
                    .map(
                      (String s) => ChoiceChip(
                        key: ValueKey<String>('setup-subj-$s'),
                        visualDensity: VisualDensity.compact,
                        selected: _subject == s,
                        selectedColor: mc.primarySoft,
                        label: Text(
                          DiagnosticQuestionBank.subjectLabelOf(s),
                          style: mc.chipLabelStyle.copyWith(fontSize: 13.5),
                        ),
                        onSelected: (_) => setState(() => _subject = s),
                      ),
                    )
                    .toList(growable: false),
              ),
              SizedBox(height: mc.space12),
              Text('Tiến độ kiến thức', style: mc.bodyStrongStyle),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _pacingScopes
                    .map(
                      (MapEntry<String, String> p) => ChoiceChip(
                        key: ValueKey<String>('setup-pacing-${p.key}'),
                        visualDensity: VisualDensity.compact,
                        selected: _pacingScope == p.key,
                        selectedColor: mc.primarySoft,
                        label: Text(
                          p.value,
                          style: mc.chipLabelStyle.copyWith(fontSize: 13.5),
                        ),
                        onSelected: (_) =>
                            setState(() => _pacingScope = p.key),
                      ),
                    )
                    .toList(growable: false),
              ),
              SizedBox(height: mc.space12),
              Text('Quy mô đề (đủ 3 phần câu hỏi)', style: mc.bodyStrongStyle),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: const <MapEntry<int, String>>[
                  MapEntry<int, String>(6, '6 câu nhanh'),
                  MapEntry<int, String>(12, '12 câu chuẩn'),
                  MapEntry<int, String>(22, '22 câu đề thi'),
                  MapEntry<int, String>(28, '28 câu đầy đủ'),
                ]
                    .map(
                      (MapEntry<int, String> e) => ChoiceChip(
                        key: ValueKey<String>('setup-count-${e.key}'),
                        visualDensity: VisualDensity.compact,
                        selected: _count == e.key,
                        selectedColor: mc.primarySoft,
                        label: Text(
                          e.value,
                          style: mc.chipLabelStyle.copyWith(fontSize: 13.5),
                        ),
                        onSelected: (_) => setState(() => _count = e.key),
                      ),
                    )
                    .toList(growable: false),
              ),
              SizedBox(height: mc.space12),
              Text('Hình thức làm bài', style: mc.bodyStrongStyle),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Expanded(
                    child: ChoiceChip(
                      key: const ValueKey<String>('setup-mode-practice'),
                      selected: !_timed,
                      selectedColor: mc.primarySoft,
                      label: const SizedBox(
                        width: double.infinity,
                        child: Text(
                          'Luyện từng câu',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      onSelected: (_) => setState(() => _timed = false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      key: const ValueKey<String>('setup-mode-timed'),
                      selected: _timed,
                      selectedColor: mc.primarySoft,
                      label: const SizedBox(
                        width: double.infinity,
                        child: Text(
                          'Phòng thi bấm giờ',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      onSelected: (_) => setState(() => _timed = true),
                    ),
                  ),
                ],
              ),
              SizedBox(height: mc.space16),
              MindClockButton(
                key: const ValueKey<String>('android-create-enter-exam-room-btn'),
                label: 'Tạo đề ngay',
                icon: MindClockIconKind.check,
                onPressed: () {
                  Navigator.of(context).pop(
                    _AndroidExamLaunchConfig(
                      subjectCode: _subject,
                      questionCount: _count,
                      timedExam: _timed,
                      pacingScope: _pacingScope,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showDiagnosticPracticeSheet({
  required BuildContext context,
  required GuestWorkspaceViewModel workspaceViewModel,
  PersonalFlowViewModel? personalViewModel,
  String? initialSubjectCode,
  List<String> focusMistakeQuestionIds = const <String>[],
  bool initialTimedTransition = false,
  int initialQuestionCount = 3,
  bool skipSetupGate = false,
  DateTime Function()? nowProvider,
  SubjectLearningProfile? initialSubjectProfile,
  List<DiagnosticQuestion>? initialOverrideQuestions,
  DiagnosticExamFetcher? onlineExamFetcher,
  DiagnosticExamGrader? onlineExamGrader,
  DiagnosticSubjectProfileFetcher? onlineSubjectProfileFetcher,
}) async {
  final NavigatorState rootNav = Navigator.of(context);
  final List<String> userSubjs =
      workspaceViewModel.profile.selectedSubjectCodes;
  String launchSubject = DiagnosticQuestionBank.normalizeSubjectCode(
    initialSubjectCode ?? (userSubjs.isNotEmpty ? userSubjs.first : 'TOAN'),
  );
  int launchCount = initialQuestionCount;
  bool launchTimed = initialTimedTransition;
  String launchPacingScope = 'auto';

  final bool needsSetupFirst = !skipSetupGate &&
      initialOverrideQuestions == null &&
      focusMistakeQuestionIds.isEmpty;

  if (needsSetupFirst) {
    final _AndroidExamLaunchConfig? chosen =
        await showModalBottomSheet<_AndroidExamLaunchConfig>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.mc.paper,
      builder: (_) => _AndroidExamSetupSheet(
        initialSubjectCode: launchSubject,
        initialQuestionCount: launchCount,
        initialTimedExam: launchTimed,
        initialPacingScope: launchPacingScope,
        gradeLabel: SoloTrainingQuestionBank.normalizeGradeBand(
          workspaceViewModel.profile.gradeLevel,
        ),
      ),
    );
    if (chosen == null || !rootNav.mounted) {
      return;
    }
    launchSubject = chosen.subjectCode;
    launchCount = chosen.questionCount;
    launchTimed = chosen.timedExam;
    launchPacingScope = chosen.pacingScope;
  }

  await rootNav.push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (BuildContext pageCtx) {
        return Scaffold(
          key: const ValueKey<String>('android-dedicated-exam-room-page'),
          backgroundColor: pageCtx.mc.paper,
          body: SafeArea(
            child: DiagnosticPracticeSheet(
              workspaceViewModel: workspaceViewModel,
              personalViewModel: personalViewModel,
              initialSubjectCode: launchSubject,
              focusMistakeQuestionIds: focusMistakeQuestionIds,
              initialTimedTransition: launchTimed,
              initialQuestionCount: launchCount,
              initialPacingScope: launchPacingScope,
              inDedicatedExamRoom: true,
              nowProvider: nowProvider,
              initialSubjectProfile: initialSubjectProfile,
              initialOverrideQuestions: initialOverrideQuestions,
              onlineExamFetcher: onlineExamFetcher,
              onlineExamGrader: onlineExamGrader,
              onlineSubjectProfileFetcher: onlineSubjectProfileFetcher,
            ),
          ),
        );
      },
    ),
  );
}

class DiagnosticPracticeSheet extends StatefulWidget {
  const DiagnosticPracticeSheet({
    super.key,
    required this.workspaceViewModel,
    this.personalViewModel,
    this.initialSubjectCode,
    this.focusMistakeQuestionIds = const <String>[],
    this.initialTimedTransition = false,
    this.initialQuestionCount = 3,
    this.initialPacingScope = 'auto',
    this.inDedicatedExamRoom = false,
    this.nowProvider,
    this.initialSubjectProfile,
    this.initialOverrideQuestions,
    this.onlineExamFetcher,
    this.onlineExamGrader,
    this.onlineSubjectProfileFetcher,
  });

  final GuestWorkspaceViewModel workspaceViewModel;
  final PersonalFlowViewModel? personalViewModel;
  final String? initialSubjectCode;
  final List<String> focusMistakeQuestionIds;
  final bool initialTimedTransition;
  final int initialQuestionCount;
  final String initialPacingScope;
  final bool inDedicatedExamRoom;
  final DateTime Function()? nowProvider;
  final SubjectLearningProfile? initialSubjectProfile;
  final List<DiagnosticQuestion>? initialOverrideQuestions;
  final DiagnosticExamFetcher? onlineExamFetcher;
  final DiagnosticExamGrader? onlineExamGrader;
  final DiagnosticSubjectProfileFetcher? onlineSubjectProfileFetcher;

  @override
  State<DiagnosticPracticeSheet> createState() =>
      _DiagnosticPracticeSheetState();
}

class _DiagnosticPracticeSheetState extends State<DiagnosticPracticeSheet>
    with WidgetsBindingObserver {
  static const List<String> _subjects = <String>[
    'TOAN',
    'VAT_LY',
    'HOA_HOC',
    'SINH_HOC',
    'NGU_VAN',
    'LICH_SU',
    'DIA_LY',
    'TIN_HOC',
    'TIENG_ANH',
    'GDKT_PL',
    'CONG_NGHE_CN',
    'CONG_NGHE_NN',
  ];

  late String _selectedSubject;
  late List<DiagnosticQuestion> _questions;
  late List<DiagnosticEvaluation?> _sessionEvaluations;
  late List<int?> _chosenOptionIndices;
  late List<List<bool?>> _draftTrueFalseByIndex;
  late List<String> _draftShortAnswerByIndex;
  late List<List<bool>?> _submittedTrueFalseChoices;
  late List<String?> _submittedShortAnswers;
  late List<bool> _awaitingServerGrade;
  late List<int?> _questionElapsedMs;
  late List<bool> _questionGuessingFlagged;
  late List<String> _questionReasoningNotes;
  late SubjectLearningProfile _subjectProfile;
  TransitionExamMeta? _transitionMeta;
  int _currentIndex = 0;
  int? _chosenOptionIndex;
  List<bool?> _tfChoices = <bool?>[null, null, null, null];
  final TextEditingController _shortAnswerCtrl = TextEditingController();
  DiagnosticEvaluation? _evaluation;
  int _lastBonusCoins = 0;
  int _sessionCorrectCount = 0;
  bool _showReviewSummary = false;
  bool _visionGradingBusy = false;
  bool _liveAiGenerating = false;
  bool _gradingOnlineBusy = false;
  bool _offlineFallbackActive = false;
  bool _submittingAnswer = false;
  bool _ignoreInitialOverride = false;
  String? _visionStatusMessageVi;

  bool _timedTransitionMode = false;
  int _targetQuestionCount = 3;
  String _pacingScope = 'auto';
  Timer? _examCountdownTimer;
  Timer? _liveStudyTicker;
  int _remainingSeconds = 0;
  int _creditedFocusMinutesSoFar = 0;
  bool _appPaused = false;
  int _blurCount = 0;
  late DateTime _examStartedAt;
  late DateTime _questionShownAt;
  int _consecutiveFastTapCount = 0;
  int _preExamMastery = 50;
  bool _autoReadingGuardActive = false;
  bool _showArenaPalette = false;
  final Set<String> _flaggedQuestionIds = <String>{};
  EffectivenessDelta? _remoteEffectivenessDelta;
  AntiGuessingAudit? _remoteAntiGuessingAudit;
  int? _remoteCorrectCount;
  double? _remoteEarnedPoints;
  double? _remoteMaxPoints;
  double? _remoteScaledTenScore;

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  String get _effectiveGrade => SoloTrainingQuestionBank.normalizeGradeBand(
        widget.workspaceViewModel.profile.gradeLevel,
      );

  bool get _hasStartedCurrentQuestion =>
      _chosenOptionIndex != null ||
      _evaluation != null ||
      _awaitingServerGrade.any((bool v) => v) ||
      _tfChoices.any((bool? v) => v != null) ||
      _shortAnswerCtrl.text.trim().isNotEmpty ||
      _sessionEvaluations.any((DiagnosticEvaluation? e) => e != null);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final List<String> userSubjs =
        widget.workspaceViewModel.profile.selectedSubjectCodes;
    _selectedSubject = DiagnosticQuestionBank.normalizeSubjectCode(
      widget.initialSubjectCode ??
          (userSubjs.isNotEmpty ? userSubjs.first : 'TOAN'),
    );
    _timedTransitionMode =
        widget.initialTimedTransition && widget.focusMistakeQuestionIds.isEmpty;
    _targetQuestionCount = widget.initialQuestionCount.clamp(3, 28);
    _pacingScope = widget.initialPacingScope;
    _refreshLocalSubjectProfile();
    _reloadQuestions(useMistakeIds: widget.focusMistakeQuestionIds.isNotEmpty);
    if (_timedTransitionMode) {
      _startCountdownTimer();
    }
    _startLiveStudyTicker();
    if (widget.focusMistakeQuestionIds.isEmpty) {
      unawaited(_fetchOnlineSubjectProfileIfSignedIn());
      unawaited(_fetchOnlineQd764ExamIfSignedIn());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _examCountdownTimer?.cancel();
    _liveStudyTicker?.cancel();
    _shortAnswerCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appPaused = state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive;
    if (_timedTransitionMode &&
        !_showReviewSummary &&
        state == AppLifecycleState.paused) {
      _blurCount += 1;
    }
  }

  void _startLiveStudyTicker() {
    _liveStudyTicker?.cancel();
    _liveStudyTicker = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_showReviewSummary || _appPaused || _questions.isEmpty) {
        return;
      }
      if (_autoReadingGuardActive &&
          _now().difference(_questionShownAt).inMilliseconds >=
              DiagnosticQuestionBank.fastGuessThresholdMs) {
        _autoReadingGuardActive = false;
      }
      setState(() {});
    });
  }

  int get _answeredQuestionsCount {
    int count = 0;
    for (int i = 0; i < _questions.length; i++) {
      if (_sessionEvaluations[i] != null ||
          _awaitingServerGrade[i] ||
          _questionElapsedMs[i] != null) {
        count += 1;
      }
    }
    return count;
  }

  int get _verifiedAnsweredSeconds {
    int sec = 0;
    for (int i = 0; i < _questions.length; i++) {
      final int? ms = _questionElapsedMs[i];
      if (ms == null) continue;
      if (_questionGuessingFlagged[i] && ms < 2500) continue;
      sec += (ms ~/ 1000).clamp(1, 180);
    }
    return sec;
  }

  int get _liveDisplayBurnSeconds {
    int total = _verifiedAnsweredSeconds;
    if (!_showReviewSummary &&
        _questions.isNotEmpty &&
        _currentIndex < _questions.length &&
        _questionElapsedMs[_currentIndex] == null) {
      total += _now().difference(_questionShownAt).inSeconds.clamp(0, 180);
    }
    return total;
  }

  Future<void> _creditVerifiedFocusMinutesIfEarned({
    bool finishingSet = false,
  }) async {
    final int answered = _answeredQuestionsCount;
    if (answered <= 0) return;
    final int verifiedSec = _verifiedAnsweredSeconds;
    int earnedMins = verifiedSec ~/ 60;
    if (finishingSet &&
        _questions.isNotEmpty &&
        answered >= _questions.length &&
        verifiedSec >= 20 &&
        earnedMins == 0) {
      earnedMins = 1;
    }
    final int delta = earnedMins - _creditedFocusMinutesSoFar;
    if (delta > 0) {
      _creditedFocusMinutesSoFar += delta;
      await widget.workspaceViewModel.addMindClockFocusMinutes(delta);
    }
  }

  static String _formatReadableQuestionStem(String raw) {
    String clean = raw.trim();
    clean = clean.replaceAllMapped(
      RegExp(r'([.:;?!])\s+([a-d]\)\s)'),
      (Match m) => '${m.group(1)}\n${m.group(2)}',
    );
    return clean;
  }

  static String _formatReadableSteps(String raw) {
    String clean = raw.trim();
    clean = clean
        .replaceAllMapped(
          RegExp(r'([.!?;])\s*,?\s*(?=Bước\s*\d+\s*[:.)])', caseSensitive: false),
          (Match m) => '${m.group(1)}\n',
        )
        .replaceAll(RegExp(r'\s+\|\s+'), '\n')
        .replaceAllMapped(
          RegExp(r'([.!?])\s+(?=[a-d]\)\s*(?:Đúng|Sai|\[))', caseSensitive: false),
          (Match m) => '${m.group(1)}\n',
        );
    return clean;
  }

  void _refreshLocalSubjectProfile() {
    final SubjectLearningProfile? provided = widget.initialSubjectProfile;
    if (provided != null &&
        DiagnosticQuestionBank.normalizeSubjectCode(provided.subjectCode) ==
            _selectedSubject) {
      _subjectProfile = provided;
    } else {
      _subjectProfile = SubjectLearningProfile.fromLedger(
        ledger: widget.workspaceViewModel.learningLedger,
        subjectCode: _selectedSubject,
        gradeLevel: _effectiveGrade,
      );
    }
    _preExamMastery = _subjectProfile.masteryScore;
  }

  Future<void> _fetchOnlineSubjectProfileIfSignedIn() async {
    if (widget.onlineSubjectProfileFetcher != null) {
      try {
        final SubjectLearningProfile? fetched =
            await widget.onlineSubjectProfileFetcher!(
          subjectCode: _selectedSubject,
          gradeLevel: _effectiveGrade,
        );
        if (fetched != null && mounted) {
          setState(() {
            _subjectProfile = fetched;
            _preExamMastery = fetched.masteryScore;
          });
        }
      } catch (_) {}
      return;
    }
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    final PersonalFlowViewModel? pvm = widget.personalViewModel;
    final String token = pvm?.authSession.idToken ?? '';
    if (token.isEmpty || (pvm?.isDebugFixture ?? true)) return;
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 6);
    try {
      final Uri uri = Uri.parse(
        '${PersonalApiClient.effectiveBaseUrlString}/v1/learning/subject-profile'
        '?subject=${Uri.encodeQueryComponent(_selectedSubject)}'
        '&grade=${Uri.encodeQueryComponent(_effectiveGrade)}',
      );
      final HttpClientRequest req = await client.getUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      final HttpClientResponse res = await req.close();
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final String raw = await utf8.decodeStream(res);
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic> && mounted) {
          setState(() {
            _subjectProfile = SubjectLearningProfile.fromJson(decoded);
            _preExamMastery = _subjectProfile.masteryScore;
          });
        }
      }
    } catch (_) {
    } finally {
      client.close(force: true);
    }
  }

  void _startCountdownTimer() {
    _examCountdownTimer?.cancel();
    final int mins = _transitionMeta?.examDurationMinutes ??
        DiagnosticQuestionBank.computeQd764ExamDuration(
          _selectedSubject,
          questionCount: _questions.length,
        ).examDurationMinutes;
    _remainingSeconds = mins * 60;
    _examCountdownTimer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted || !_timedTransitionMode || _showReviewSummary) {
        t.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        t.cancel();
        _finishExamToSummary(timedOut: true);
      } else {
        setState(() {
          _remainingSeconds -= 1;
        });
      }
    });
  }

  void _toggleTimedTransitionMode() {
    setState(() {
      _timedTransitionMode = !_timedTransitionMode;
      _reloadQuestions();
      if (_timedTransitionMode) {
        _startCountdownTimer();
      } else {
        _examCountdownTimer?.cancel();
        _remainingSeconds = 0;
      }
    });
    unawaited(_fetchOnlineQd764ExamIfSignedIn(forceReplace: true));
  }

  void _selectTargetQuestionCount(int count) {
    final int clamped = count.clamp(3, 28);
    if (_targetQuestionCount == clamped) return;
    setState(() {
      _targetQuestionCount = clamped;
      _reloadQuestions();
      if (_timedTransitionMode) {
        _startCountdownTimer();
      }
    });
    unawaited(_fetchOnlineQd764ExamIfSignedIn(forceReplace: true));
  }

  String _formatCountdownMmSs(int totalSeconds) {
    final int mins = totalSeconds ~/ 60;
    final int secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> _fetchOnlineQd764ExamIfSignedIn(
      {bool forceReplace = false}) async {
    if (widget.onlineExamFetcher != null) {
      if (mounted) {
        setState(() => _liveAiGenerating = true);
      }
      try {
        final LearningProgressLedger ledger =
            widget.workspaceViewModel.learningLedger;
        final int derivedPlayerLv =
            1 + (ledger.totalPracticed ~/ 5).clamp(0, 30).toInt();
        final List<String> weakTopics = ledger.unresolvedMistakes
            .where(
                (MistakeNotebookEntry m) => m.subjectCode == _selectedSubject)
            .map((MistakeNotebookEntry m) => m.topicId)
            .toSet()
            .take(6)
            .toList(growable: false);
        final Map<String, dynamic>? decoded = await widget.onlineExamFetcher!(
          subjectCode: _selectedSubject,
          gradeLevel: _effectiveGrade,
          playerLevel: derivedPlayerLv,
          weakTopics: weakTopics,
          timedExam: _timedTransitionMode,
        );
        if (decoded != null && decoded['questions'] is List<dynamic>) {
          final bool applied =
              _applyRemoteExamBundle(decoded, forceReplace: forceReplace);
          if (mounted) {
            setState(() => _offlineFallbackActive = !applied);
          }
        } else if (mounted) {
          setState(() => _offlineFallbackActive = true);
        }
      } catch (_) {
        if (mounted) {
          setState(() => _offlineFallbackActive = true);
        }
      } finally {
        if (mounted) {
          setState(() => _liveAiGenerating = false);
        }
      }
      return;
    }
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    final PersonalFlowViewModel? pvm = widget.personalViewModel;
    final String token = pvm?.authSession.idToken ?? '';
    if (mounted) {
      setState(() => _liveAiGenerating = true);
    }
    bool loadedOnline = false;
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 18);
    try {
      final String baseUrl = PersonalApiClient.effectiveBaseUrlString;
      final List<String> candidatePaths = token.isNotEmpty
          ? const <String>['/v1/exams/generate', '/v1/exams/generate-practice']
          : const <String>['/v1/exams/generate-practice'];

      for (final String path in candidatePaths) {
        final Uri uri = Uri.parse('$baseUrl$path');
        final HttpClientRequest req = await client.postUrl(uri);
        req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        if (token.isNotEmpty) {
          req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        }
        final LearningProgressLedger ledger =
            widget.workspaceViewModel.learningLedger;
        final int derivedPlayerLv =
            1 + (ledger.totalPracticed ~/ 5).clamp(0, 30).toInt();
        final List<String> weakTopics = ledger.unresolvedMistakes
            .where(
                (MistakeNotebookEntry m) => m.subjectCode == _selectedSubject)
            .map((MistakeNotebookEntry m) => m.topicId)
            .toSet()
            .take(6)
            .toList(growable: false);
        req.write(
          jsonEncode(<String, dynamic>{
            'subjectCode': _selectedSubject,
            'gradeLevel': _effectiveGrade,
            'playerLevel': derivedPlayerLv,
            'weakTopics': weakTopics,
            'questionCount': _targetQuestionCount,
            'adaptiveMode': 'transition',
            'pacingScope': _pacingScope,
            'timedExam': _timedTransitionMode,
            'includeSolutionForPractice': !_timedTransitionMode,
          }),
        );
        final HttpClientResponse res =
            await req.close().timeout(const Duration(seconds: 22));
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final String raw = await utf8.decodeStream(res);
          final Object? decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic> &&
              decoded['questions'] is List<dynamic>) {
            if (_applyRemoteExamBundle(decoded, forceReplace: forceReplace)) {
              loadedOnline = true;
              return;
            }
          }
        }
      }
    } catch (_) {
    } finally {
      client.close(force: true);
      if (mounted) {
        setState(() {
          _liveAiGenerating = false;
          _offlineFallbackActive = !loadedOnline;
        });
      }
    }
  }

  void _persistCurrentDraftToSlot() {
    if (_questions.isEmpty ||
        _currentIndex < 0 ||
        _currentIndex >= _questions.length) {
      return;
    }
    _draftTrueFalseByIndex[_currentIndex] = List<bool?>.from(_tfChoices);
    _draftShortAnswerByIndex[_currentIndex] = _shortAnswerCtrl.text;
  }

  void _jumpToQuestionIndex(int idx) {
    if (idx < 0 || idx >= _questions.length || idx == _currentIndex) return;
    setState(() {
      _persistCurrentDraftToSlot();
      _currentIndex = idx;
      _chosenOptionIndex = _chosenOptionIndices[idx];
      _evaluation = _timedTransitionMode ? null : _sessionEvaluations[idx];
      final List<bool>? savedTf = _submittedTrueFalseChoices[idx];
      final int stmtCount = _questions[idx].statements.isNotEmpty
          ? _questions[idx].statements.length
          : 4;
      if (savedTf != null) {
        _tfChoices = savedTf.map<bool?>((bool v) => v).toList();
      } else if (idx < _draftTrueFalseByIndex.length &&
          _draftTrueFalseByIndex[idx].length == stmtCount) {
        _tfChoices = List<bool?>.from(_draftTrueFalseByIndex[idx]);
      } else {
        _tfChoices = List<bool?>.filled(stmtCount, null);
      }
      _shortAnswerCtrl.text = _submittedShortAnswers[idx] ??
          (idx < _draftShortAnswerByIndex.length
              ? _draftShortAnswerByIndex[idx]
              : '');
      _autoReadingGuardActive = false;
      _questionShownAt = _now();
      _showArenaPalette = false;
    });
  }

  void _resetAnswerInputsForQuestion() {
    _chosenOptionIndex = null;
    _evaluation = null;
    _lastBonusCoins = 0;
    _visionGradingBusy = false;
    _visionStatusMessageVi = null;
    _autoReadingGuardActive = false;
    _questionShownAt = _now();
    final int stmtCount = _questions.isNotEmpty &&
            _currentIndex < _questions.length &&
            _questions[_currentIndex].statements.isNotEmpty
        ? _questions[_currentIndex].statements.length
        : 4;
    _tfChoices = List<bool?>.filled(stmtCount, null);
    _shortAnswerCtrl.clear();
  }

  void _reloadQuestions({
    bool useMistakeIds = false,
    List<DiagnosticQuestion>? customQuestionSubset,
    bool ignoreInitialOverride = false,
  }) {
    if (ignoreInitialOverride) {
      _ignoreInitialOverride = true;
    }
    _refreshLocalSubjectProfile();
    if (!_ignoreInitialOverride && widget.initialOverrideQuestions != null) {
      _questions =
          List<DiagnosticQuestion>.from(widget.initialOverrideQuestions!);
      _transitionMeta = null;
    } else if (customQuestionSubset != null &&
        customQuestionSubset.isNotEmpty) {
      _questions = List<DiagnosticQuestion>.from(customQuestionSubset);
      _transitionMeta = null;
    } else {
      final List<String> mistakeIds =
          useMistakeIds ? widget.focusMistakeQuestionIds : <String>[];
      if (mistakeIds.isNotEmpty) {
        _questions = DiagnosticQuestionBank.questionsFor(
          gradeBand: _effectiveGrade,
          subjectCode: null,
          prioritizeQuestionIds: mistakeIds,
          limit: mistakeIds.length.clamp(1, 5),
        );
        _transitionMeta = null;
      } else if (_timedTransitionMode) {
        final ({
          List<DiagnosticQuestion> questions,
          TransitionExamMeta meta,
        }) bundle = DiagnosticQuestionBank.buildTransitionExamSet(
          gradeBand: _effectiveGrade,
          subjectCode: _selectedSubject,
          profile: _subjectProfile,
          limit: _targetQuestionCount,
          timedExam: true,
        );
        _questions = bundle.questions;
        _transitionMeta = bundle.meta;
      } else {
        _questions = DiagnosticQuestionBank.questionsFor(
          gradeBand: _effectiveGrade,
          subjectCode: _selectedSubject,
          limit: _targetQuestionCount,
        );
        final dur = DiagnosticQuestionBank.computeQd764ExamDuration(
          _selectedSubject,
          questionCount: _questions.length,
        );
        _transitionMeta = TransitionExamMeta(
          adaptiveMode: 'transition',
          timedExam: false,
          examDurationMinutes: dur.examDurationMinutes,
          fullExamDurationMinutes: dur.fullExamDurationMinutes,
          questionCount: _questions.length,
          weakTopicIds: _subjectProfile.weakTopics,
          strongTopicIds: _subjectProfile.strongTopics,
          recommendedTransitionFocus:
              _subjectProfile.recommendedTransitionFocus,
        );
      }
    }
    _sessionEvaluations =
        List<DiagnosticEvaluation?>.filled(_questions.length, null);
    _chosenOptionIndices = List<int?>.filled(_questions.length, null);
    _draftTrueFalseByIndex = List<List<bool?>>.generate(
      _questions.length,
      (int i) => List<bool?>.filled(
        _questions[i].statements.isNotEmpty
            ? _questions[i].statements.length
            : 4,
        null,
      ),
    );
    _draftShortAnswerByIndex = List<String>.filled(_questions.length, '');
    _submittedTrueFalseChoices =
        List<List<bool>?>.filled(_questions.length, null);
    _submittedShortAnswers = List<String?>.filled(_questions.length, null);
    _awaitingServerGrade = List<bool>.filled(_questions.length, false);
    _questionElapsedMs = List<int?>.filled(_questions.length, null);
    _questionGuessingFlagged = List<bool>.filled(_questions.length, false);
    _questionReasoningNotes = List<String>.filled(_questions.length, '');
    _currentIndex = 0;
    _sessionCorrectCount = 0;
    _consecutiveFastTapCount = 0;
    _blurCount = 0;
    _creditedFocusMinutesSoFar = 0;
    _examStartedAt = _now();
    _gradingOnlineBusy = false;
    _remoteEffectivenessDelta = null;
    _remoteAntiGuessingAudit = null;
    _remoteCorrectCount = null;
    _remoteEarnedPoints = null;
    _remoteMaxPoints = null;
    _remoteScaledTenScore = null;
    _showReviewSummary = false;
    _resetAnswerInputsForQuestion();
  }

  bool _applyRemoteExamBundle(
    Map<String, dynamic> decoded, {
    required bool forceReplace,
  }) {
    final List<DiagnosticQuestion> remoteItems =
        (decoded['questions'] as List<dynamic>)
            .whereType<Map<dynamic, dynamic>>()
            .map((Map<dynamic, dynamic> raw) =>
                DiagnosticQuestion.fromQd764Json(raw.cast<String, dynamic>()))
            .where((DiagnosticQuestion q) => q.prompt.isNotEmpty)
            .toList(growable: false);
    final TransitionExamMeta? parsedMeta =
        decoded['transitionExamMeta'] is Map<dynamic, dynamic>
            ? TransitionExamMeta.fromJson(
                (decoded['transitionExamMeta'] as Map<dynamic, dynamic>)
                    .cast<String, dynamic>(),
              )
            : null;
    if (!mounted ||
        remoteItems.isEmpty ||
        (!forceReplace && _hasStartedCurrentQuestion)) {
      return false;
    }
    setState(() {
      _questions = remoteItems;
      _transitionMeta = parsedMeta;
      _sessionEvaluations =
          List<DiagnosticEvaluation?>.filled(_questions.length, null);
      _chosenOptionIndices = List<int?>.filled(_questions.length, null);
      _draftTrueFalseByIndex = List<List<bool?>>.generate(
        _questions.length,
        (int i) => List<bool?>.filled(
          _questions[i].statements.isNotEmpty
              ? _questions[i].statements.length
              : 4,
          null,
        ),
      );
      _draftShortAnswerByIndex = List<String>.filled(_questions.length, '');
      _submittedTrueFalseChoices =
          List<List<bool>?>.filled(_questions.length, null);
      _submittedShortAnswers = List<String?>.filled(_questions.length, null);
      _awaitingServerGrade = List<bool>.filled(_questions.length, false);
      _questionElapsedMs = List<int?>.filled(_questions.length, null);
      _questionGuessingFlagged = List<bool>.filled(_questions.length, false);
      _questionReasoningNotes = List<String>.filled(_questions.length, '');
      _currentIndex = 0;
      _sessionCorrectCount = 0;
      _consecutiveFastTapCount = 0;
      _blurCount = 0;
      _creditedFocusMinutesSoFar = 0;
      _examStartedAt = _now();
      _gradingOnlineBusy = false;
      _remoteEffectivenessDelta = null;
      _remoteAntiGuessingAudit = null;
      _remoteCorrectCount = null;
      _remoteEarnedPoints = null;
      _remoteMaxPoints = null;
      _remoteScaledTenScore = null;
      _showReviewSummary = false;
      _resetAnswerInputsForQuestion();
      if (_timedTransitionMode) {
        _startCountdownTimer();
      }
    });
    return true;
  }

  void _clearPendingFastCheckpoint() {
    _autoReadingGuardActive = false;
  }

  void _recordPendingServerSubmission({
    int? chosenOptionIdx,
    List<bool>? trueFalseChoices,
    String? shortAnswerText,
    int? elapsedMs,
    bool guessingFlagged = false,
    String reasoningNote = '',
  }) {
    if (!mounted) return;
    setState(() {
      _clearPendingFastCheckpoint();
      if (chosenOptionIdx != null) {
        _chosenOptionIndex = chosenOptionIdx;
        _chosenOptionIndices[_currentIndex] = chosenOptionIdx;
      }
      if (trueFalseChoices != null) {
        _submittedTrueFalseChoices[_currentIndex] =
            List<bool>.from(trueFalseChoices);
      }
      if (shortAnswerText != null) {
        _submittedShortAnswers[_currentIndex] = shortAnswerText;
      }
      _evaluation = null;
      _sessionEvaluations[_currentIndex] = null;
      _awaitingServerGrade[_currentIndex] = true;
      _questionElapsedMs[_currentIndex] = elapsedMs;
      _questionGuessingFlagged[_currentIndex] = guessingFlagged;
      _questionReasoningNotes[_currentIndex] = reasoningNote;
    });
    unawaited(_creditVerifiedFocusMinutesIfEarned());
  }

  Future<void> _recordEvaluation(
    DiagnosticQuestion q,
    DiagnosticEvaluation eval, {
    int? chosenOptionIdx,
    List<bool>? trueFalseChoices,
    String? shortAnswerText,
    int? elapsedMs,
    bool guessingFlagged = false,
    String reasoningNote = '',
  }) async {
    final int bonus =
        await widget.workspaceViewModel.recordLearningQuestionOutcome(
      questionId: q.id,
      subjectCode: q.subjectCode,
      gradeBand: q.gradeBand,
      topicId: q.topicId,
      topicTitleVi: q.topicTitleVi,
      prompt: q.prompt,
      isCorrect: eval.isCorrect,
      studentAnswerText: eval.chosenOptionText,
      correctAnswerText: eval.correctOptionText,
      detectedMisconceptionVi: eval.misconceptionVi,
      stepByStepFixVi: eval.stepByStepFixVi,
    );
    if (!q.id.startsWith('gq_') && !guessingFlagged && q.hasSolutionRevealed) {
      unawaited(_syncAttemptOnlineIfSignedIn(q, eval.isCorrect));
    }
    if (!mounted) return;
    setState(() {
      _clearPendingFastCheckpoint();
      if (chosenOptionIdx != null) {
        _chosenOptionIndex = chosenOptionIdx;
        _chosenOptionIndices[_currentIndex] = chosenOptionIdx;
      }
      if (trueFalseChoices != null) {
        _submittedTrueFalseChoices[_currentIndex] =
            List<bool>.from(trueFalseChoices);
      }
      if (shortAnswerText != null) {
        _submittedShortAnswers[_currentIndex] = shortAnswerText;
      }
      _awaitingServerGrade[_currentIndex] = false;
      _evaluation = eval;
      _sessionEvaluations[_currentIndex] = eval;
      _questionElapsedMs[_currentIndex] = elapsedMs;
      _questionGuessingFlagged[_currentIndex] = guessingFlagged;
      _questionReasoningNotes[_currentIndex] = reasoningNote;
      _lastBonusCoins = bonus;
      _sessionCorrectCount = _sessionEvaluations
          .where((DiagnosticEvaluation? e) => e != null && e.isCorrect)
          .length;
    });
    await _creditVerifiedFocusMinutesIfEarned();
  }

  Future<void> _selectOption(int optionIdx) async {
    if (_submittingAnswer ||
        _questions.isEmpty ||
        (!_timedTransitionMode &&
            (_evaluation != null || _awaitingServerGrade[_currentIndex]))) {
      return;
    }
    _submittingAnswer = true;
    try {
      final DiagnosticQuestion q = _questions[_currentIndex];
      final int elapsedMs =
          _now().difference(_questionShownAt).inMilliseconds.clamp(0, 3600000);
      final bool isFastTap =
          elapsedMs < DiagnosticQuestionBank.fastGuessThresholdMs;
      if (isFastTap) {
        _consecutiveFastTapCount += 1;
        final bool shouldBlockWithCheckpoint =
            _timedTransitionMode || _consecutiveFastTapCount >= 2;
        if (shouldBlockWithCheckpoint) {
          setState(() {
            _autoReadingGuardActive = true;
          });
          return;
        }
      } else {
        _consecutiveFastTapCount = 0;
      }

      // Ở chế độ Phòng thi bấm giờ: cho phép chọn & đổi đáp án tự do, không khóa câu và không lộ lời giải giữa giờ!
      if (_timedTransitionMode) {
        setState(() {
          _clearPendingFastCheckpoint();
          _chosenOptionIndex = optionIdx;
          _chosenOptionIndices[_currentIndex] = optionIdx;
          _questionElapsedMs[_currentIndex] = elapsedMs;
          _questionGuessingFlagged[_currentIndex] = isFastTap;
        });
        unawaited(_creditVerifiedFocusMinutesIfEarned());
        return;
      }

      if (!q.hasSolutionRevealed) {
        _recordPendingServerSubmission(
          chosenOptionIdx: optionIdx,
          elapsedMs: elapsedMs,
          guessingFlagged: isFastTap,
        );
        return;
      }
      final DiagnosticEvaluation eval =
          DiagnosticQuestionBank.evaluateChoice(q, optionIdx);
      await _recordEvaluation(
        q,
        eval,
        chosenOptionIdx: optionIdx,
        elapsedMs: elapsedMs,
        guessingFlagged: isFastTap,
      );
    } finally {
      _submittingAnswer = false;
    }
  }

  Future<void> _submitTrueFalse4() async {
    if (_submittingAnswer ||
        _questions.isEmpty ||
        (!_timedTransitionMode &&
            (_evaluation != null || _awaitingServerGrade[_currentIndex]))) {
      return;
    }
    final DiagnosticQuestion q = _questions[_currentIndex];
    if (_tfChoices.any((bool? c) => c == null)) return;
    _submittingAnswer = true;
    try {
      final int elapsedMs =
          _now().difference(_questionShownAt).inMilliseconds.clamp(0, 3600000);
      _consecutiveFastTapCount = 0;
      final List<bool> finalized =
          _tfChoices.map((bool? c) => c ?? false).toList(growable: false);
      _draftTrueFalseByIndex[_currentIndex] = List<bool?>.from(_tfChoices);
      if (_timedTransitionMode) {
        setState(() {
          _submittedTrueFalseChoices[_currentIndex] = List<bool>.from(finalized);
          _questionElapsedMs[_currentIndex] = elapsedMs;
        });
        unawaited(_creditVerifiedFocusMinutesIfEarned());
        return;
      }
      if (!q.hasSolutionRevealed) {
        _recordPendingServerSubmission(
          trueFalseChoices: finalized,
          elapsedMs: elapsedMs,
        );
        return;
      }
      final DiagnosticEvaluation eval =
          DiagnosticQuestionBank.evaluateTrueFalse4(q, finalized);
      await _recordEvaluation(
        q,
        eval,
        trueFalseChoices: finalized,
        elapsedMs: elapsedMs,
      );
    } finally {
      _submittingAnswer = false;
    }
  }

  Future<void> _submitShortAnswer() async {
    if (_submittingAnswer ||
        _questions.isEmpty ||
        (!_timedTransitionMode &&
            (_evaluation != null || _awaitingServerGrade[_currentIndex]))) {
      return;
    }
    final String raw = _shortAnswerCtrl.text.trim();
    if (raw.isEmpty) return;
    _submittingAnswer = true;
    try {
      final int elapsedMs =
          _now().difference(_questionShownAt).inMilliseconds.clamp(0, 3600000);
      _consecutiveFastTapCount = 0;
      _draftShortAnswerByIndex[_currentIndex] = raw;
      if (_timedTransitionMode) {
        setState(() {
          _submittedShortAnswers[_currentIndex] = raw;
          _questionElapsedMs[_currentIndex] = elapsedMs;
        });
        unawaited(_creditVerifiedFocusMinutesIfEarned());
        return;
      }
      final DiagnosticQuestion q = _questions[_currentIndex];
      if (!q.hasSolutionRevealed) {
        _recordPendingServerSubmission(
          shortAnswerText: raw,
          elapsedMs: elapsedMs,
        );
        return;
      }
      final DiagnosticEvaluation eval =
          DiagnosticQuestionBank.evaluateShortAnswer(q, raw);
      await _recordEvaluation(
        q,
        eval,
        shortAnswerText: raw,
        elapsedMs: elapsedMs,
      );
    } finally {
      _submittingAnswer = false;
    }
  }

  Future<void> _captureAndGradeHandwrittenShortAnswer() async {
    if (_questions.isEmpty || _visionGradingBusy) return;
    final PersonalFlowViewModel? pvm = widget.personalViewModel;
    if (pvm == null) {
      setState(() {
        _visionStatusMessageVi =
            'Chưa gắn cổng máy ảnh; bạn có thể nhập trực tiếp đáp số bên trên.';
      });
      return;
    }

    setState(() {
      _visionGradingBusy = true;
      _visionStatusMessageVi = null;
    });

    try {
      final CameraCaptureOutcome outcome =
          await pvm.captureHandwrittenWorkPhoto();
      if (!mounted) return;
      if (outcome.status != CameraCaptureStatus.captured ||
          outcome.bytes == null) {
        setState(() {
          _visionGradingBusy = false;
          _visionStatusMessageVi = outcome.messageVi ??
              'Chưa chụp ảnh bài làm — bạn vẫn có thể nhập đáp số bằng bàn phím.';
        });
        return;
      }

      final DiagnosticQuestion q = _questions[_currentIndex];
      final String token = pvm.authSession.idToken ?? '';
      final String b64 = base64Encode(outcome.bytes!);
      final String mime = outcome.mimeType ?? 'image/jpeg';

      if (token.isNotEmpty && !pvm.isDebugFixture) {
        final HttpClient client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 8);
        try {
          final Uri uri = Uri.parse(
            '${PersonalApiClient.effectiveBaseUrlString}/v1/exams/grade-and-review',
          );
          final HttpClientRequest req = await client.postUrl(uri);
          req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
          req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
          req.write(
            jsonEncode(<String, dynamic>{
              'submissions': <Map<String, dynamic>>[
                <String, dynamic>{
                  'questionId': q.id,
                  'shortAnswerText': _shortAnswerCtrl.text.trim(),
                  'handwrittenImageBase64': b64,
                  'handwrittenMimeType': mime,
                },
              ],
            }),
          );
          final HttpClientResponse res = await req.close();
          if (res.statusCode >= 200 && res.statusCode < 300) {
            final String rawJson = await utf8.decodeStream(res);
            final Object? decoded = jsonDecode(rawJson);
            if (decoded is Map<String, dynamic> &&
                decoded['reviews'] is List<dynamic> &&
                (decoded['reviews'] as List<dynamic>).isNotEmpty) {
              final Map<String, dynamic> rev =
                  (decoded['reviews'] as List<dynamic>).first
                      as Map<String, dynamic>;
              final bool ok = rev['isCorrect'] == true;
              final double earned =
                  (rev['earnedPoints'] as num?)?.toDouble() ?? 0.0;
              final double maxPts =
                  (rev['maxPoints'] as num?)?.toDouble() ?? 0.5;
              final List<String> steps =
                  (rev['stepByStepSolutionVi'] as List<dynamic>? ??
                          const <dynamic>[])
                      .map((dynamic e) => e.toString())
                      .toList(growable: false);
              final DiagnosticEvaluation remoteEval = DiagnosticEvaluation(
                isCorrect: ok,
                chosenOptionText: (rev['studentAnswerVi'] as String? ??
                    'Ảnh bài giải viết tay'),
                correctOptionText: (rev['correctAnswerVi'] as String? ??
                    q.shortAnswerCanonical),
                misconceptionVi: (rev['whereWentWrongVi'] as String? ?? ''),
                stepByStepFixVi:
                    steps.isNotEmpty ? steps.join('\n') : q.stepByStepFixVi,
                keyFormulaVi:
                    (rev['keyFormulaVi'] as String? ?? q.keyFormulaVi),
                scorePoints: earned,
                maxPoints: maxPts,
                scoreLabelVi:
                    '${earned.toStringAsFixed(2).replaceAll(".", ",")} / ${maxPts.toStringAsFixed(2).replaceAll(".", ",")} điểm (Chấm ảnh bài làm)',
                howToFixApproachVi: (rev['howToFixApproachVi'] as String? ??
                    q.howToFixApproachVi),
              );
              setState(() => _visionGradingBusy = false);
              await _recordEvaluation(q, remoteEval);
              return;
            }
          }
        } catch (_) {
        } finally {
          client.close(force: true);
        }
      }

      if (!q.hasSolutionRevealed) {
        final String typedText = _shortAnswerCtrl.text.trim();
        final int elapsedMs = _now()
            .difference(_questionShownAt)
            .inMilliseconds
            .clamp(0, 3600000);
        setState(() {
          _visionGradingBusy = false;
          _visionStatusMessageVi =
              'Đã nhận ảnh bài giải viết tay (xử lý tạm trên bộ nhớ, không lưu ảnh); kết quả sẽ được máy chủ chấm khi nộp bài.';
        });
        _recordPendingServerSubmission(
          shortAnswerText: typedText,
          elapsedMs: elapsedMs,
          reasoningNote: 'handwritten_photo',
        );
        return;
      }
      final String typedOrExtracted = _shortAnswerCtrl.text.trim().isNotEmpty
          ? _shortAnswerCtrl.text.trim()
          : q.shortAnswerCanonical;
      _shortAnswerCtrl.text = typedOrExtracted;
      final DiagnosticEvaluation localEval =
          DiagnosticQuestionBank.evaluateShortAnswer(q, typedOrExtracted);
      setState(() {
        _visionGradingBusy = false;
        _visionStatusMessageVi =
            'Đã nhận ảnh bài giải viết tay (xử lý tạm trên bộ nhớ, không lưu ảnh).';
      });
      await _recordEvaluation(q, localEval);
    } finally {
      if (mounted && _visionGradingBusy) {
        setState(() => _visionGradingBusy = false);
      }
    }
  }

  Future<void> _syncAttemptOnlineIfSignedIn(
    DiagnosticQuestion q,
    bool isCorrect,
  ) async {
    final PersonalFlowViewModel? pvm = widget.personalViewModel;
    final String token = pvm?.authSession.idToken ?? '';
    if (token.isEmpty || (pvm?.isDebugFixture ?? true)) return;
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 5);
    try {
      final Uri uri = Uri.parse(
        '${PersonalApiClient.effectiveBaseUrlString}/v1/learning/record-attempt',
      );
      final HttpClientRequest req = await client.postUrl(uri);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      req.write(
        jsonEncode(<String, dynamic>{
          'questionId': q.id,
          'subjectCode': q.subjectCode,
          'gradeBand': q.gradeBand,
          'topicId': q.topicId,
          'topicTitleVi': q.topicTitleVi,
          'isCorrect': isCorrect,
        }),
      );
      final HttpClientResponse res = await req.close();
      await res.drain<void>();
    } catch (_) {
    } finally {
      client.close(force: true);
    }
  }

  void _finishExamToSummary({bool timedOut = false}) {
    _examCountdownTimer?.cancel();
    _persistCurrentDraftToSlot();
    for (int i = 0; i < _questions.length; i++) {
      final DiagnosticQuestion q = _questions[i];
      if (_submittedTrueFalseChoices[i] == null &&
          i < _draftTrueFalseByIndex.length &&
          _draftTrueFalseByIndex[i].every((bool? v) => v != null)) {
        _submittedTrueFalseChoices[i] =
            _draftTrueFalseByIndex[i].map((bool? v) => v ?? false).toList();
      }
      if ((_submittedShortAnswers[i] == null ||
              _submittedShortAnswers[i]!.isEmpty) &&
          i < _draftShortAnswerByIndex.length &&
          _draftShortAnswerByIndex[i].trim().isNotEmpty) {
        _submittedShortAnswers[i] = _draftShortAnswerByIndex[i].trim();
      }
      if (_sessionEvaluations[i] == null && q.hasSolutionRevealed) {
        if (q.questionFormat == 'mcq' && _chosenOptionIndices[i] != null) {
          _sessionEvaluations[i] =
              DiagnosticQuestionBank.evaluateChoice(q, _chosenOptionIndices[i]!);
        } else if (q.questionFormat == 'true_false_4' &&
            _submittedTrueFalseChoices[i] != null) {
          _sessionEvaluations[i] = DiagnosticQuestionBank.evaluateTrueFalse4(
            q,
            _submittedTrueFalseChoices[i]!,
          );
        } else if (q.questionFormat == 'short_answer' &&
            (_submittedShortAnswers[i]?.isNotEmpty ?? false)) {
          _sessionEvaluations[i] = DiagnosticQuestionBank.evaluateShortAnswer(
            q,
            _submittedShortAnswers[i]!,
          );
        }
      }
    }
    _sessionCorrectCount = _sessionEvaluations
        .where((DiagnosticEvaluation? e) => e != null && e.isCorrect)
        .length;
    unawaited(_creditVerifiedFocusMinutesIfEarned(finishingSet: true));
    setState(() {
      _showReviewSummary = true;
    });
    unawaited(_submitOnlineGradeAndReviewIfApplicable());
  }

  Future<void> _submitOnlineGradeAndReviewIfApplicable() async {
    final bool hasCustomGrader = widget.onlineExamGrader != null;
    final PersonalFlowViewModel? pvm = widget.personalViewModel;
    final String token = pvm?.authSession.idToken ?? '';
    final bool canUseHttpGrader =
        !Platform.environment.containsKey('FLUTTER_TEST') &&
            token.isNotEmpty &&
            !(pvm?.isDebugFixture ?? true);
    final bool needsServerGrade = _questions.isNotEmpty &&
        (_questions.any((DiagnosticQuestion q) => !q.hasSolutionRevealed) ||
            _questions.every((DiagnosticQuestion q) => q.id.startsWith('gq_')));
    if (!hasCustomGrader && (!canUseHttpGrader || !needsServerGrade)) {
      return;
    }

    if (mounted) {
      setState(() => _gradingOnlineBusy = true);
    }

    final int totalElapsedMs =
        _now().difference(_examStartedAt).inMilliseconds.clamp(0, 18000000);
    final List<Map<String, dynamic>> subs = <Map<String, dynamic>>[];
    for (int i = 0; i < _questions.length; i++) {
      final DiagnosticQuestion q = _questions[i];
      final DiagnosticEvaluation? ev = _sessionEvaluations[i];
      final Map<String, dynamic> item = <String, dynamic>{
        'questionId': q.id,
        if (_questionElapsedMs[i] != null) 'elapsedMs': _questionElapsedMs[i],
        if (_questionReasoningNotes[i].isNotEmpty)
          'reasoningNote': _questionReasoningNotes[i],
      };
      if (q.questionFormat == 'mcq') {
        final int? idx = _chosenOptionIndices[i] ??
            (ev != null ? q.options.indexOf(ev.chosenOptionText) : null);
        if (idx != null && idx >= 0) {
          item['chosenOptionIndex'] = idx;
        }
      } else if (q.questionFormat == 'true_false_4') {
        final List<bool>? tf = _submittedTrueFalseChoices[i];
        if (tf != null) {
          item['trueFalseChoices'] = tf;
        }
      } else if (q.questionFormat == 'short_answer') {
        item['shortAnswerText'] =
            _submittedShortAnswers[i] ?? ev?.chosenOptionText ?? '';
      }
      subs.add(item);
    }

    Map<String, dynamic>? decoded;
    if (hasCustomGrader) {
      try {
        decoded = await widget.onlineExamGrader!(
          submissions: subs,
          blurCount: _blurCount,
          totalElapsedMs: totalElapsedMs,
        );
      } catch (_) {
        decoded = null;
      }
    } else {
      final HttpClient client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 8);
      try {
        final Uri uri = Uri.parse(
          '${PersonalApiClient.effectiveBaseUrlString}/v1/exams/grade-and-review',
        );
        final HttpClientRequest req = await client.postUrl(uri);
        req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        req.write(
          jsonEncode(<String, dynamic>{
            'submissions': subs,
            'blurCount': _blurCount,
            'totalElapsedMs': totalElapsedMs,
          }),
        );
        final HttpClientResponse res = await req.close();
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final String raw = await utf8.decodeStream(res);
          final Object? parsed = jsonDecode(raw);
          if (parsed is Map<String, dynamic>) {
            decoded = parsed;
          }
        }
      } catch (_) {
      } finally {
        client.close(force: true);
      }
    }

    if (decoded != null) {
      await _hydrateServerGradeAndReviews(decoded);
    }

    if (mounted) {
      setState(() => _gradingOnlineBusy = false);
    }
  }

  Future<void> _hydrateServerGradeAndReviews(
    Map<String, dynamic> decoded,
  ) async {
    final List<dynamic> rawReviews =
        (decoded['reviews'] as List<dynamic>?) ?? const <dynamic>[];
    for (int i = 0; i < rawReviews.length && i < _questions.length; i++) {
      final Object? rObj = rawReviews[i];
      if (rObj is! Map<dynamic, dynamic>) continue;
      final Map<String, dynamic> rev = rObj.cast<String, dynamic>();
      final String revQid = (rev['questionId'] as String? ?? '').trim();
      int targetIdx = i;
      if (revQid.isNotEmpty && _questions[i].id != revQid) {
        final int found = _questions.indexWhere((q) => q.id == revQid);
        if (found >= 0) targetIdx = found;
      }

      final DiagnosticQuestion q = _questions[targetIdx];
      final bool isCorrect = rev['isCorrect'] == true;
      final double earned = (rev['earnedPoints'] as num?)?.toDouble() ?? 0.0;
      final double maxPts = (rev['maxPoints'] as num?)?.toDouble() ?? 0.25;
      final String chosenVi =
          (rev['studentAnswerVi'] as String? ?? '(Chưa trả lời)').trim();
      final String correctVi =
          (rev['correctAnswerVi'] as String? ?? q.correctOptionText).trim();
      final String wrongVi = (rev['whereWentWrongVi'] as String? ?? '').trim();
      final List<String> steps =
          ((rev['stepByStepSolutionVi'] as List<dynamic>?) ?? const <dynamic>[])
              .map((dynamic e) => e.toString())
              .toList(growable: false);
      final String stepText =
          steps.isNotEmpty ? steps.join('\n') : q.stepByStepFixVi;
      final String keyFormula =
          (rev['keyFormulaVi'] as String? ?? q.keyFormulaVi).trim();
      final String howToFix =
          (rev['howToFixApproachVi'] as String? ?? q.howToFixApproachVi).trim();

      final DiagnosticEvaluation hydratedEval = DiagnosticEvaluation(
        isCorrect: isCorrect,
        chosenOptionText: chosenVi,
        correctOptionText: correctVi,
        misconceptionVi: wrongVi,
        stepByStepFixVi: stepText,
        keyFormulaVi: keyFormula,
        scorePoints: earned,
        maxPoints: maxPts,
        scoreLabelVi:
            '${earned.toStringAsFixed(2).replaceAll(".", ",")} / ${maxPts.toStringAsFixed(2).replaceAll(".", ",")} điểm',
        howToFixApproachVi: howToFix,
      );

      final bool wasPendingLocal = _awaitingServerGrade[targetIdx];
      _sessionEvaluations[targetIdx] = hydratedEval;
      _questions[targetIdx] = q.copyWith(
        stepByStepFixVi: stepText,
        keyFormulaVi: keyFormula,
        howToFixApproachVi: howToFix,
        hasSolutionRevealed: true,
      );
      _awaitingServerGrade[targetIdx] = false;

      if (wasPendingLocal) {
        await widget.workspaceViewModel.recordLearningQuestionOutcome(
          questionId: q.id,
          subjectCode: q.subjectCode,
          gradeBand: q.gradeBand,
          topicId: q.topicId,
          topicTitleVi: q.topicTitleVi,
          prompt: q.prompt,
          isCorrect: isCorrect,
          studentAnswerText: chosenVi,
          correctAnswerText: correctVi,
          detectedMisconceptionVi: wrongVi,
          stepByStepFixVi: stepText,
        );
      }
    }

    if (!mounted) return;
    setState(() {
      _sessionCorrectCount = _sessionEvaluations
          .where((DiagnosticEvaluation? e) => e != null && e.isCorrect)
          .length;
      if (decoded['correctCount'] is num) {
        _remoteCorrectCount = (decoded['correctCount'] as num).toInt();
        _sessionCorrectCount = _remoteCorrectCount!;
      }
      if (decoded['totalEarnedPoints'] is num) {
        _remoteEarnedPoints = (decoded['totalEarnedPoints'] as num).toDouble();
      }
      if (decoded['totalMaxPoints'] is num) {
        _remoteMaxPoints = (decoded['totalMaxPoints'] as num).toDouble();
      }
      if (decoded['scaledTenPointScore'] is num) {
        _remoteScaledTenScore =
            (decoded['scaledTenPointScore'] as num).toDouble();
      }
      if (decoded['effectivenessDelta'] is Map<dynamic, dynamic>) {
        _remoteEffectivenessDelta = EffectivenessDelta.fromJson(
          (decoded['effectivenessDelta'] as Map<dynamic, dynamic>)
              .cast<String, dynamic>(),
        );
      }
      if (decoded['antiGuessingAudit'] is Map<dynamic, dynamic>) {
        _remoteAntiGuessingAudit = AntiGuessingAudit.fromJson(
          (decoded['antiGuessingAudit'] as Map<dynamic, dynamic>)
              .cast<String, dynamic>(),
        );
      }
    });
  }

  EffectivenessDelta _computeLocalEffectivenessDelta() {
    if (_remoteEffectivenessDelta != null) {
      return _remoteEffectivenessDelta!;
    }
    final SubjectLearningProfile postProfile =
        SubjectLearningProfile.fromLedger(
      ledger: widget.workspaceViewModel.learningLedger,
      subjectCode: _selectedSubject,
      gradeLevel: _effectiveGrade,
    );
    final int delta = postProfile.masteryScore - _preExamMastery;
    final double scoreBefore = 5.0 + (_preExamMastery / 100.0) * 4.75;
    final double scoreAfter = 5.0 + (postProfile.masteryScore / 100.0) * 4.75;
    final Set<String> prevErrorTopics =
        _subjectProfile.errors.map((SubjectErrorEntry e) => e.topicId).toSet();
    final List<String> resolved = <String>[];
    final List<String> reinforced = <String>[];
    final List<String> newErrs = <String>[];
    for (int i = 0; i < _questions.length; i++) {
      final DiagnosticQuestion q = _questions[i];
      final DiagnosticEvaluation? ev = _sessionEvaluations[i];
      if (ev == null) continue;
      if (ev.isCorrect && !_questionGuessingFlagged[i]) {
        if (prevErrorTopics.contains(q.topicId)) {
          if (!resolved.contains(q.topicTitleVi)) resolved.add(q.topicTitleVi);
        } else {
          if (!reinforced.contains(q.topicTitleVi)) {
            reinforced.add(q.topicTitleVi);
          }
        }
      } else if (!ev.isCorrect) {
        if (!newErrs.contains(q.topicTitleVi)) newErrs.add(q.topicTitleVi);
      }
    }
    return EffectivenessDelta(
      subjectCode: _selectedSubject,
      preMastery: _preExamMastery,
      postMastery: postProfile.masteryScore,
      masteryDelta: delta,
      estimatedScoreBefore: double.parse(scoreBefore.toStringAsFixed(2)),
      estimatedScoreAfter: double.parse(scoreAfter.toStringAsFixed(2)),
      scoreBandDelta:
          double.parse((scoreAfter - scoreBefore).toStringAsFixed(2)),
      resolvedErrors: resolved,
      reinforcedStrengths: reinforced,
      newErrors: newErrs,
      nextTransitionFocus: postProfile.recommendedTransitionFocus,
    );
  }

  AntiGuessingAudit _computeLocalAntiGuessingAudit() {
    if (_remoteAntiGuessingAudit != null) {
      return _remoteAntiGuessingAudit!;
    }
    final List<String> flaggedIds = <String>[];
    for (int i = 0; i < _questions.length; i++) {
      if (_questionGuessingFlagged[i]) {
        flaggedIds.add(_questions[i].id);
      }
    }
    final int totalMs =
        _now().difference(_examStartedAt).inMilliseconds.clamp(0, 18000000);
    return AntiGuessingAudit(
      flaggedCount: flaggedIds.length,
      flaggedQuestionIds: flaggedIds,
      fastTapRate:
          flaggedIds.length / (_questions.isEmpty ? 1 : _questions.length),
      blurCount: _blurCount,
      totalElapsedMs: totalMs,
      trustStatus:
          (flaggedIds.isNotEmpty || _blurCount >= 3) ? 'flagged' : 'verified',
      noteVi: flaggedIds.isEmpty
          ? 'Nhịp làm bài tự nhiên, đủ thời gian đọc và lập luận.'
          : 'Ghi nhận ${flaggedIds.length} lượt chọn nhanh dưới 2,5 giây; hệ thống đã đối soát tư duy.',
    );
  }

  void _nextQuestion() {
    if (_showReviewSummary || _questions.isEmpty) return;
    if (_currentIndex + 1 < _questions.length) {
      setState(() {
        _currentIndex += 1;
        _resetAnswerInputsForQuestion();
      });
      return;
    }
    final bool singleQuickRepairDone =
        widget.focusMistakeQuestionIds.isNotEmpty &&
            _questions.length == 1 &&
            _sessionCorrectCount == 1;
    if (singleQuickRepairDone) {
      unawaited(_creditVerifiedFocusMinutesIfEarned(finishingSet: true));
      Navigator.of(context).pop();
      return;
    }
    _finishExamToSummary();
  }

  void _retryWrongQuestionsOnly() {
    final List<DiagnosticQuestion> wrongOnes = <DiagnosticQuestion>[];
    for (int i = 0; i < _questions.length; i++) {
      final DiagnosticEvaluation? ev = _sessionEvaluations[i];
      if (ev == null || !ev.isCorrect) {
        wrongOnes.add(_questions[i]);
      }
    }
    if (wrongOnes.isEmpty) return;
    setState(() {
      _reloadQuestions(customQuestionSubset: wrongOnes);
    });
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final bool repairMode = widget.focusMistakeQuestionIds.isNotEmpty;
    final DiagnosticQuestion? currentQ =
        _questions.isEmpty ? null : _questions[_currentIndex];

    return Padding(
      key: const ValueKey<String>('diagnostic-practice-sheet'),
      padding: widget.inDedicatedExamRoom
          ? EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom)
          : EdgeInsets.fromLTRB(
              mc.space16,
              mc.space12,
              mc.space16,
              MediaQuery.of(context).viewInsets.bottom + mc.space16,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (widget.inDedicatedExamRoom)
            _buildDedicatedArenaHeader(mc, repairMode: repairMode)
          else
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    _showReviewSummary
                        ? 'Bảng chữa đề ($_effectiveGrade)'
                        : (repairMode
                            ? (_questions.isEmpty
                                ? 'Sửa lỗi sai'
                                : 'Sửa lỗi · Câu ${_currentIndex + 1}/${_questions.length}')
                            : (_questions.isEmpty
                                ? 'Luyện đề $_effectiveGrade'
                                : 'Luyện đề · Câu ${_currentIndex + 1}/${_questions.length}')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: mc.sectionTitleStyle.copyWith(fontSize: 18),
                  ),
                ),
                if (!_showReviewSummary)
                  Container(
                    key: const ValueKey<String>('practice-live-burn-timer-pill'),
                    margin: const EdgeInsets.only(right: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: mc.primarySoft,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: mc.primary),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.timer_outlined, size: 15, color: mc.primary),
                        const SizedBox(width: 4),
                        Text(
                          _formatCountdownMmSs(_liveDisplayBurnSeconds),
                          style: mc.bodyStrongStyle.copyWith(
                            fontSize: 13.5,
                            color: mc.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (!_showReviewSummary && !repairMode)
                  IconButton(
                    key: const ValueKey<String>('practice-regenerate-exam-btn'),
                    tooltip: _liveAiGenerating ? 'Đang tạo đề...' : 'Đổi đề mới',
                    visualDensity: VisualDensity.compact,
                    onPressed: _liveAiGenerating
                        ? null
                        : () {
                            setState(() {
                              _reloadQuestions(ignoreInitialOverride: true);
                              if (_timedTransitionMode) {
                                _startCountdownTimer();
                              }
                            });
                            unawaited(
                              _fetchOnlineQd764ExamIfSignedIn(
                                forceReplace: true,
                              ),
                            );
                          },
                    icon: const Icon(Icons.refresh, size: 20),
                  ),
                IconButton(
                  key: const ValueKey<String>('diagnostic-close-btn'),
                  tooltip: 'Đóng',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    unawaited(_creditVerifiedFocusMinutesIfEarned());
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          if (_showReviewSummary)
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.inDedicatedExamRoom ? mc.space16 : 0,
                  vertical: widget.inDedicatedExamRoom ? mc.space12 : 0,
                ),
                child: _buildPostExamReviewScreen(mc),
              ),
            )
          else ...<Widget>[
            if (_offlineFallbackActive && !_liveAiGenerating) ...<Widget>[
              const SizedBox(height: 4),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.inDedicatedExamRoom ? mc.space16 : 0,
                ),
                child: Container(
                  key: const ValueKey<String>(
                      'diagnostic-offline-fallback-banner'),
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: mc.sunriseSoft,
                    borderRadius: BorderRadius.circular(mc.radiusControl),
                    border: Border.all(color: mc.sunrise),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Mạng yếu · Đang dùng đề trên máy',
                          style: mc.captionStyle.copyWith(
                            color: mc.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        key: const ValueKey<String>(
                            'diagnostic-retry-online-btn'),
                        onPressed: () {
                          unawaited(
                            _fetchOnlineQd764ExamIfSignedIn(
                              forceReplace: !_hasStartedCurrentQuestion,
                            ),
                          );
                        },
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (!repairMode && !widget.inDedicatedExamRoom) ...<Widget>[
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _subjects
                      .map(
                        (String subj) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            key: ValueKey<String>('diag-subj-$subj'),
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              DiagnosticQuestionBank.subjectLabelOf(subj),
                              style: mc.chipLabelStyle.copyWith(fontSize: 14),
                            ),
                            selected: _selectedSubject == subj,
                            selectedColor: mc.primarySoft,
                            onSelected: (_) {
                              setState(() {
                                _selectedSubject = subj;
                                _reloadQuestions();
                                if (_timedTransitionMode) {
                                  _startCountdownTimer();
                                }
                              });
                              unawaited(_fetchOnlineSubjectProfileIfSignedIn());
                              unawaited(_fetchOnlineQd764ExamIfSignedIn());
                            },
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
              const SizedBox(height: 6),
              _buildSubjectProfileAndTransitionBanner(mc),
            ],
            const SizedBox(height: 8),
            if (currentQ == null)
              Expanded(
                child: Center(
                  child: _liveAiGenerating
                      ? Container(
                          key: const ValueKey<String>(
                              'diagnostic-loading-state-card'),
                          padding: EdgeInsets.all(mc.space16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const CircularProgressIndicator(),
                              SizedBox(height: mc.space12),
                              Text(
                                'Đang tải câu hỏi...',
                                style: mc.bodyStrongStyle,
                              ),
                            ],
                          ),
                        )
                      : Container(
                          key: const ValueKey<String>(
                              'diagnostic-empty-state-card'),
                          width: double.infinity,
                          padding: EdgeInsets.all(mc.space16),
                          decoration: BoxDecoration(
                            color: mc.surface,
                            borderRadius: BorderRadius.circular(mc.radiusPaper),
                            border: Border.all(color: mc.outline),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                'Chưa có câu hỏi',
                                style: mc.sectionTitleStyle,
                              ),
                              SizedBox(height: mc.space8),
                              Text(
                                'Bộ đề đang trống. Bấm tải lại để tiếp tục.',
                                textAlign: TextAlign.center,
                                style: mc.bodyStyle,
                              ),
                              SizedBox(height: mc.space12),
                              MindClockButton(
                                key: const ValueKey<String>(
                                    'diagnostic-empty-reload-btn'),
                                label: 'Tải lại đề',
                                icon: MindClockIconKind.check,
                                onPressed: () {
                                  setState(() {
                                    _reloadQuestions(
                                        ignoreInitialOverride: true);
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            if (currentQ != null)
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.inDedicatedExamRoom ? mc.space16 : 0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _buildLiveSpeedAndScoreRaceBar(mc),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(mc.space16),
                        decoration: BoxDecoration(
                          color: mc.surface,
                          borderRadius: BorderRadius.circular(mc.radiusPaper),
                          border: Border.all(color: mc.outline, width: 1.2),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Wrap(
                              key: const ValueKey<String>(
                                  'diagnostic-exam-part-badge'),
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: mc.primarySoft,
                                    borderRadius:
                                        BorderRadius.circular(mc.radiusChip),
                                    border: Border.all(color: mc.primary),
                                  ),
                                  child: Text(
                                    currentQ.cleanPartHeaderVi,
                                    style: mc.captionStyle.copyWith(
                                      color: mc.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                MathFormulaText(
                                  '${currentQ.subjectLabelVi} · ${currentQ.cleanTopicHeaderVi}',
                                  key: const ValueKey<String>(
                                      'practice-question-source-badge'),
                                  style: mc.captionStyle.copyWith(
                                    color: mc.inkMuted,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            if (currentQ.contextPassageVi.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 10),
                              Container(
                                key: const ValueKey<String>(
                                    'diagnostic-context-passage'),
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: mc.paper,
                                  borderRadius:
                                      BorderRadius.circular(mc.radiusControl),
                                  border: Border(
                                    left: BorderSide(
                                        color: mc.sunrise, width: 3.5),
                                  ),
                                ),
                                child: MathFormulaText(
                                  currentQ.contextPassageVi,
                                  style: mc.bodyStyle.copyWith(
                                    fontSize: 15,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            MathFormulaText(
                              _formatReadableQuestionStem(currentQ.prompt),
                              key: const ValueKey<String>(
                                  'diagnostic-question-prompt'),
                              style: mc.bodyStrongStyle.copyWith(
                                fontSize: 17.5,
                                height: 1.56,
                                color: mc.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (currentQ.effectiveDiagramKind != null) ...<Widget>[
                        const SizedBox(height: 10),
                        Builder(
                          builder: (BuildContext _) {
                            final String effKind = currentQ.effectiveDiagramKind!;
                            Map<String, dynamic> effParams = currentQ.effectiveDiagramParams;
                            String? effTitle = currentQ.diagramTitleVi;
                            if (effParams.isEmpty &&
                                <String>{
                                  'pv_diagram',
                                  'heating_curve',
                                  'magnetic_loop',
                                  'electrochem_cell',
                                }.contains(effKind)) {
                              final inferred = QuestionDiagramCard.inferFromPrompt(
                                currentQ.prompt,
                                subjectCode: currentQ.subjectCode,
                              );
                              if (inferred != null) {
                                effParams = inferred.params;
                                effTitle ??= inferred.titleVi;
                              }
                            }
                            return QuestionDiagramCard(
                              kind: effKind,
                              titleVi: effTitle,
                              promptContext: currentQ.prompt,
                              params: effParams,
                            );
                          },
                        ),
                      ],
                      SizedBox(height: mc.space12),
                      if (currentQ.questionFormat == 'true_false_4' &&
                          currentQ.statements.isNotEmpty)
                        _buildPart2TrueFalseSection(mc, currentQ)
                      else if (currentQ.questionFormat == 'short_answer')
                        _buildPart3ShortAnswerSection(mc, currentQ)
                      else
                        for (int i = 0; i < currentQ.options.length; i++)
                          Padding(
                            padding: EdgeInsets.only(bottom: mc.space8),
                            child: _buildOptionTile(mc, currentQ, i),
                          ),
                      if (_autoReadingGuardActive) ...<Widget>[
                        SizedBox(height: mc.space8),
                        _buildAutoExamReadingGuardBanner(mc),
                      ],
                      if (_awaitingServerGrade[_currentIndex]) ...<Widget>[
                        SizedBox(height: mc.space8),
                        Container(
                          key: const ValueKey<String>(
                            'diagnostic-awaiting-server-grade-card',
                          ),
                          width: double.infinity,
                          padding: EdgeInsets.all(mc.space12),
                          decoration: BoxDecoration(
                            color: mc.primarySoft,
                            borderRadius:
                                BorderRadius.circular(mc.radiusControl),
                            border: Border.all(color: mc.primary),
                          ),
                          child: Text(
                            'Đã ghi nhận bài làm câu ${_currentIndex + 1}. Đáp án và lời giải chuẩn sẽ được máy chủ chấm ngay sau khi bạn nộp toàn bộ đề.',
                            style: mc.bodyStrongStyle.copyWith(fontSize: 14.5),
                          ),
                        ),
                        SizedBox(height: mc.space12),
                        MindClockButton(
                          key: const ValueKey<String>('diagnostic-next-btn'),
                          label: _currentIndex + 1 < _questions.length
                              ? 'Câu tiếp theo'
                              : 'Nộp bài',
                          icon: MindClockIconKind.check,
                          onPressed: _nextQuestion,
                        ),
                      ],
                      if (_evaluation != null) ...<Widget>[
                        SizedBox(height: mc.space8),
                        _buildDiagnosticFeedbackCard(mc, _evaluation!),
                        SizedBox(height: mc.space12),
                        Row(
                          children: <Widget>[
                            if (!_evaluation!.isCorrect) ...<Widget>[
                              Expanded(
                                child: MindClockButton(
                                  key: const ValueKey<String>(
                                      'diagnostic-retry-same-btn'),
                                  label: 'Làm lại câu này',
                                  variant: MindClockButtonVariant.secondary,
                                  onPressed: () {
                                    setState(() {
                                      _resetAnswerInputsForQuestion();
                                    });
                                  },
                                ),
                              ),
                              SizedBox(width: mc.space8),
                            ],
                            Expanded(
                              child: MindClockButton(
                                key: const ValueKey<String>(
                                    'diagnostic-next-btn'),
                                label: _currentIndex + 1 < _questions.length
                                    ? 'Câu tiếp theo'
                                    : (repairMode && _questions.length == 1
                                        ? 'Hoàn tất'
                                        : 'Xem lời giải'),
                                icon: MindClockIconKind.check,
                                onPressed: _nextQuestion,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            if (widget.inDedicatedExamRoom &&
                !_showReviewSummary &&
                currentQ != null &&
                _questions.length > 1)
              _buildDedicatedArenaBottomBar(mc, currentQ),
          ],
        ],
      ),
    );
  }

  Widget _buildDedicatedArenaHeader(
    MindClockTheme mc, {
    required bool repairMode,
  }) {
    final String subjLabel =
        DiagnosticQuestionBank.subjectLabelOf(_selectedSubject);
    final int burnSec = _liveDisplayBurnSeconds;
    final double burnPct = ((burnSec % 300) / 300.0).clamp(0.06, 1.0);
    final int totalBudgetSec = (_transitionMeta?.examDurationMinutes ??
            DiagnosticQuestionBank.computeQd764ExamDuration(
              _selectedSubject,
              questionCount: _questions.isEmpty ? 12 : _questions.length,
            ).examDurationMinutes) *
        60;
    final int displayRemainSec = _timedTransitionMode
        ? _remainingSeconds
        : (totalBudgetSec - burnSec).clamp(0, totalBudgetSec);
    final double timeLeftPct = totalBudgetSec > 0
        ? (displayRemainSec / totalBudgetSec).clamp(0.0, 1.0)
        : 1.0;
    final int qSec = _now().difference(_questionShownAt).inSeconds.clamp(0, 999);
    final int paceSec =
        (totalBudgetSec ~/ (_questions.isEmpty ? 1 : _questions.length))
            .clamp(45, 600);

    return Container(
      key: const ValueKey<String>('diagnostic-dedicated-arena-hud'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF14362B),
        border: Border(
          bottom: BorderSide(color: Color(0xFFD9822B), width: 2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _showReviewSummary
                      ? 'Kết quả $subjLabel ($_effectiveGrade)'
                      : (_questions.isEmpty
                          ? '$subjLabel · Đang vào phòng đề'
                          : '$subjLabel · Câu ${_currentIndex + 1}/${_questions.length} (Đã làm $_answeredQuestionsCount)'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mc.bodyStrongStyle.copyWith(
                    color: const Color(0xFFFAF6EE),
                    fontSize: 15.5,
                  ),
                ),
              ),
              if (!_showReviewSummary)
                Container(
                  key: const ValueKey<String>('practice-live-burn-timer-pill'),
                  margin: const EdgeInsets.only(right: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0x3334D399),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFF6EE7B7)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.local_fire_department_outlined,
                        size: 14,
                        color: Color(0xFFF4B95F),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        _formatCountdownMmSs(burnSec),
                        style: mc.captionStyle.copyWith(
                          color: const Color(0xFFFAF6EE),
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              if (!_showReviewSummary && _questions.length > 1)
                TextButton(
                  key: const ValueKey<String>('arena-toggle-palette-btn'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFFAF6EE),
                    backgroundColor: const Color(0x26FFFFFF),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    minimumSize: const Size(0, 32),
                  ),
                  onPressed: () {
                    setState(() => _showArenaPalette = !_showArenaPalette);
                  },
                  child: Text(
                    _showArenaPalette ? 'Đóng bảng' : 'Bảng câu',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (!_showReviewSummary && _questions.isNotEmpty) ...<Widget>[
                const SizedBox(width: 4),
                TextButton(
                  key: const ValueKey<String>('arena-submit-now-btn'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF14362B),
                    backgroundColor: const Color(0xFFF4B95F),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    minimumSize: const Size(0, 32),
                  ),
                  onPressed: _finishExamToSummary,
                  child: const Text(
                    'Nộp bài',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
              IconButton(
                key: const ValueKey<String>('diagnostic-close-btn'),
                tooltip: 'Rời phòng',
                visualDensity: VisualDensity.compact,
                color: const Color(0xFFFAF6EE),
                onPressed: () {
                  unawaited(_creditVerifiedFocusMinutesIfEarned());
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          if (!_showReviewSummary && _questions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                Expanded(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0x1CFFFFFF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${_timedTransitionMode ? "Giờ thi" : "Nhịp đề"} ${_formatCountdownMmSs(displayRemainSec)} · Câu ${qSec}s/${paceSec}s',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFFAF6EE),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: timeLeftPct,
                            minHeight: 5,
                            backgroundColor: const Color(0x2EFFFFFF),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              timeLeftPct <= 0.15
                                  ? const Color(0xFFEF4444)
                                  : (timeLeftPct <= 0.35
                                      ? const Color(0xFFF4B95F)
                                      : const Color(0xFF34D399)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0x1CFFFFFF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Đốt thật ${_formatCountdownMmSs(burnSec)} · Mốc +15 Xu (${(burnPct * 100).round()}%)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFA7F3D0),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: burnPct,
                            minHeight: 5,
                            backgroundColor: const Color(0x2EFFFFFF),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFFF4B95F),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (_showArenaPalette && !_showReviewSummary) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: List<Widget>.generate(_questions.length, (int i) {
                final bool active = i == _currentIndex;
                final bool done = _sessionEvaluations[i] != null ||
                    _awaitingServerGrade[i] ||
                    _questionElapsedMs[i] != null;
                final bool flagged =
                    _flaggedQuestionIds.contains(_questions[i].id);
                return InkWell(
                  onTap: () => _jumpToQuestionIndex(i),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: active
                          ? const Color(0xFFF4B95F)
                          : (done
                              ? const Color(0x4D34D399)
                              : const Color(0x1FFFFFFF)),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: flagged
                            ? const Color(0xFFF4B95F)
                            : const Color(0x52FFFFFF),
                      ),
                    ),
                    child: Text(
                      '${i + 1}${done ? " ✓" : ""}${flagged ? " ★" : ""}',
                      style: TextStyle(
                        color: active
                            ? const Color(0xFF14362B)
                            : const Color(0xFFFAF6EE),
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDedicatedArenaBottomBar(
    MindClockTheme mc,
    DiagnosticQuestion currentQ,
  ) {
    final bool flagged = _flaggedQuestionIds.contains(currentQ.id);
    return Container(
      padding: EdgeInsets.fromLTRB(mc.space16, 8, mc.space16, 10),
      decoration: BoxDecoration(
        color: mc.surface,
        border: Border(top: BorderSide(color: mc.outline)),
      ),
      child: Row(
        children: <Widget>[
          OutlinedButton(
            onPressed: _currentIndex > 0
                ? () => _jumpToQuestionIndex(_currentIndex - 1)
                : null,
            child: const Text('Câu trước'),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () {
              setState(() {
                if (flagged) {
                  _flaggedQuestionIds.remove(currentQ.id);
                } else {
                  _flaggedQuestionIds.add(currentQ.id);
                }
              });
            },
            child: Text(flagged ? 'Bỏ dấu' : 'Đánh dấu'),
          ),
          const Spacer(),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: mc.primary,
              foregroundColor: mc.onPrimary,
            ),
            onPressed: _currentIndex + 1 < _questions.length
                ? () => _jumpToQuestionIndex(_currentIndex + 1)
                : _finishExamToSummary,
            child: Text(
              _currentIndex + 1 < _questions.length
                  ? 'Câu tiếp'
                  : 'Nộp bài',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostExamReviewScreen(MindClockTheme mc) {
    double earnedPts = 0.0;
    double maxPts = 0.0;
    int wrongCount = 0;
    for (int i = 0; i < _questions.length; i++) {
      final DiagnosticEvaluation? ev = _sessionEvaluations[i];
      if (ev != null) {
        earnedPts += ev.scorePoints;
        maxPts += ev.maxPoints;
        if (!ev.isCorrect) wrongCount += 1;
      } else {
        maxPts += 0.25;
        wrongCount += 1;
      }
    }
    if (_remoteEarnedPoints != null) earnedPts = _remoteEarnedPoints!;
    if (_remoteMaxPoints != null) maxPts = _remoteMaxPoints!;
    final int displayCorrect = _remoteCorrectCount ?? _sessionCorrectCount;
    final double tenScale = _remoteScaledTenScore ??
        (maxPts > 0 ? (earnedPts / maxPts) * 10.0 : 0.0);
    final EffectivenessDelta delta = _computeLocalEffectivenessDelta();
    final AntiGuessingAudit audit = _computeLocalAntiGuessingAudit();

    return SingleChildScrollView(
      key: const ValueKey<String>('diagnostic-post-exam-review-screen'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (_gradingOnlineBusy) ...<Widget>[
            Container(
              key: const ValueKey<String>('diagnostic-server-grading-banner'),
              width: double.infinity,
              margin: EdgeInsets.only(bottom: mc.space12),
              padding: EdgeInsets.all(mc.space12),
              decoration: BoxDecoration(
                color: mc.primarySoft,
                borderRadius: BorderRadius.circular(mc.radiusControl),
                border: Border.all(color: mc.primary),
              ),
              child: Text(
                'Đang chấm bài và tổng hợp mức tiến bộ...',
                style: mc.bodyStrongStyle.copyWith(fontSize: 14.5),
              ),
            ),
          ],
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(mc.space16),
            decoration: BoxDecoration(
              color: wrongCount == 0 ? mc.primarySoft : mc.sunriseSoft,
              borderRadius: BorderRadius.circular(mc.radiusPaper),
              border: Border.all(
                color: wrongCount == 0 ? mc.primary : mc.sunrise,
                width: 1.6,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'KẾT QUẢ BÀI LÀM: ${tenScale.toStringAsFixed(1).replaceAll(".", ",")} / 10 điểm quy đổi',
                  style: mc.sectionTitleStyle.copyWith(
                    fontSize: 19,
                    color: mc.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Đúng trọn vẹn $displayCorrect/${_questions.length} câu (${earnedPts.toStringAsFixed(2).replaceAll(".", ",")} / ${maxPts.toStringAsFixed(2).replaceAll(".", ",")} điểm thành phần) · '
                  '${wrongCount == 0 ? "Không có lỗi sai tồn đọng!" : "Có $wrongCount câu cần xem kỹ bên dưới."}',
                  style: mc.bodyStrongStyle.copyWith(fontSize: 15, height: 1.4),
                ),
                if (_creditedFocusMinutesSoFar > 0) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    'Đã đốt +$_creditedFocusMinutesSoFar phút học thật vào Hồ sơ',
                    key: const ValueKey<String>('exam-review-burned-minutes'),
                    style: mc.captionStyle.copyWith(
                      color: mc.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: mc.space12),
          _buildRaceLeaderboardCard(mc, tenScale),
          SizedBox(height: mc.space12),
          _buildEffectivenessDeltaCard(mc, delta, audit),
          SizedBox(height: mc.space12),
          for (int i = 0; i < _questions.length; i++)
            _buildQuestionSolutionReviewCard(
              mc,
              index: i,
              question: _questions[i],
              eval: _sessionEvaluations[i],
            ),
          SizedBox(height: mc.space8),
          if (wrongCount > 0) ...<Widget>[
            MindClockButton(
              key: const ValueKey<String>('exam-review-retry-wrong-btn'),
              label: 'Làm lại câu sai',
              icon: MindClockIconKind.check,
              onPressed: _retryWrongQuestionsOnly,
            ),
            SizedBox(height: mc.space8),
          ],
          MindClockButton(
            key: const ValueKey<String>('exam-review-finish-close-btn'),
            label: 'Đóng bảng chữa',
            variant: wrongCount > 0
                ? MindClockButtonVariant.secondary
                : MindClockButtonVariant.primary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionSolutionReviewCard(
    MindClockTheme mc, {
    required int index,
    required DiagnosticQuestion question,
    required DiagnosticEvaluation? eval,
  }) {
    final bool ok = eval?.isCorrect ?? false;
    return Container(
      key: ValueKey<String>('exam-review-card-$index'),
      width: double.infinity,
      margin: EdgeInsets.only(bottom: mc.space12),
      padding: EdgeInsets.all(mc.space16),
      decoration: BoxDecoration(
        color: mc.surface,
        borderRadius: BorderRadius.circular(mc.radiusPaper),
        border: Border.all(
          color: ok ? mc.primary : mc.error,
          width: 1.6,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'CÂU ${index + 1} (${question.cleanPartHeaderVi}) — ${ok ? "ĐÚNG" : "SAI · CẦN SỬA CÁCH LÀM"}',
            style: mc.bodyStrongStyle.copyWith(
              fontSize: 16,
              color: ok ? mc.primary : mc.error,
            ),
          ),
          const SizedBox(height: 6),
          MathFormulaText(
            question.prompt,
            style: mc.bodyStrongStyle.copyWith(fontSize: 16.5, height: 1.4),
          ),
          SizedBox(height: mc.space8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: ok ? mc.primarySoft : mc.sunriseSoft,
              borderRadius: BorderRadius.circular(mc.radiusControl),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                MathFormulaText(
                  '• Bài làm của bạn: ${eval?.chosenOptionText ?? "(Chưa trả lời)"}',
                  style: mc.bodyStrongStyle.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 2),
                MathFormulaText(
                  '• Đáp án chuẩn: ${eval?.correctOptionText ?? question.correctOptionText} (${eval?.scoreLabelVi ?? ""})',
                  style: mc.bodyStrongStyle.copyWith(
                    fontSize: 15,
                    color: mc.primary,
                  ),
                ),
              ],
            ),
          ),
          if (!ok && (eval?.misconceptionVi.isNotEmpty ?? false)) ...<Widget>[
            SizedBox(height: mc.space8),
            Text(
              'Điểm cần sửa:',
              style: mc.bodyStrongStyle.copyWith(
                fontSize: 15,
                color: mc.error,
              ),
            ),
            const SizedBox(height: 2),
            MathFormulaText(
              _formatReadableSteps(eval!.misconceptionVi),
              style: mc.bodyStyle.copyWith(fontSize: 15, height: 1.45),
            ),
          ],
          SizedBox(height: mc.space8),
          Text(
            'Các bước giải ngắn gọn:',
            style: mc.bodyStrongStyle.copyWith(
              fontSize: 15,
              color: mc.primary,
            ),
          ),
          const SizedBox(height: 3),
          MathFormulaText(
            _formatReadableSteps(
              (eval?.stepByStepFixVi.isNotEmpty ?? false)
                  ? eval!.stepByStepFixVi
                  : question.stepByStepFixVi,
            ),
            style: mc.bodyStyle.copyWith(fontSize: 15, height: 1.48),
          ),
          if (question.keyFormulaVi.trim().isNotEmpty) ...<Widget>[
            SizedBox(height: mc.space8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: mc.paper,
                borderRadius: BorderRadius.circular(mc.radiusControl),
                border: Border.all(color: mc.outline),
              ),
              child: MathFormulaText(
                'Công thức chốt: ${question.keyFormulaVi}',
                style: mc.bodyStrongStyle.copyWith(fontSize: 14.5),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOptionTile(
    MindClockTheme mc,
    DiagnosticQuestion q,
    int idx,
  ) {
    final bool isSelected = _chosenOptionIndex == idx;
    final bool hasEvaluated = _evaluation != null;
    final bool isPendingServer = _awaitingServerGrade[_currentIndex];
    final bool isRightOption = idx == q.correctIndex;

    Color bg = mc.surface;
    Color border = mc.outline;
    if (hasEvaluated) {
      if (isRightOption) {
        bg = mc.primarySoft;
        border = mc.primary;
      } else if (isSelected) {
        bg = mc.sunriseSoft;
        border = mc.error;
      }
    } else if (isPendingServer && isSelected) {
      bg = mc.primarySoft;
      border = mc.primary;
    }

    Color badgeBg = mc.paper;
    Color badgeFg = mc.ink;
    if (hasEvaluated) {
      if (isRightOption) {
        badgeBg = mc.primary;
        badgeFg = mc.onPrimary;
      } else if (isSelected) {
        badgeBg = mc.error;
        badgeFg = mc.surface;
      }
    } else if (isSelected) {
      badgeBg = mc.primary;
      badgeFg = mc.onPrimary;
    }

    return InkWell(
      key: ValueKey<String>('diagnostic-option-$idx'),
      borderRadius: BorderRadius.circular(mc.radiusControl),
      onTap: () => _selectOption(idx),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(mc.radiusControl),
          border: Border.all(
            color: border,
            width: isSelected || (hasEvaluated && isRightOption) ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
                border: Border.all(color: border),
              ),
              child: Text(
                const <String>['A', 'B', 'C', 'D'][idx],
                style: mc.bodyStrongStyle.copyWith(
                  fontSize: 14.5,
                  color: badgeFg,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MathFormulaText(
                q.options[idx],
                style: mc.bodyStrongStyle.copyWith(fontSize: 16.5, height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPart2TrueFalseSection(
    MindClockTheme mc,
    DiagnosticQuestion q,
  ) {
    final bool allSelected = _tfChoices.every((bool? c) => c != null);
    final bool hasEval = !_timedTransitionMode && _evaluation != null;
    final bool locked =
        !_timedTransitionMode && (hasEval || _awaitingServerGrade[_currentIndex]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Chọn ĐÚNG hoặc SAI cho cả 4 ý a, b, c, d:',
          style: mc.bodyStrongStyle.copyWith(fontSize: 15, color: mc.primary),
        ),
        SizedBox(height: mc.space8),
        for (int i = 0; i < q.statements.length; i++)
          Container(
            key: ValueKey<String>('diagnostic-tf-row-$i'),
            margin: EdgeInsets.only(bottom: mc.space8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: mc.surface,
              borderRadius: BorderRadius.circular(mc.radiusControl),
              border: Border.all(
                color: hasEval
                    ? ((_tfChoices[i] == q.statements[i].isTrue)
                        ? mc.primary
                        : mc.error)
                    : mc.outline,
                width: hasEval ? 1.8 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                MathFormulaText(
                  '${q.statements[i].key}) ${q.statements[i].textVi}',
                  style:
                      mc.bodyStrongStyle.copyWith(fontSize: 16.5, height: 1.38),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: ChoiceChip(
                        key: ValueKey<String>('diagnostic-tf-true-$i'),
                        label: const SizedBox(
                          width: double.infinity,
                          child: Text(
                            'ĐÚNG',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                            ),
                          ),
                        ),
                        selected: _tfChoices[i] == true,
                        selectedColor: mc.primarySoft,
                        onSelected: locked
                            ? null
                            : (_) {
                                setState(() {
                                  _tfChoices[i] = true;
                                  _draftTrueFalseByIndex[_currentIndex] =
                                      List<bool?>.from(_tfChoices);
                                });
                              },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ChoiceChip(
                        key: ValueKey<String>('diagnostic-tf-false-$i'),
                        label: const SizedBox(
                          width: double.infinity,
                          child: Text(
                            'SAI',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                            ),
                          ),
                        ),
                        selected: _tfChoices[i] == false,
                        selectedColor: mc.sunriseSoft,
                        onSelected: locked
                            ? null
                            : (_) {
                                setState(() {
                                  _tfChoices[i] = false;
                                  _draftTrueFalseByIndex[_currentIndex] =
                                      List<bool?>.from(_tfChoices);
                                });
                              },
                      ),
                    ),
                  ],
                ),
                if (hasEval) ...<Widget>[
                  const SizedBox(height: 8),
                  Container(
                    key: ValueKey<String>('diagnostic-tf-inline-exp-$i'),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: (_tfChoices[i] == q.statements[i].isTrue)
                          ? mc.primarySoft
                          : mc.sunriseSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: MathFormulaText(
                      (_tfChoices[i] == q.statements[i].isTrue)
                          ? '✓ Đúng${q.statements[i].explanationVi.trim().isNotEmpty ? ' — ${q.statements[i].explanationVi.trim()}' : ''}'
                          : '✕ Bạn chọn ${_tfChoices[i] == true ? 'ĐÚNG' : 'SAI'} · Đáp án đúng: ${q.statements[i].isTrue ? 'ĐÚNG' : 'SAI'}${q.statements[i].explanationVi.trim().isNotEmpty ? ' — ${q.statements[i].explanationVi.trim()}' : ''}',
                      style: mc.captionStyle.copyWith(
                        color: (_tfChoices[i] == q.statements[i].isTrue)
                            ? mc.primary
                            : mc.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        if (!locked)
          MindClockButton(
            key: const ValueKey<String>('diagnostic-submit-tf-btn'),
            label: allSelected
                ? (_timedTransitionMode ? 'Lưu đáp án câu' : 'Chấm câu này')
                : 'Chọn đủ 4 ý',
            icon: MindClockIconKind.check,
            onPressed: allSelected ? _submitTrueFalse4 : null,
          ),
      ],
    );
  }

  Widget _buildPart3ShortAnswerSection(
    MindClockTheme mc,
    DiagnosticQuestion q,
  ) {
    final bool locked = !_timedTransitionMode &&
        (_evaluation != null || _awaitingServerGrade[_currentIndex]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        MathFormulaText(
          q.shortAnswerUnitHintVi.isNotEmpty
              ? q.shortAnswerUnitHintVi
              : 'Tự tính toán và điền đáp số (chữ số, dấu - và dấu ,):',
          style: mc.bodyStrongStyle.copyWith(fontSize: 15, color: mc.primary),
        ),
        SizedBox(height: mc.space8),
        TextField(
          key: const ValueKey<String>('diagnostic-short-input'),
          controller: _shortAnswerCtrl,
          enabled: !locked,
          maxLength: 6,
          keyboardType: const TextInputType.numberWithOptions(
            signed: true,
            decimal: true,
          ),
          style: mc.sectionTitleStyle.copyWith(fontSize: 22),
          onChanged: (String v) => setState(() {
            _draftShortAnswerByIndex[_currentIndex] = v;
          }),
          onSubmitted: (_) => _submitShortAnswer(),
          decoration: InputDecoration(
            hintText: 'Nhập đáp số (VD: 18 · 2,7 · -4,5)',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(mc.radiusControl),
            ),
          ),
        ),
        SizedBox(height: mc.space8),
        if (!locked) ...<Widget>[
          Wrap(
            spacing: 8,
            children: <Widget>[
              for (final String sym in const <String>['-', ','])
                ActionChip(
                  label: Text(
                    'Chèn "$sym"',
                    style: mc.chipLabelStyle.copyWith(fontSize: 14),
                  ),
                  onPressed: () {
                    if (_shortAnswerCtrl.text.length >= 4) return;
                    setState(() {
                      _shortAnswerCtrl.text = '${_shortAnswerCtrl.text}$sym';
                      _shortAnswerCtrl.selection = TextSelection.fromPosition(
                        TextPosition(offset: _shortAnswerCtrl.text.length),
                      );
                    });
                  },
                ),
            ],
          ),
          SizedBox(height: mc.space8),
          MindClockButton(
            key: const ValueKey<String>('diagnostic-submit-short-btn'),
            label: _timedTransitionMode ? 'Lưu đáp số' : 'Chấm câu này',
            icon: MindClockIconKind.check,
            onPressed: _shortAnswerCtrl.text.trim().isNotEmpty
                ? _submitShortAnswer
                : null,
          ),
          SizedBox(height: mc.space8),
          MindClockButton(
            key: const ValueKey<String>('diagnostic-short-photo-vision-btn'),
            label: _visionGradingBusy ? 'Đang đọc ảnh...' : 'Chụp bài làm',
            icon: MindClockIconKind.edit,
            variant: MindClockButtonVariant.secondary,
            onPressed: _visionGradingBusy
                ? null
                : _captureAndGradeHandwrittenShortAnswer,
          ),
          if (_visionStatusMessageVi != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _visionStatusMessageVi!,
              key: const ValueKey<String>('diagnostic-vision-status-text'),
              style: mc.bodyStyle.copyWith(fontSize: 13.5, color: mc.inkMuted),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildDiagnosticFeedbackCard(
    MindClockTheme mc,
    DiagnosticEvaluation eval,
  ) {
    return Container(
      key: ValueKey<String>(
        eval.isCorrect ? 'diagnostic-correct-card' : 'diagnostic-error-card',
      ),
      width: double.infinity,
      padding: EdgeInsets.all(mc.space16),
      decoration: BoxDecoration(
        color: eval.isCorrect ? mc.primarySoft : mc.sunriseSoft,
        borderRadius: BorderRadius.circular(mc.radiusPaper),
        border: Border.all(
          color: eval.isCorrect ? mc.primary : mc.sunrise,
          width: 1.6,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            eval.isCorrect
                ? (_lastBonusCoins > 0
                    ? 'Đã sửa xong lỗi sai! (+$_lastBonusCoins Xu)'
                    : 'Chính xác!')
                : 'Chỗ nhầm cần lưu ý:',
            style: mc.sectionTitleStyle.copyWith(
              fontSize: 17,
              color: eval.isCorrect ? mc.primary : mc.ink,
            ),
          ),
          if (eval.scoreLabelVi.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            MathFormulaText(
              '${eval.scoreLabelVi} · Đáp án: ${eval.correctOptionText}',
              style: mc.bodyStrongStyle.copyWith(
                fontSize: 14.5,
                color: mc.primary,
              ),
            ),
          ],
          SizedBox(height: mc.space8),
          MathFormulaText(
            eval.misconceptionVi,
            style: mc.bodyStrongStyle.copyWith(fontSize: 15, height: 1.45),
          ),
          SizedBox(height: mc.space8),
          Text(
            'Cách giải:',
            style: mc.bodyStrongStyle.copyWith(
              fontSize: 14.5,
              color: mc.primary,
            ),
          ),
          const SizedBox(height: 3),
          MathFormulaText(
            _formatReadableSteps(eval.stepByStepFixVi),
            style: mc.bodyStyle.copyWith(fontSize: 14.5, height: 1.5),
          ),
          if (eval.howToFixApproachVi.isNotEmpty) ...<Widget>[
            SizedBox(height: mc.space8),
            MathFormulaText(
              'Lưu ý: ${eval.howToFixApproachVi}',
              style: mc.bodyStrongStyle.copyWith(fontSize: 14, height: 1.4),
            ),
          ],
          if (eval.keyFormulaVi.trim().isNotEmpty) ...<Widget>[
            SizedBox(height: mc.space8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: mc.surface,
                borderRadius: BorderRadius.circular(mc.radiusControl),
                border: Border.all(color: mc.outline),
              ),
              child: MathFormulaText(
                'Công thức: ${eval.keyFormulaVi}',
                style: mc.bodyStrongStyle.copyWith(fontSize: 14.5),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSubjectProfileAndTransitionBanner(MindClockTheme mc) {
    final int shortDur = _transitionMeta?.examDurationMinutes ??
        DiagnosticQuestionBank.computeQd764ExamDuration(
          _selectedSubject,
          questionCount: _questions.length,
        ).examDurationMinutes;

    return Container(
      key: const ValueKey<String>('diagnostic-subject-profile-banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: mc.surface,
        borderRadius: BorderRadius.circular(mc.radiusControl),
        border:
            Border.all(color: _timedTransitionMode ? mc.primary : mc.outline),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          ChoiceChip(
            key: const ValueKey<String>('exam-scale-chip-3'),
            visualDensity: VisualDensity.compact,
            selected: _targetQuestionCount <= 4,
            selectedColor: mc.primarySoft,
            label: Text(
              '3 câu',
              style: mc.chipLabelStyle.copyWith(fontSize: 12.5),
            ),
            onSelected: (_) => _selectTargetQuestionCount(3),
          ),
          ChoiceChip(
            key: const ValueKey<String>('exam-scale-chip-12'),
            visualDensity: VisualDensity.compact,
            selected: _targetQuestionCount >= 10 && _targetQuestionCount <= 14,
            selectedColor: mc.primarySoft,
            label: Text(
              '12 câu',
              style: mc.chipLabelStyle.copyWith(fontSize: 12.5),
            ),
            onSelected: (_) => _selectTargetQuestionCount(12),
          ),
          ChoiceChip(
            key: const ValueKey<String>('exam-scale-chip-22'),
            visualDensity: VisualDensity.compact,
            selected: _targetQuestionCount >= 18,
            selectedColor: mc.primarySoft,
            label: Text(
              '22 câu',
              style: mc.chipLabelStyle.copyWith(fontSize: 12.5),
            ),
            onSelected: (_) => _selectTargetQuestionCount(22),
          ),
          ChoiceChip(
            key: const ValueKey<String>('practice-timed-transition-btn'),
            visualDensity: VisualDensity.compact,
            selected: _timedTransitionMode,
            selectedColor: mc.primarySoft,
            label: Text(
              _timedTransitionMode
                  ? 'Bấm giờ (${shortDur}p)'
                  : 'Thi bấm giờ (${shortDur}p)',
              style: mc.chipLabelStyle.copyWith(fontSize: 12.5),
            ),
            onSelected: (_) => _toggleTimedTransitionMode(),
          ),
          if (_timedTransitionMode)
            Container(
              key: const ValueKey<String>('practice-exam-timer-pill'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: mc.sunriseSoft,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: mc.sunrise),
              ),
              child: Text(
                'Còn ${_formatCountdownMmSs(_remainingSeconds)}',
                style: mc.bodyStrongStyle.copyWith(
                  fontSize: 13,
                  color: mc.ink,
                ),
              ),
            ),
          if (_subjectProfile.strengths.isNotEmpty ||
              _subjectProfile.errors.isNotEmpty)
            Text(
              'Ưu điểm: ${_subjectProfile.strengths.length} · Lỗi cần vá: ${_subjectProfile.errors.length}',
              style: mc.captionStyle.copyWith(
                fontSize: 12,
                color: mc.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAutoExamReadingGuardBanner(MindClockTheme mc) {
    final int elapsedMs =
        _now().difference(_questionShownAt).inMilliseconds.clamp(0, 10000);
    final int remainMs =
        (DiagnosticQuestionBank.fastGuessThresholdMs - elapsedMs).clamp(0, 2500);
    final int remainSec = ((remainMs + 999) ~/ 1000).clamp(1, 3);
    return Container(
      key: const ValueKey<String>('diagnostic-auto-anticheat-guard'),
      width: double.infinity,
      padding: EdgeInsets.all(mc.space12),
      decoration: BoxDecoration(
        color: mc.primarySoft,
        borderRadius: BorderRadius.circular(mc.radiusControl),
        border: Border.all(color: mc.primary, width: 1.2),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.shield_outlined, size: 18, color: mc.primary),
          SizedBox(width: mc.space8),
          Expanded(
            child: Text(
              'Phòng thi chuẩn: Đọc kỹ đề thêm $remainSec giây rồi chọn đáp án.',
              style: mc.bodyStrongStyle.copyWith(
                fontSize: 13.5,
                color: mc.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveSpeedAndScoreRaceBar(MindClockTheme mc) {
    int answeredCount = 0;
    int totalDoneMs = 0;
    double earnedPts = 0.0;
    for (int i = 0; i < _questions.length; i++) {
      final int? ms = _questionElapsedMs[i];
      if (ms != null) {
        answeredCount += 1;
        totalDoneMs += ms;
      }
      final DiagnosticEvaluation? ev = _sessionEvaluations[i];
      if (ev != null) {
        earnedPts += ev.scorePoints;
      }
    }
    final int currentRunningSec =
        (_now().difference(_examStartedAt).inSeconds).clamp(0, 7200);
    final int avgSec = answeredCount > 0
        ? ((totalDoneMs / answeredCount) / 1000).round().clamp(1, 999)
        : currentRunningSec;
    return Container(
      key: const ValueKey<String>('diagnostic-race-pacing-bar'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: mc.paper,
        borderRadius: BorderRadius.circular(mc.radiusControl),
        border: Border.all(color: mc.outline),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 2,
        alignment: WrapAlignment.spaceBetween,
        children: <Widget>[
          Text(
            'Đúng $_sessionCorrectCount/${_questions.length} · ${earnedPts.toStringAsFixed(2).replaceAll(".", ",")}đ · ${avgSec}s/câu',
            style: mc.captionStyle.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: mc.ink,
            ),
          ),
          if (_creditedFocusMinutesSoFar > 0)
            Text(
              '+$_creditedFocusMinutesSoFar phút học thật',
              style: mc.captionStyle.copyWith(
                fontSize: 12.5,
                color: mc.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRaceLeaderboardCard(MindClockTheme mc, double userTenScale) {
    int answeredCount = 0;
    int totalMs = 0;
    for (final int? ms in _questionElapsedMs) {
      if (ms != null) {
        answeredCount += 1;
        totalMs += ms;
      }
    }
    final int fallbackElapsedSec =
        (_now().difference(_examStartedAt).inSeconds).clamp(6, 7200);
    final int userAvgSec = answeredCount > 0
        ? ((totalMs / answeredCount) / 1000).round().clamp(3, 600)
        : (fallbackElapsedSec ~/ (_questions.isEmpty ? 1 : _questions.length))
            .clamp(3, 600);
    final String myName =
        widget.workspaceViewModel.profile.alias.trim().isNotEmpty
            ? widget.workspaceViewModel.profile.alias.trim()
            : 'Bạn ($_effectiveGrade)';
    final LearningProgressLedger ledger =
        widget.workspaceViewModel.learningLedger;
    final realWeeklyEntries =
        widget.personalViewModel?.weeklyLeaderboard?.entries ?? const [];

    return Container(
      key: const ValueKey<String>('diagnostic-race-leaderboard-card'),
      width: double.infinity,
      padding: EdgeInsets.all(mc.space12),
      decoration: BoxDecoration(
        color: mc.surface,
        borderRadius: BorderRadius.circular(mc.radiusControl),
        border: Border.all(color: mc.primary, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'TỐC ĐỘ & KẾT QUẢ LƯỢT NÀY',
            style: mc.bodyStrongStyle.copyWith(
              color: mc.primary,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: mc.primarySoft,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: mc.primary),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    myName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: mc.bodyStrongStyle.copyWith(
                      fontSize: 13.5,
                      color: mc.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${userTenScale.toStringAsFixed(1).replaceAll(".", ",")}đ · ${userAvgSec}s/câu',
                  style: mc.captionStyle.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: mc.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tích lũy của bạn: Đã giải ${ledger.totalPracticed} câu · Chính xác ${ledger.accuracyPercent}%',
            style: mc.captionStyle.copyWith(fontSize: 13),
          ),
          if (realWeeklyEntries.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'Bảng tuần thật (${realWeeklyEntries.length} học sinh)',
              style: mc.captionStyle.copyWith(
                fontWeight: FontWeight.w700,
                color: mc.primary,
              ),
            ),
            const SizedBox(height: 4),
            for (int i = 0;
                i < realWeeklyEntries.length && i < 5;
                i++)
              Container(
                margin: const EdgeInsets.only(bottom: 4),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: realWeeklyEntries[i].isCurrentUser
                      ? mc.primarySoft
                      : mc.paper,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: realWeeklyEntries[i].isCurrentUser
                        ? mc.primary
                        : mc.outline,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Text(
                      '#${realWeeklyEntries[i].rank}',
                      style: mc.bodyStrongStyle.copyWith(fontSize: 13),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        realWeeklyEntries[i].alias,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: mc.bodyStrongStyle.copyWith(fontSize: 13),
                      ),
                    ),
                    Text(
                      '${realWeeklyEntries[i].weeklyScore}đ · ${realWeeklyEntries[i].accuracyPct}% đúng',
                      style: mc.captionStyle.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildEffectivenessDeltaCard(
    MindClockTheme mc,
    EffectivenessDelta delta,
    AntiGuessingAudit audit,
  ) {
    final String deltaSign = delta.masteryDelta >= 0 ? '+' : '';
    final String bandSign = delta.scoreBandDelta >= 0 ? '+' : '';
    return Container(
      key: const ValueKey<String>('diagnostic-effectiveness-delta-card'),
      width: double.infinity,
      padding: EdgeInsets.all(mc.space12),
      decoration: BoxDecoration(
        color: mc.paper,
        borderRadius: BorderRadius.circular(mc.radiusControl),
        border: Border.all(color: mc.primary, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'MỨC TIẾN BỘ SAU BÀI LÀM (${DiagnosticQuestionBank.subjectLabelOf(delta.subjectCode)})',
            style: mc.bodyStrongStyle.copyWith(
              color: mc.primary,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Độ vững kiến thức: ${delta.preMastery}% → ${delta.postMastery}% ($deltaSign${delta.masteryDelta}%) · '
            'Dự báo điểm thi: $bandSign${delta.scoreBandDelta.toStringAsFixed(2).replaceAll(".", ",")}đ',
            style: mc.bodyStrongStyle.copyWith(fontSize: 14),
          ),
          if (delta.resolvedErrors.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Lỗi đã sửa thành công: ${delta.resolvedErrors.join(", ")}',
              style: mc.captionStyle.copyWith(color: mc.primary),
            ),
          ],
          if (delta.reinforcedStrengths.isNotEmpty) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              'Ưu điểm tiếp tục củng cố: ${delta.reinforcedStrengths.join(", ")}',
              style: mc.captionStyle,
            ),
          ],
          const SizedBox(height: 4),
          Text(
            'Nhịp làm bài: ${audit.trustStatus == "verified" ? "Tự nhiên" : "Có chọn nhanh"} · ${DiagnosticQuestion.cleanStudentUiText(audit.noteVi)}',
            style: mc.captionStyle,
          ),
          if (delta.nextTransitionFocus.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Bước tiếp theo đề xuất: ${DiagnosticQuestion.cleanStudentUiText(delta.nextTransitionFocus)}',
              style: mc.captionStyle.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}
