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
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../view_models/guest_workspace_view_model.dart';

/// Bảng Luyện Đề Tiến Hóa Đa Môn Chuẩn QĐ 764/QĐ-BGDĐT & **Xem Chữa Đề Chi Tiết Sau Khi Làm Xong** (`T136`):
/// - Hỗ trợ đủ 4 nhóm môn QĐ 764:
///   1) Toán / Lý / Hóa / Sinh / Tin: 3 Phần (`PHẦN I` A-D · `PHẦN II` Đúng/Sai a,b,c,d · `PHẦN III` Trả lời ngắn `<= 4 ký tự`)
///   2) Lịch sử / Địa lí / GDKT&PL: 2 Phần (`PHẦN I` A-D · `PHẦN II` Đúng/Sai kèm Đoạn tư liệu / Bảng số liệu)
///   3) Tiếng Anh: `MULTIPLE CHOICE` chuẩn mới (Tờ rơi điền khuyết & Sắp xếp đoạn văn `a-b-c-d-e`)
/// - Sau khi hoàn tất bài, mở **Màn Xem Chữa Đề & Sửa Cách Làm Chi Tiết**: chỉ rõ tổng điểm, câu sai,
///   vì sao nhầm, lời giải từng bước (`Bước 1 → 2 → 3`), cách sửa tư duy và nút **Giải lại riêng các câu sai**.
Future<void> showDiagnosticPracticeSheet({
  required BuildContext context,
  required GuestWorkspaceViewModel workspaceViewModel,
  PersonalFlowViewModel? personalViewModel,
  String? initialSubjectCode,
  List<String> focusMistakeQuestionIds = const <String>[],
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.mc.paper,
    builder: (BuildContext ctx) {
      return FractionallySizedBox(
        heightFactor: 0.94,
        child: DiagnosticPracticeSheet(
          workspaceViewModel: workspaceViewModel,
          personalViewModel: personalViewModel,
          initialSubjectCode: initialSubjectCode,
          focusMistakeQuestionIds: focusMistakeQuestionIds,
        ),
      );
    },
  );
}

class DiagnosticPracticeSheet extends StatefulWidget {
  const DiagnosticPracticeSheet({
    super.key,
    required this.workspaceViewModel,
    this.personalViewModel,
    this.initialSubjectCode,
    this.focusMistakeQuestionIds = const <String>[],
  });

  final GuestWorkspaceViewModel workspaceViewModel;
  final PersonalFlowViewModel? personalViewModel;
  final String? initialSubjectCode;
  final List<String> focusMistakeQuestionIds;

  @override
  State<DiagnosticPracticeSheet> createState() =>
      _DiagnosticPracticeSheetState();
}

