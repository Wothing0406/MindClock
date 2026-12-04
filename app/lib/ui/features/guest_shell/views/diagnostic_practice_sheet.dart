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

/// Mở bảng Rèn luyện & Sửa lỗi sai chuẩn THPT GDPT 2018 (`T133`).
/// Chữ lớn dễ nhìn (`16–20sp`), phát hiện đúng nguyên nhân sai của từng phương án nhiễu
/// và lưu trực tiếp vào Sổ tay Lỗi sai & Bản đồ Chuyên đề Đã học.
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
        heightFactor: 0.92,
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
  DiagnosticEvaluation? _evaluation;
  int _lastBonusCoins = 0;
  int _sessionCorrectCount = 0;

  String get _effectiveGrade => SoloTrainingQuestionBank.normalizeGradeBand(
        widget.workspaceViewModel.profile.gradeLevel,
      );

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
        if (decoded is Map<String, dynamic> && decoded['items'] is List<dynamic>) {
          final List<DiagnosticQuestion> remoteItems = (decoded['items'] as List<dynamic>)
              .whereType<Map<String, dynamic>>()
              .map(DiagnosticQuestion.fromMorningDeckJson)
              .where((DiagnosticQuestion q) => q.prompt.isNotEmpty)
              .toList(growable: false);
          if (mounted && remoteItems.isNotEmpty && _chosenOptionIndex == null) {
            setState(() {
              _questions = remoteItems.take(3).toList(growable: false);
              _currentIndex = 0;
            });
          }
        }
      }
    } catch (_) {
      // Giữ bộ câu hỏi chẩn đoán chuẩn trên máy nếu mạng chập chờn.
    } finally {
      client.close(force: true);
    }
  }

  void _reloadQuestions({bool useMistakeIds = false}) {
    final List<String> mistakeIds = useMistakeIds
        ? widget.focusMistakeQuestionIds
        : <String>[];
    _questions = DiagnosticQuestionBank.questionsFor(
      gradeBand: _effectiveGrade,
      subjectCode: mistakeIds.isNotEmpty ? null : _selectedSubject,
      prioritizeQuestionIds: mistakeIds,
      limit: mistakeIds.isNotEmpty ? mistakeIds.length.clamp(1, 5) : 3,
    );
    _currentIndex = 0;
    _chosenOptionIndex = null;
    _evaluation = null;
    _lastBonusCoins = 0;
    _sessionCorrectCount = 0;
  }

  Future<void> _selectOption(int optionIdx) async {
    if (_questions.isEmpty) return;
    final DiagnosticQuestion q = _questions[_currentIndex];
    final DiagnosticEvaluation eval =
        DiagnosticQuestionBank.evaluateChoice(q, optionIdx);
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
      _chosenOptionIndex = optionIdx;
      _evaluation = eval;
      _lastBonusCoins = bonus;
      if (eval.isCorrect) {
        _sessionCorrectCount += 1;
      }
    });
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
        _chosenOptionIndex = null;
        _evaluation = null;
        _lastBonusCoins = 0;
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
                      : 'Rèn Luyện & Phát Hiện Lỗi Sai ($_effectiveGrade)',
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
            style: mc.bodyStyle.copyWith(color: mc.primary),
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
          SizedBox(height: mc.space12),
          if (currentQ != null)
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: mc.primarySoft,
                        borderRadius: BorderRadius.circular(mc.radiusChip),
                        border: Border.all(color: mc.outline),
                      ),
                      child: Text(
                        '${currentQ.subjectLabelVi} · ${currentQ.difficultyLabelVi} · ${currentQ.topicTitleVi}',
                        style: mc.bodyStrongStyle.copyWith(
                          fontSize: 15,
                          color: mc.primary,
                        ),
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
                        key: const ValueKey<String>('diagnostic-question-prompt'),
                        style: mc.sectionTitleStyle.copyWith(
                          fontSize: 19,
                          height: 1.42,
                        ),
                      ),
                    ),
                    SizedBox(height: mc.space12),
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
                                label: 'Tự chọn lại để sửa lỗi',
                                variant: MindClockButtonVariant.secondary,
                                onPressed: () {
                                  setState(() {
                                    _chosenOptionIndex = null;
                                    _evaluation = null;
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
                                  ? 'Sang câu tiếp theo'
                                  : 'Hoàn tất phiên ($_sessionCorrectCount/${_questions.length})',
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
          border: Border.all(color: border, width: isSelected || (hasEvaluated && isRightOption) ? 2 : 1),
        ),
        child: Text(
          '${const <String>['A', 'B', 'C', 'D'][idx]}. ${q.options[idx]}',
          style: mc.bodyStrongStyle.copyWith(fontSize: 17, height: 1.35),
        ),
      ),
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
          SizedBox(height: mc.space8),
          Text(
            eval.misconceptionVi,
            style: mc.bodyStrongStyle.copyWith(fontSize: 16, height: 1.4),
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
