import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../data/services/personal_api_client.dart';
import '../../../../domain/game/solo_training_question_bank.dart';
import '../../../../domain/models/learning_progress_models.dart';
import '../../../../domain/services/diagnostic_question_bank.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/math_formula_text.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../view_models/guest_workspace_view_model.dart';

/// Mở bảng Luyện Đề Chuẩn THPT GDPT 2018 đủ **3 Phần rõ chữ** (`T135`):
/// - **PHẦN I:** Trắc nghiệm 4 phương án lựa chọn (`A, B, C, D`)
/// - **PHẦN II:** Trắc nghiệm Đúng / Sai (`4 mệnh đề a), b), c), d)` chấm thang `0,1 / 0,25 / 0,5 / 1,0đ`)
/// - **PHẦN III:** Trắc nghiệm Trả lời ngắn (tự tính & điền đáp số)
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
    'TIENG_ANH',
    'SINH_HOC',
    'NGU_VAN',
  ];

  late String _selectedSubject;
  late List<DiagnosticQuestion> _questions;
  int _currentIndex = 0;
  int? _chosenOptionIndex;
  List<bool?> _tfChoices = <bool?>[null, null, null, null];
  final TextEditingController _shortAnswerCtrl = TextEditingController();
  DiagnosticEvaluation? _evaluation;
  int _lastBonusCoins = 0;
  int _sessionCorrectCount = 0;

  String get _effectiveGrade => SoloTrainingQuestionBank.normalizeGradeBand(
        widget.workspaceViewModel.profile.gradeLevel,
      );

  bool get _hasStartedCurrentQuestion =>
      _chosenOptionIndex != null ||
      _evaluation != null ||
      _tfChoices.any((bool? v) => v != null) ||
      _shortAnswerCtrl.text.trim().isNotEmpty;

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
      unawaited(_fetchOnlineMorningDeckIfSignedIn());
    }
  }

  @override
  void dispose() {
    _shortAnswerCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchOnlineMorningDeckIfSignedIn() async {
    final PersonalFlowViewModel? pvm = widget.personalViewModel;
    final String token = pvm?.authSession.idToken ?? '';
    if (token.isEmpty || (pvm?.isDebugFixture ?? true)) return;
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 5);
    try {
      final Uri uri = Uri.parse(
        '${PersonalApiClient.effectiveBaseUrlString}/v1/learning/morning-deck?subject=${Uri.encodeQueryComponent(_selectedSubject)}&grade=${Uri.encodeQueryComponent(_effectiveGrade)}',
      );
      final HttpClientRequest req = await client.getUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      final HttpClientResponse res = await req.close();
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final String raw = await utf8.decodeStream(res);
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic> &&
            decoded['items'] is List<dynamic>) {
          final List<DiagnosticQuestion> remoteItems =
              (decoded['items'] as List<dynamic>)
                  .whereType<Map<String, dynamic>>()
                  .map(DiagnosticQuestion.fromMorningDeckJson)
                  .where((DiagnosticQuestion q) => q.prompt.isNotEmpty)
                  .toList(growable: false);
          if (mounted &&
              remoteItems.isNotEmpty &&
              !_hasStartedCurrentQuestion) {
            final List<DiagnosticQuestion> threePartSlice =
                remoteItems.length >= 4
                    ? remoteItems.skip(1).take(3).toList(growable: false)
                    : remoteItems.take(3).toList(growable: false);
            setState(() {
              _questions = threePartSlice;
              _currentIndex = 0;
              _resetAnswerInputsForQuestion();
            });
          }
        }
      }
    } catch (_) {
      // Giữ bộ đề 3 Phần chuẩn trên máy nếu mạng chập chờn.
    } finally {
      client.close(force: true);
    }
  }

  void _resetAnswerInputsForQuestion() {
    _chosenOptionIndex = null;
    _evaluation = null;
    _lastBonusCoins = 0;
    final int stmtCount = _questions.isNotEmpty &&
            _currentIndex < _questions.length &&
            _questions[_currentIndex].statements.isNotEmpty
        ? _questions[_currentIndex].statements.length
        : 4;
    _tfChoices = List<bool?>.filled(stmtCount, null);
    _shortAnswerCtrl.clear();
  }

  void _reloadQuestions({bool useMistakeIds = false}) {
    final List<String> mistakeIds =
        useMistakeIds ? widget.focusMistakeQuestionIds : <String>[];
    _questions = DiagnosticQuestionBank.questionsFor(
      gradeBand: _effectiveGrade,
      subjectCode: mistakeIds.isNotEmpty ? null : _selectedSubject,
      prioritizeQuestionIds: mistakeIds,
      limit: mistakeIds.isNotEmpty ? mistakeIds.length.clamp(1, 5) : 3,
    );
    _currentIndex = 0;
    _sessionCorrectCount = 0;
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
      _lastBonusCoins = bonus;
      if (eval.isCorrect) {
        _sessionCorrectCount += 1;
      }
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
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final LearningProgressLedger ledger =
        widget.workspaceViewModel.learningLedger;
    final bool repairMode = widget.focusMistakeQuestionIds.isNotEmpty;
    final DiagnosticQuestion? currentQ =
        _questions.isEmpty ? null : _questions[_currentIndex];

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
                  repairMode
                      ? 'Sửa Lỗi Sai Đã Phát Hiện ($_effectiveGrade)'
                      : 'Đề Chuẩn THPT 3 Phần ($_effectiveGrade)',
                  style: mc.sectionTitleStyle.copyWith(fontSize: 20),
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
          Text(
            'Đã luyện ${ledger.totalPracticed} câu · Chính xác ${ledger.accuracyPercent}% · Câu ${_currentIndex + 1}/${_questions.length}',
            style: mc.bodyStrongStyle.copyWith(color: mc.primary, fontSize: 15),
          ),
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
                            unawaited(_fetchOnlineMorningDeckIfSignedIn());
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
                    // Băng tiêu đề PHẦN I / PHẦN II / PHẦN III rõ chữ
                    Container(
                      key: const ValueKey<String>('diagnostic-exam-part-badge'),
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
                              fontSize: 17,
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
                        key:
                            const ValueKey<String>('diagnostic-question-prompt'),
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
                              key: const ValueKey<String>('diagnostic-next-btn'),
                              label: _currentIndex + 1 < _questions.length
                                  ? 'Sang phần tiếp theo'
                                  : 'Hoàn tất đề 3 Phần ($_sessionCorrectCount/${_questions.length})',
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
                  style: mc.bodyStrongStyle.copyWith(fontSize: 16.5, height: 1.38),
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
              ? q.shortAnswerUnitHintVi
              : 'Tự tính toán và điền đáp số ngắn gọn (không có A/B/C/D để khoanh bừa):',
          style: mc.bodyStrongStyle.copyWith(fontSize: 15, color: mc.primary),
        ),
        SizedBox(height: mc.space8),
        TextField(
          key: const ValueKey<String>('diagnostic-short-input'),
          controller: _shortAnswerCtrl,
          enabled: !hasEval,
          keyboardType: const TextInputType.numberWithOptions(
            signed: true,
            decimal: true,
          ),
          style: mc.sectionTitleStyle.copyWith(fontSize: 22),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submitShortAnswer(),
          decoration: InputDecoration(
            hintText: 'Nhập đáp số (VD: 18 hoặc 2,7 hoặc -4,5)',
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
              for (final String sym in const <String>['-', ',', '.'])
                ActionChip(
                  label: Text(
                    'Chèn "$sym"',
                    style: mc.chipLabelStyle.copyWith(fontSize: 14),
                  ),
                  onPressed: () {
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
            'Hướng dẫn sửa từng bước:',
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