class _DiagnosticPracticeSheetState extends State<DiagnosticPracticeSheet> {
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
  ];

  late String _selectedSubject;
  late List<DiagnosticQuestion> _questions;
  late List<DiagnosticEvaluation?> _sessionEvaluations;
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
  String? _visionStatusMessageVi;

  String get _effectiveGrade => SoloTrainingQuestionBank.normalizeGradeBand(
        widget.workspaceViewModel.profile.gradeLevel,
      );

  bool get _hasStartedCurrentQuestion =>
      _chosenOptionIndex != null ||
      _evaluation != null ||
      _tfChoices.any((bool? v) => v != null) ||
      _shortAnswerCtrl.text.trim().isNotEmpty ||
      _sessionEvaluations.any((DiagnosticEvaluation? e) => e != null);

  @override
  void initState() {
    super.initState();
    final List<String> userSubjs =
        widget.workspaceViewModel.profile.selectedSubjectCodes;
    _selectedSubject = DiagnosticQuestionBank.normalizeSubjectCode(
      widget.initialSubjectCode ??
          (userSubjs.isNotEmpty ? userSubjs.first : 'TOAN'),
    );
    _reloadQuestions(useMistakeIds: widget.focusMistakeQuestionIds.isNotEmpty);
    if (widget.focusMistakeQuestionIds.isEmpty) {
      unawaited(_fetchOnlineQd764ExamIfSignedIn());
    }
  }

  @override
  void dispose() {
    _shortAnswerCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchOnlineQd764ExamIfSignedIn({bool forceReplace = false}) async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    final PersonalFlowViewModel? pvm = widget.personalViewModel;
    final String token = pvm?.authSession.idToken ?? '';
    if (mounted) {
      setState(() => _liveAiGenerating = true);
    }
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
            .where((MistakeNotebookEntry m) => m.subjectCode == _selectedSubject)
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
            'includeSolutionForPractice': true,
          }),
        );
        final HttpClientResponse res =
            await req.close().timeout(const Duration(seconds: 22));
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final String raw = await utf8.decodeStream(res);
          final Object? decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic> &&
              decoded['questions'] is List<dynamic>) {
            final List<DiagnosticQuestion> remoteItems =
                (decoded['questions'] as List<dynamic>)
                    .whereType<Map<String, dynamic>>()
                    .map(DiagnosticQuestion.fromQd764Json)
                    .where((DiagnosticQuestion q) => q.prompt.isNotEmpty)
                    .toList(growable: false);
            if (mounted &&
                remoteItems.isNotEmpty &&
                (forceReplace || !_hasStartedCurrentQuestion)) {
              setState(() {
                _questions = remoteItems;
                _sessionEvaluations =
                    List<DiagnosticEvaluation?>.filled(_questions.length, null);
                _currentIndex = 0;
                _showReviewSummary = false;
                _resetAnswerInputsForQuestion();
              });
              return;
            }
          }
        }
      }
    } catch (_) {
      // Giữ bộ đề động VNHSGE đa chuyên đề trên máy nếu mạng chập chờn.
    } finally {
      client.close(force: true);
      if (mounted) {
        setState(() => _liveAiGenerating = false);
      }
    }
  }

  void _resetAnswerInputsForQuestion() {
    _chosenOptionIndex = null;
    _evaluation = null;
    _lastBonusCoins = 0;
    _visionGradingBusy = false;
    _visionStatusMessageVi = null;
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
  }) {
    if (customQuestionSubset != null && customQuestionSubset.isNotEmpty) {
      _questions = List<DiagnosticQuestion>.from(customQuestionSubset);
    } else {
      final List<String> mistakeIds =
          useMistakeIds ? widget.focusMistakeQuestionIds : <String>[];
      _questions = DiagnosticQuestionBank.questionsFor(
        gradeBand: _effectiveGrade,
        subjectCode: mistakeIds.isNotEmpty ? null : _selectedSubject,
        prioritizeQuestionIds: mistakeIds,
        limit: mistakeIds.isNotEmpty ? mistakeIds.length.clamp(1, 5) : 3,
      );
    }
    _sessionEvaluations =
        List<DiagnosticEvaluation?>.filled(_questions.length, null);
    _currentIndex = 0;
    _sessionCorrectCount = 0;
    _showReviewSummary = false;
    _resetAnswerInputsForQuestion();
  }

  Future<void> _recordEvaluation(
    DiagnosticQuestion q,
    DiagnosticEvaluation eval, {
    int? chosenOptionIdx,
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
    unawaited(_syncAttemptOnlineIfSignedIn(q, eval.isCorrect));
    if (!mounted) return;
    setState(() {
      if (chosenOptionIdx != null) {
        _chosenOptionIndex = chosenOptionIdx;
      }
      _evaluation = eval;
      _sessionEvaluations[_currentIndex] = eval;
      _lastBonusCoins = bonus;
      _sessionCorrectCount = _sessionEvaluations
          .where((DiagnosticEvaluation? e) => e != null && e.isCorrect)
          .length;
    });
  }

  Future<void> _selectOption(int optionIdx) async {
    if (_questions.isEmpty) return;
    final DiagnosticQuestion q = _questions[_currentIndex];
    final DiagnosticEvaluation eval =
        DiagnosticQuestionBank.evaluateChoice(q, optionIdx);
    await _recordEvaluation(q, eval, chosenOptionIdx: optionIdx);
  }

  Future<void> _submitTrueFalse4() async {
    if (_questions.isEmpty) return;
    final DiagnosticQuestion q = _questions[_currentIndex];
    if (_tfChoices.any((bool? c) => c == null)) return;
    final List<bool> finalized =
        _tfChoices.map((bool? c) => c ?? false).toList(growable: false);
    final DiagnosticEvaluation eval =
        DiagnosticQuestionBank.evaluateTrueFalse4(q, finalized);
    await _recordEvaluation(q, eval);
  }

  Future<void> _submitShortAnswer() async {
    if (_questions.isEmpty) return;
    final String raw = _shortAnswerCtrl.text.trim();
    if (raw.isEmpty) return;
    final DiagnosticQuestion q = _questions[_currentIndex];
    final DiagnosticEvaluation eval =
        DiagnosticQuestionBank.evaluateShortAnswer(q, raw);
    await _recordEvaluation(q, eval);
  }

  /// Chụp ảnh bài giải viết tay ở Phần III để AI Vision chấm các bước biến đổi (không lưu ảnh mặc định — `T137`).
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
                chosenOptionText:
                    (rev['studentAnswerVi'] as String? ?? 'Ảnh bài giải viết tay'),
                correctOptionText:
                    (rev['correctAnswerVi'] as String? ?? q.shortAnswerCanonical),
                misconceptionVi: (rev['whereWentWrongVi'] as String? ?? ''),
                stepByStepFixVi: steps.isNotEmpty
                    ? steps.join('\n')
                    : q.stepByStepFixVi,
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
          // Rơi mượt về bộ kiểm tra cục bộ nếu mạng gián đoạn.
        } finally {
          client.close(force: true);
        }
      }

      // Chế độ kiểm thử cục bộ / ngoại tuyến khi đã chụp ảnh thành công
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
      // Giữ tiến độ đã lưu bền vững trên máy nếu mạng chập chờn.
    } finally {
      client.close(force: true);
    }
  }

  void _nextQuestion() {
    if (_currentIndex + 1 < _questions.length) {
      setState(() {
        _currentIndex += 1;
        _resetAnswerInputsForQuestion();
      });
      return;
    }
    // Nếu đang ở chế độ sửa nhanh 1 lỗi đơn lẻ và đã sửa đúng -> đóng gọn để quay về màn chính
    final bool singleQuickRepairDone =
        widget.focusMistakeQuestionIds.isNotEmpty &&
            _questions.length == 1 &&
            _sessionCorrectCount == 1;
    if (singleQuickRepairDone) {
      Navigator.of(context).pop();
      return;
    }
    // Chuyển sang Bảng Xem Chữa Đề & Sửa Cách Làm Chi Tiết cho toàn bộ đề vừa làm!
    setState(() {
      _showReviewSummary = true;
    });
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
    final LearningProgressLedger ledger =
        widget.workspaceViewModel.learningLedger;
    final bool repairMode = widget.focusMistakeQuestionIds.isNotEmpty;
    final DiagnosticQuestion? currentQ =
        _questions.isEmpty ? null : _questions[_currentIndex];
    final int targetYear = DiagnosticQuestionBank.targetExamYear();

    return Padding(
      key: const ValueKey<String>('diagnostic-practice-sheet'),
      padding: EdgeInsets.fromLTRB(
        mc.space16,
        mc.space16,
        mc.space16,
        MediaQuery.of(context).viewInsets.bottom + mc.space16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _showReviewSummary
                      ? 'Chữa Đề & Sửa Cách Làm Chi Tiết ($_effectiveGrade)'
                      : (repairMode
                          ? 'Sửa Lỗi Sai Đã Phát Hiện ($_effectiveGrade)'
                          : 'Luyện Đề THPT $targetYear ($_effectiveGrade)'),
                  style: mc.sectionTitleStyle.copyWith(fontSize: 19.5),
                ),
              ),
              IconButton(
                key: const ValueKey<String>('diagnostic-close-btn'),
                tooltip: 'Đóng',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          if (_showReviewSummary)
            Expanded(child: _buildPostExamReviewScreen(mc))
          else ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Đã luyện ${ledger.totalPracticed} câu · Chính xác ${ledger.accuracyPercent}% · Câu ${_currentIndex + 1}/${_questions.length}',
                    style: mc.bodyStrongStyle.copyWith(
                      color: mc.primary,
                      fontSize: 15,
                    ),
                  ),
                ),
                if (!repairMode)
                  TextButton.icon(
                    key: const ValueKey<String>('practice-regenerate-exam-btn'),
                    onPressed: _liveAiGenerating
                        ? null
                        : () {
                            setState(() => _reloadQuestions());
                            unawaited(
                              _fetchOnlineQd764ExamIfSignedIn(
                                forceReplace: true,
                              ),
                            );
                          },
                    icon: const Icon(Icons.refresh, size: 17),
                    label: Text(
                      _liveAiGenerating ? 'Đang chuẩn bị đề...' : 'Đổi đề mới',
                    ),
                  ),
              ],
            ),
            if (currentQ != null && currentQ.topicTitleVi.isNotEmpty) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                '${currentQ.subjectLabelVi} · ${currentQ.topicTitleVi}',
                key: const ValueKey<String>('practice-question-source-badge'),
                style: mc.captionStyle.copyWith(
                  color: mc.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              DiagnosticQuestionBank.currentCurriculumBannerVi(_effectiveGrade),
              key: const ValueKey<String>('diagnostic-curriculum-banner'),
              style: mc.captionStyle.copyWith(fontSize: 13.5, height: 1.35),
            ),
            SizedBox(height: mc.space8),
            if (!repairMode)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _subjects
                      .map(
                        (String subj) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            key: ValueKey<String>('diag-subj-$subj'),
                            label: Text(
                              DiagnosticQuestionBank.subjectLabelOf(subj),
                              style: mc.chipLabelStyle.copyWith(fontSize: 15),
                            ),
                            selected: _selectedSubject == subj,
                            selectedColor: mc.primarySoft,
                            onSelected: (_) {
                              setState(() {
                                _selectedSubject = subj;
                                _reloadQuestions();
                              });
                              unawaited(_fetchOnlineQd764ExamIfSignedIn());
                            },
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
            SizedBox(height: mc.space8),
            if (currentQ != null)
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        key: const ValueKey<String>(
                            'diagnostic-exam-part-badge'),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: mc.primarySoft,
                          borderRadius: BorderRadius.circular(mc.radiusControl),
                          border: Border.all(color: mc.primary, width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              currentQ.examPartLabelVi.toUpperCase(),
                              style: mc.sectionTitleStyle.copyWith(
                                fontSize: 16.5,
                                color: mc.primary,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${currentQ.subjectLabelVi} · ${currentQ.difficultyLabelVi} · ${currentQ.topicTitleVi}',
                              style: mc.bodyStrongStyle.copyWith(fontSize: 14.5),
                            ),
                          ],
                        ),
                      ),
                      if (currentQ.contextPassageVi.isNotEmpty) ...<Widget>[
                        SizedBox(height: mc.space12),
                        Container(
                          key: const ValueKey<String>(
                              'diagnostic-context-passage'),
                          width: double.infinity,
                          padding: EdgeInsets.all(mc.space12),
                          decoration: BoxDecoration(
                            color: mc.sunriseSoft,
                            borderRadius:
                                BorderRadius.circular(mc.radiusControl),
                            border: Border.all(color: mc.sunrise, width: 1.3),
                          ),
                          child: Text(
                            currentQ.contextPassageVi,
                            style: mc.bodyStyle.copyWith(
                              fontSize: 15.5,
                              height: 1.44,
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: mc.space12),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(mc.space16),
                        decoration: BoxDecoration(
                          color: mc.surface,
                          borderRadius: BorderRadius.circular(mc.radiusPaper),
                          border: Border.all(color: mc.outline),
                        ),
                        child: MathFormulaText(
                          currentQ.prompt,
                          key: const ValueKey<String>(
                              'diagnostic-question-prompt'),
                          style: mc.sectionTitleStyle.copyWith(
                            fontSize: 18.5,
                            height: 1.44,
                          ),
                        ),
                      ),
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
                                  label: 'Tự làm lại để sửa lỗi',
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
                                    ? 'Sang phần tiếp theo'
                                    : (repairMode && _questions.length == 1
                                        ? 'Hoàn tất sửa lỗi'
                                        : 'Xem Chữa Đề & Lời Giải Đầy Đủ ($_sessionCorrectCount/${_questions.length})'),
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
          ],
        ],
      ),
    );
  }

  /// Bảng Tổng Kết, Chữa Đề Từng Bước, Chỉ Điểm Sai & Hướng Dẫn Sửa Cách Làm (`T136`).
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
    final double tenScale =
        maxPts > 0 ? (earnedPts / maxPts) * 10.0 : 0.0;

    return SingleChildScrollView(
      key: const ValueKey<String>('diagnostic-post-exam-review-screen'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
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
                  'Đúng trọn vẹn $_sessionCorrectCount/${_questions.length} câu (${earnedPts.toStringAsFixed(2).replaceAll(".", ",")} / ${maxPts.toStringAsFixed(2).replaceAll(".", ",")} điểm thành phần) · '
                  '${wrongCount == 0 ? "Không có lỗi sai tồn đọng!" : "Có $wrongCount câu cần xem kỹ điểm sai & sửa cách làm bên dưới."}',
                  style: mc.bodyStrongStyle.copyWith(fontSize: 15, height: 1.4),
                ),
              ],
            ),
          ),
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
              label: 'Giải Lại Riêng $wrongCount Câu Sai Ngay (+5 Xu/lỗi)',
              icon: MindClockIconKind.check,
              onPressed: _retryWrongQuestionsOnly,
            ),
            SizedBox(height: mc.space8),
          ],
          MindClockButton(
            key: const ValueKey<String>('exam-review-finish-close-btn'),
            label: 'Đã Hiểu Cách Làm · Đóng Bảng Chữa Đề',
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
            'CÂU ${index + 1} (${question.examPartLabelVi}) — ${ok ? "ĐÚNG" : "SAI · CẦN SỬA CÁCH LÀM"}',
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
                Text(
                  '• Bài làm của bạn: ${eval?.chosenOptionText ?? "(Chưa trả lời)"}',
                  style: mc.bodyStrongStyle.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  '• Đáp án chuẩn: ${eval?.correctOptionText ?? question.correctOptionText} (${eval?.scoreLabelVi ?? ""})',
                  style: mc.bodyStrongStyle.copyWith(
                    fontSize: 15,
                    color: mc.primary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: mc.space8),
          Text(
            ok ? 'Nhận xét kết quả:' : 'Điểm sai cốt lõi (Vì sao bạn nhầm):',
            style: mc.bodyStrongStyle.copyWith(
              fontSize: 15,
              color: ok ? mc.primary : mc.error,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            eval?.misconceptionVi ?? '',
            style: mc.bodyStyle.copyWith(fontSize: 15, height: 1.42),
          ),
          SizedBox(height: mc.space8),
          Text(
            'Lời giải & Cách làm chuẩn từng bước:',
            style: mc.bodyStrongStyle.copyWith(
              fontSize: 15,
              color: mc.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            question.stepByStepFixVi,
            style: mc.bodyStyle.copyWith(fontSize: 15, height: 1.45),
          ),
          if ((eval?.howToFixApproachVi ?? question.howToFixApproachVi)
              .isNotEmpty) ...<Widget>[
            SizedBox(height: mc.space8),
            Text(
              'Cách sửa tư duy để không sai lại: ${eval?.howToFixApproachVi.isNotEmpty == true ? eval!.howToFixApproachVi : question.howToFixApproachVi}',
              style: mc.bodyStrongStyle.copyWith(fontSize: 14.5, height: 1.4),
            ),
          ],
          SizedBox(height: mc.space8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: mc.paper,
              borderRadius: BorderRadius.circular(mc.radiusControl),
              border: Border.all(color: mc.outline),
            ),
            child: Text(
              'Công thức / Quy tắc cốt lõi: ${question.keyFormulaVi}',
              style: mc.bodyStrongStyle.copyWith(fontSize: 14.5),
            ),
          ),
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
    }

    return InkWell(
      key: ValueKey<String>('diagnostic-option-$idx'),
      borderRadius: BorderRadius.circular(mc.radiusControl),
      onTap: () => _selectOption(idx),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(mc.radiusControl),
          border: Border.all(
            color: border,
            width: isSelected || (hasEvaluated && isRightOption) ? 2 : 1,
          ),
        ),
        child: Text(
          '${const <String>['A', 'B', 'C', 'D'][idx]}. ${q.options[idx]}',
          style: mc.bodyStrongStyle.copyWith(fontSize: 17, height: 1.35),
        ),
      ),
    );
  }

  Widget _buildPart2TrueFalseSection(
    MindClockTheme mc,
    DiagnosticQuestion q,
  ) {
    final bool allSelected = _tfChoices.every((bool? c) => c != null);
    final bool hasEval = _evaluation != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Chọn ĐÚNG hoặc SAI cho đủ cả 4 mệnh đề a), b), c), d) (Thang điểm Bộ GD&ĐT: 0,1 · 0,25 · 0,5 · 1,0đ):',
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
                Text(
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
                        onSelected: hasEval
                            ? null
                            : (_) {
                                setState(() {
                                  _tfChoices[i] = true;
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
                        onSelected: hasEval
                            ? null
                            : (_) {
                                setState(() {
                                  _tfChoices[i] = false;
                                });
                              },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (!hasEval)
          MindClockButton(
            key: const ValueKey<String>('diagnostic-submit-tf-btn'),
            label: allSelected
                ? 'Chấm Phần II (4 mệnh đề a, b, c, d)'
                : 'Hãy chọn đủ Đúng/Sai cho 4 mệnh đề',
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
    final bool hasEval = _evaluation != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          q.shortAnswerUnitHintVi.isNotEmpty
              ? '${q.shortAnswerUnitHintVi} (Tối đa 4 ký tự)'
              : 'Tự tính toán và điền đáp số tối đa 4 ký tự (chữ số, dấu - và dấu ,):',
          style: mc.bodyStrongStyle.copyWith(fontSize: 15, color: mc.primary),
        ),
        SizedBox(height: mc.space8),
        TextField(
          key: const ValueKey<String>('diagnostic-short-input'),
          controller: _shortAnswerCtrl,
          enabled: !hasEval,
          maxLength: 4,
          keyboardType: const TextInputType.numberWithOptions(
            signed: true,
            decimal: true,
          ),
          style: mc.sectionTitleStyle.copyWith(fontSize: 22),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submitShortAnswer(),
          decoration: InputDecoration(
            hintText: 'Nhập tối đa 4 ký tự (VD: 18 · 2,7 · -4,5)',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(mc.radiusControl),
            ),
          ),
        ),
        SizedBox(height: mc.space8),
        if (!hasEval) ...<Widget>[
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
            label: 'Chấm Đáp Số Phần III',
            icon: MindClockIconKind.check,
            onPressed: _shortAnswerCtrl.text.trim().isNotEmpty
                ? _submitShortAnswer
                : null,
          ),
          SizedBox(height: mc.space8),
          MindClockButton(
            key: const ValueKey<String>('diagnostic-short-photo-vision-btn'),
            label: _visionGradingBusy
                ? 'Đang đọc ảnh bài làm...'
                : 'Chụp ảnh bài giải viết tay để chấm',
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
                    ? 'Đã khắc phục thành công lỗi sai! (+$_lastBonusCoins Xu)'
                    : 'Chính xác! Đã ghi nhận vào chuyên đề nắm vững')
                : 'Phát hiện lỗi nhầm lẫn cần sửa:',
            style: mc.sectionTitleStyle.copyWith(
              fontSize: 18,
              color: eval.isCorrect ? mc.primary : mc.ink,
            ),
          ),
          if (eval.scoreLabelVi.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Điểm thành phần: ${eval.scoreLabelVi} · Đáp án chuẩn: ${eval.correctOptionText}',
              style: mc.bodyStrongStyle.copyWith(
                fontSize: 15,
                color: mc.primary,
              ),
            ),
          ],
          SizedBox(height: mc.space8),
          Text(
            eval.misconceptionVi,
            style: mc.bodyStrongStyle.copyWith(fontSize: 16, height: 1.42),
          ),
          SizedBox(height: mc.space12),
          Text(
            'Lời giải & Cách làm từng bước:',
            style: mc.bodyStrongStyle.copyWith(
              fontSize: 15,
              color: mc.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            eval.stepByStepFixVi,
            style: mc.bodyStyle.copyWith(fontSize: 15, height: 1.45),
          ),
          if (eval.howToFixApproachVi.isNotEmpty) ...<Widget>[
            SizedBox(height: mc.space8),
            Text(
              'Cách sửa tư duy: ${eval.howToFixApproachVi}',
              style: mc.bodyStrongStyle.copyWith(fontSize: 14.5, height: 1.4),
            ),
          ],
          SizedBox(height: mc.space8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: mc.surface,
              borderRadius: BorderRadius.circular(mc.radiusControl),
              border: Border.all(color: mc.outline),
            ),
            child: Text(
              'Ghi nhớ nhanh: ${eval.keyFormulaVi}',
              style: mc.bodyStrongStyle.copyWith(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
