import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/personal_flow_models.dart';
import '../../../../domain/models/subject_catalog.dart';
import '../../../../domain/services/diagnostic_question_bank.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/math_formula_text.dart';
import '../../../core/widgets/math_input_keypad.dart';
import '../../../core/widgets/mindclock_brand_mark.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../../core/widgets/question_diagram_card.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';

/// - Vuốt tắt app ngầm -> `AlarmManager.setAlarmClock` tự reo lại sau `10 giây`.
class MorningQuestionPopupModal extends StatefulWidget {
  const MorningQuestionPopupModal({
    super.key,
    required this.personalViewModel,
    required this.onEmergencyStop,
    required this.onDismissAbandoned,
    this.onCountdownExpired,
    this.onRerollQuestion,
    this.onUseBreakTicketOrCoins,
    this.breakTickets = 0,
    this.cafeCoins = 0,
    this.solveWindowSeconds = 120,
    this.subjectCodeHint,
    this.gradeLevelLabel,
  });

  final PersonalFlowViewModel personalViewModel;
  final VoidCallback onEmergencyStop;
  final VoidCallback onDismissAbandoned;
  final VoidCallback? onCountdownExpired;
  final Future<void> Function()? onRerollQuestion;
  final Future<void> Function()? onUseBreakTicketOrCoins;
  final int breakTickets;
  final int cafeCoins;
  final int solveWindowSeconds;
  final String? subjectCodeHint;
  final String? gradeLevelLabel;

  @override
  State<MorningQuestionPopupModal> createState() =>
      _MorningQuestionPopupModalState();
}

class _MorningQuestionPopupModalState extends State<MorningQuestionPopupModal> {
  final TextEditingController _answerController = TextEditingController();
  final Map<int, int> _miniQuizSelections = <int, int>{};
  bool _showMathKeypad = false;
  String? _lastQuestionId;
  late int _remainingSeconds;
  bool _timeoutFired = false;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.solveWindowSeconds;
    _startCountdownTimer();
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final PersonalFlowViewModel pvm = widget.personalViewModel;
      final bool solvedOrAbandoned =
          pvm.lastResult?.verdict == GradingVerdict.correct ||
              pvm.activeSession?.state == 'completed' ||
              pvm.activeSession?.state == 'abandoned';
      if (solvedOrAbandoned) {
        t.cancel();
        return;
      }
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds -= 1;
        });
      }
      if (_remainingSeconds <= 0 && !_timeoutFired) {
        _timeoutFired = true;
        t.cancel();
        widget.onCountdownExpired?.call();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _answerController.dispose();
    super.dispose();
  }

  void _syncQuestionChange(ChallengeQuestion? question) {
    if (question != null && question.questionId != _lastQuestionId) {
      final bool wasLoadedBefore = _lastQuestionId != null;
      _lastQuestionId = question.questionId;
      _answerController.clear();
      _miniQuizSelections.clear();
      _showMathKeypad = false;
      if (wasLoadedBefore) {
        _remainingSeconds = widget.solveWindowSeconds;
        _timeoutFired = false;
        _startCountdownTimer();
      }
    }
  }

  String _formatMmSs(int totalSeconds) {
    final int clamped = totalSeconds.clamp(0, 3599);
    final int m = clamped ~/ 60;
    final int s = clamped % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  bool _isTrueFalseQuestion(ChallengeQuestion q) {
    final String lower = q.prompt.toLowerCase();
    return lower.contains('đúng/sai') ||
        lower.contains('đssđ') ||
        lower.contains('4 mệnh đề');
  }

  void _appendTrueFalseChar(String ch) {
    final String cur = _answerController.text.trim().toUpperCase();
    if (cur.length >= 4) return;
    setState(() {
      _answerController.text = '$cur$ch';
      _answerController.selection = TextSelection.fromPosition(
        TextPosition(offset: _answerController.text.length),
      );
    });
  }

  String _periodHeaderLabelVi() {
    final int h = DateTime.now().hour;
    if (h >= 4 && h < 11) return 'Báo thức buổi sáng';
    if (h >= 11 && h < 14) return 'Báo thức buổi trưa';
    if (h >= 14 && h < 18) return 'Báo thức buổi chiều';
    return 'Báo thức buổi tối';
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final PersonalFlowViewModel pvm = widget.personalViewModel;
    final ChallengeQuestion? question = pvm.currentQuestion;
    _syncQuestionChange(question);

    final GradingResult? result = pvm.lastResult;
    final bool isAbandoned = pvm.activeSession?.state == 'abandoned';
    final String? rawSubject = question?.subjectCode ?? widget.subjectCodeHint;
    final String subjectName = (rawSubject != null && rawSubject.isNotEmpty)
        ? SubjectCatalog.nameFor(rawSubject)
        : 'Khởi động';

    return Positioned.fill(
      child: Material(
        color: mc.night.withValues(alpha: 0.78),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(mc.space16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: MindClockCard(
                  key: const ValueKey<String>('morning-question-popup-dialog'),
                  highlighted: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: mc.space8,
                        runSpacing: mc.space8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          MindClockStatusPill(
                            label: '${_periodHeaderLabelVi()} · $subjectName',
                            accentWarm: true,
                          ),
                          MindClockStatusPill(
                            key: const ValueKey<String>('popup-grade-pill'),
                            label: (question?.gradeBand != null &&
                                    question!.gradeBand!.trim().isNotEmpty)
                                ? question.gradeBand!
                                : ((widget.gradeLevelLabel != null &&
                                        widget.gradeLevelLabel!.isNotEmpty)
                                    ? widget.gradeLevelLabel!
                                    : 'Lớp 12'),
                            accentWarm: false,
                          ),
                          MindClockStatusPill(
                            key: const ValueKey<String>('popup-countdown-timer'),
                            label: 'Còn ${_formatMmSs(_remainingSeconds)}',
                            accentWarm: _remainingSeconds <= 30,
                          ),
                        ],
                      ),
                      SizedBox(height: mc.space8),
                      Text(
                        'Chuông tạm im ${_formatMmSs(widget.solveWindowSeconds)} để giải đề · Tắt app ngầm chuông tự nổ lại sau 10s · Giải đúng nhận +1 Chuỗi, +EXP, +${CafeEconomyState.wakeBaseRewardCoins + CafeEconomyState.wakeChallengeBonusCoins} Xu.',
                        style: mc.captionStyle.copyWith(color: mc.primary),
                      ),
                      SizedBox(height: mc.space12),
                      if (question == null) ...<Widget>[
                        Text(
                          'Đang chuẩn bị đề cho bạn...',
                          style: mc.bodyStyle,
                        ),
                        SizedBox(height: mc.space12),
                        const MindClockLoadingProgressBar(),
                      ] else ...<Widget>[
                        MathFormulaText(
                          question.prompt,
                          key: const ValueKey<String>('popup-question-prompt'),
                          style: mc.sectionTitleStyle.copyWith(
                            fontSize: 20,
                            height: 1.4,
                          ),
                        ),
                        Builder(
                          builder: (BuildContext _) {
                            final ({
                              String kind,
                              String titleVi,
                              Map<String, dynamic> params,
                            })? inferred = QuestionDiagramCard.inferFromPrompt(
                              question.prompt,
                              subjectCode: question.subjectCode.isNotEmpty
                                  ? question.subjectCode
                                  : widget.subjectCodeHint,
                            );
                            if (inferred == null) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: EdgeInsets.only(top: mc.space12),
                              child: QuestionDiagramCard(
                                kind: inferred.kind,
                                titleVi: inferred.titleVi,
                                params: inferred.params,
                              ),
                            );
                          },
                        ),
                        SizedBox(height: mc.space12),
                        if (!isAbandoned) ...<Widget>[
                          if (question.questionFormat == 'mcq' &&
                              question.options.isNotEmpty) ...<Widget>[
                            for (int i = 0; i < question.options.length; i++)
                              Padding(
                                padding: EdgeInsets.only(bottom: mc.space8),
                                child: MindClockButton(
                                  key: ValueKey<String>('popup-mcq-option-$i'),
                                  label:
                                      '${<String>['A', 'B', 'C', 'D', 'E'][i % 5]}. ${question.options[i]}',
                                  variant: MindClockButtonVariant.secondary,
                                  onPressed: pvm.isBusy
                                      ? null
                                      : () => pvm.submitMcqAnswer(i),
                                ),
                              ),
                          ] else if (question.questionFormat == 'mini_quiz' &&
                              question.subQuestions.isNotEmpty) ...<Widget>[
                            for (final ChallengeSubQuestion sq
                                in question.subQuestions)
                              Padding(
                                padding: EdgeInsets.only(bottom: mc.space8),
                                child: MindClockCard(
                                  padding: EdgeInsets.all(mc.space12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      MathFormulaText(
                                        'Ý ${sq.index + 1}: ${sq.prompt}',
                                        style: mc.bodyStrongStyle,
                                      ),
                                      SizedBox(height: mc.space8),
                                      for (int i = 0;
                                          i < sq.options.length;
                                          i++)
                                        Padding(
                                          padding:
                                              EdgeInsets.only(bottom: mc.space4),
                                          child: MindClockButton(
                                            key: ValueKey<String>(
                                              'popup-mini-quiz-${sq.index}-opt-$i',
                                            ),
                                            label:
                                                '${<String>['A', 'B', 'C', 'D'][i % 4]}. ${sq.options[i]}',
                                            variant: _miniQuizSelections[
                                                        sq.index] ==
                                                    i
                                                ? MindClockButtonVariant.primary
                                                : MindClockButtonVariant.subtle,
                                            onPressed: pvm.isBusy
                                                ? null
                                                : () => setState(() =>
                                                    _miniQuizSelections[
                                                        sq.index] = i),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            MindClockButton(
                              key: const ValueKey<String>(
                                  'popup-submit-mini-quiz'),
                              label:
                                  'Nộp đáp án (${_miniQuizSelections.length}/${question.subQuestions.length} ý)',
                              icon: MindClockIconKind.check,
                              onPressed: pvm.isBusy ||
                                      _miniQuizSelections.length <
                                          question.subQuestions.length
                                  ? null
                                  : () {
                                      final List<int> ordered =
                                          List<int>.generate(
                                        question.subQuestions.length,
                                        (int i) => _miniQuizSelections[i] ?? 0,
                                      );
                                      pvm.submitMiniQuizAnswers(ordered);
                                    },
                            ),
                          ] else ...<Widget>[
                            TextField(
                              key: const ValueKey<String>('popup-answer-field'),
                              controller: _answerController,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) {
                                if (!pvm.isBusy) {
                                  pvm.submitTextAnswer(
                                    answerValue: _answerController.text,
                                    reasoningText: '',
                                  );
                                }
                              },
                              decoration: InputDecoration(
                                labelText: 'Đáp án của bạn',
                                hintText: _isTrueFalseQuestion(question)
                                    ? 'Nhập 4 ký tự Đ/S cho a,b,c,d (VD: ĐSSĐ)'
                                    : 'Nhập giá trị số hoặc chữ cái (VD: 2, 14,5, A...)',
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(mc.radiusControl),
                                ),
                              ),
                            ),
                            SizedBox(height: mc.space8),
                            Wrap(
                              spacing: mc.space8,
                              runSpacing: mc.space8,
                              children: <Widget>[
                                if (_isTrueFalseQuestion(question)) ...<Widget>[
                                  ActionChip(
                                    key: const ValueKey<String>('popup-tf-add-d'),
                                    label: const Text('+ Đ (Đúng)'),
                                    onPressed: () => _appendTrueFalseChar('Đ'),
                                  ),
                                  ActionChip(
                                    key: const ValueKey<String>('popup-tf-add-s'),
                                    label: const Text('+ S (Sai)'),
                                    onPressed: () => _appendTrueFalseChar('S'),
                                  ),
                                  ActionChip(
                                    key: const ValueKey<String>('popup-tf-clear'),
                                    label: const Text('Xoá'),
                                    onPressed: () => setState(
                                      () => _answerController.clear(),
                                    ),
                                  ),
                                ],
                                FilterChip(
                                  key: const ValueKey<String>(
                                      'popup-toggle-keypad'),
                                  label: const Text('Ký hiệu toán'),
                                  selected: _showMathKeypad,
                                  onSelected: (bool next) =>
                                      setState(() => _showMathKeypad = next),
                                ),
                              ],
                            ),
                            if (_showMathKeypad) ...<Widget>[
                              SizedBox(height: mc.space8),
                              MathInputKeypad(
                                controller: _answerController,
                                compact: true,
                              ),
                            ],
                            SizedBox(height: mc.space12),
                            MindClockButton(
                              key: const ValueKey<String>('popup-submit-text'),
                              label: pvm.isBusy ? 'Đang chấm bài...' : 'Nộp đáp án',
                              icon: MindClockIconKind.check,
                              onPressed: pvm.isBusy
                                  ? null
                                  : () => pvm.submitTextAnswer(
                                        answerValue: _answerController.text,
                                        reasoningText: '',
                                      ),
                            ),
                          ],
                        ],
                      ],
                      if (pvm.errorMessageVi != null &&
                          question != null &&
                          !pvm.errorMessageVi!
                              .toLowerCase()
                              .contains('cloudflare')) ...<Widget>[
                        SizedBox(height: mc.space12),
                        MindClockNoticeBanner(message: pvm.errorMessageVi!),
                      ],
                      if (result != null &&
                          result.verdict != GradingVerdict.correct) ...<Widget>[
                        SizedBox(height: mc.space12),
                        MindClockNoticeBanner(
                          key: const ValueKey<String>('popup-grading-feedback'),
                          message: result.feedbackVi,
                          isWarm: result.verdict != GradingVerdict.uncertain,
                        ),
                        if (result.verdict == GradingVerdict.incorrect &&
                            question != null) ...<Widget>[
                          SizedBox(height: mc.space8),
                          Builder(
                            builder: (BuildContext _) {
                              final diag =
                                  DiagnosticQuestionBank.diagnoseFreeForm(
                                subjectCode: question.subjectCode,
                                prompt: question.prompt,
                                studentAnswer: _answerController.text.trim(),
                                hintVi: result.hintVi,
                              );
                              return Container(
                                key: const ValueKey<String>(
                                    'popup-error-diagnosis'),
                                width: double.infinity,
                                padding: EdgeInsets.all(mc.space12),
                                decoration: BoxDecoration(
                                  color: mc.sunriseSoft,
                                  borderRadius:
                                      BorderRadius.circular(mc.radiusControl),
                                  border: Border.all(color: mc.sunrise),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    MathFormulaText(
                                      'Phát hiện chỗ dễ nhầm: ${diag.misconceptionVi}',
                                      style: mc.bodyStrongStyle
                                          .copyWith(fontSize: 15),
                                    ),
                                    const SizedBox(height: 4),
                                    MathFormulaText(
                                      'Cách sửa: ${diag.stepByStepFixVi}',
                                      style:
                                          mc.bodyStyle.copyWith(fontSize: 14),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                      if (pvm.canRevealMethodHint && result?.hintVi != null) ...<Widget>[
                        SizedBox(height: mc.space8),
                        MindClockNoticeBanner(
                          key: const ValueKey<String>('popup-method-hint'),
                          message: 'Gợi ý 1 bước: ${result!.hintVi}',
                        ),
                      ],
                      if (!isAbandoned &&
                          question != null &&
                          pvm.activeSession?.state != 'completed') ...<Widget>[
                        SizedBox(height: mc.space8),
                        Wrap(
                          spacing: mc.space8,
                          runSpacing: mc.space8,
                          children: <Widget>[
                            MindClockButton(
                              key: const ValueKey<String>(
                                  'popup-reroll-question'),
                              label:
                                  'Đổi câu khác (còn ${pvm.rerollsRemaining}/${PersonalFlowViewModel.maxRerollsPerAlarm})',
                              icon: MindClockIconKind.sunrise,
                              variant: MindClockButtonVariant.secondary,
                              expand: false,
                              onPressed: (pvm.isBusy ||
                                      pvm.rerollsRemaining <= 0)
                                  ? null
                                  : () async {
                                      if (widget.onRerollQuestion != null) {
                                        await widget.onRerollQuestion!();
                                      } else {
                                        await pvm.rerollCurrentAlarmQuestion(
                                          subjectCode: widget.subjectCodeHint,
                                          gradeLevel: widget.gradeLevelLabel,
                                        );
                                      }
                                    },
                            ),
                            if (widget.breakTickets > 0 ||
                                widget.cafeCoins >=
                                    CafeEconomyState.breakTicketCostCoins)
                              MindClockButton(
                                key: const ValueKey<String>(
                                    'popup-use-break-ticket'),
                                label: widget.breakTickets > 0
                                    ? 'Dùng Vé Phá Chuông (${widget.breakTickets}/1 · 0 Chuỗi)'
                                    : 'Phá chuông (-${CafeEconomyState.breakTicketCostCoins} Xu · 0 Chuỗi)',
                                icon: MindClockIconKind.clock,
                                variant: MindClockButtonVariant.subtle,
                                expand: false,
                                onPressed: pvm.isBusy
                                    ? null
                                    : () async {
                                        if (widget.onUseBreakTicketOrCoins !=
                                            null) {
                                          await widget
                                              .onUseBreakTicketOrCoins!();
                                        }
                                      },
                              ),
                          ],
                        ),
                        if (widget.breakTickets <= 0 &&
                            widget.cafeCoins <
                                CafeEconomyState.breakTicketCostCoins) ...<Widget>[
                          SizedBox(height: mc.space8),
                          Text(
                            'Không có nút bỏ qua miễn phí · Cần 1 Vé Phá Chuông hoặc ${CafeEconomyState.breakTicketCostCoins} Xu để tắt mà không giải.',
                            key: const ValueKey<String>(
                                'popup-no-free-skip-hint'),
                            style: mc.captionStyle.copyWith(color: mc.inkMuted),
                          ),
                        ],
                      ],
                      if (isAbandoned) ...<Widget>[
                        if (pvm.postAttemptRevealVi != null &&
                            pvm.postAttemptRevealVi!.isNotEmpty) ...<Widget>[
                          SizedBox(height: mc.space8),
                          MindClockNoticeBanner(
                            key: const ValueKey<String>(
                                'popup-post-attempt-reveal'),
                            message: 'Lời giải: ${pvm.postAttemptRevealVi}',
                            isWarm: false,
                          ),
                        ],
                        SizedBox(height: mc.space8),
                        MindClockButton(
                          key: const ValueKey<String>('popup-close-abandoned'),
                          label: 'Đóng về Báo thức',
                          icon: MindClockIconKind.check,
                          onPressed: widget.onDismissAbandoned,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
