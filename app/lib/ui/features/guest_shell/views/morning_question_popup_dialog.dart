import 'package:flutter/material.dart';

import '../../../../domain/models/personal_flow_models.dart';
import '../../../../domain/models/subject_catalog.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/math_formula_text.dart';
import '../../../core/widgets/math_input_keypad.dart';
import '../../../core/widgets/mindclock_brand_mark.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';

/// Popup câu hỏi báo thức duy nhất hiển thị trực tiếp trên màn `Hôm nay` (`V2-01` / `V2-AC01`).
///
/// Quy tắc:
/// - Chỉ chứa câu hỏi đang mở, 1 vùng trả lời, nút `Gửi` và `Dừng khẩn cấp`.
/// - Không hiển thị thanh chọn độ khó, tự luyện, hay thẻ tiến độ phụ.
/// - Gợi ý mở từ lần sai rõ thứ 3; nút `Bỏ cuộc` chỉ xuất hiện từ lần sai rõ thứ 5.
class MorningQuestionPopupModal extends StatefulWidget {
  const MorningQuestionPopupModal({
    super.key,
    required this.personalViewModel,
    required this.onEmergencyStop,
    required this.onDismissAbandoned,
    this.subjectCodeHint,
    this.gradeLevelLabel,
  });

  final PersonalFlowViewModel personalViewModel;
  final VoidCallback onEmergencyStop;
  final VoidCallback onDismissAbandoned;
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

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  void _syncQuestionChange(ChallengeQuestion? question) {
    if (question != null && question.questionId != _lastQuestionId) {
      _lastQuestionId = question.questionId;
      _answerController.clear();
      _miniQuizSelections.clear();
      _showMathKeypad = false;
    }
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
        : 'Câu hỏi buổi sáng';

    return Positioned.fill(
      child: Material(
        color: mc.night.withValues(alpha: 0.72),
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
                            label: 'Câu hỏi báo thức · $subjectName',
                            accentWarm: true,
                          ),
                          if (widget.gradeLevelLabel != null &&
                              widget.gradeLevelLabel!.isNotEmpty)
                            MindClockStatusPill(
                              label: widget.gradeLevelLabel!,
                              accentWarm: false,
                            ),
                        ],
                      ),
                      SizedBox(height: mc.space12),
                      if (question == null) ...<Widget>[
                        Text(
                          pvm.errorMessageVi ??
                              'Đang tải câu hỏi buổi sáng...',
                          style: mc.bodyStyle,
                        ),
                        SizedBox(height: mc.space12),
                        const MindClockLoadingProgressBar(),
                      ] else ...<Widget>[
                        MathFormulaText(
                          question.prompt,
                          key: const ValueKey<String>('popup-question-prompt'),
                          style: mc.sectionTitleStyle,
                        ),
                        SizedBox(height: mc.space12),
                        if (!isAbandoned) ...<Widget>[
                          if (question.questionFormat == 'mcq' &&
                              question.options.isNotEmpty) ...<Widget>[
                            for (int i = 0; i < question.options.length; i++)
                              Padding(
                                padding: EdgeInsets.only(bottom: mc.space8),
                                child: MindClockButton(
                                  key: ValueKey<String>(
                                      'popup-mcq-option-$i'),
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
                                      Text(
                                        'Câu ${sq.index + 1}: ${sq.prompt}',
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
                                  'Gửi (${_miniQuizSelections.length}/${question.subQuestions.length} câu)',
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
                                hintText: 'Nhập đáp án (VD: x = 3, 12, A...)',
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(mc.radiusControl),
                                ),
                              ),
                            ),
                            SizedBox(height: mc.space8),
                            FilterChip(
                              key: const ValueKey<String>(
                                  'popup-toggle-keypad'),
                              label: const Text('Ký hiệu toán'),
                              selected: _showMathKeypad,
                              onSelected: (bool next) =>
                                  setState(() => _showMathKeypad = next),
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
                              label: pvm.hasRetryableTextFailure
                                  ? 'Thử gửi lại'
                                  : 'Gửi',
                              icon: MindClockIconKind.check,
                              onPressed: pvm.isBusy
                                  ? null
                                  : () => pvm.submitTextAnswer(
                                        answerValue: _answerController.text,
                                        reasoningText: '',
                                      ),
                            ),
                            if ((pvm.activeSession?.isOfflineLocal ?? false) &&
                                pvm.hasOfflineAnswerKey) ...<Widget>[
                              SizedBox(height: mc.space8),
                              MindClockButton(
                                key: const ValueKey<String>(
                                  'popup-check-offline-bank',
                                ),
                                label: 'Kiểm tra đáp án',
                                icon: MindClockIconKind.book,
                                variant: MindClockButtonVariant.secondary,
                                onPressed: pvm.isBusy
                                    ? null
                                    : () => pvm.checkOfflineBankAnswer(
                                          answerValue: _answerController.text,
                                          reasoningText: '',
                                        ),
                              ),
                            ],
                          ],
                        ],
                      ],
                      if (pvm.errorMessageVi != null && question != null) ...<Widget>[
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
                      ],
                      if (pvm.canRevealMethodHint && result?.hintVi != null) ...<Widget>[
                        SizedBox(height: mc.space8),
                        MindClockNoticeBanner(
                          key: const ValueKey<String>('popup-method-hint'),
                          message: 'Gợi ý: ${result!.hintVi}',
                        ),
                      ],
                      if (pvm.canAbandonCurrentSession &&
                          !isAbandoned &&
                          pvm.activeSession?.state != 'completed') ...<Widget>[
                        SizedBox(height: mc.space8),
                        MindClockButton(
                          key: const ValueKey<String>('popup-abandon-session'),
                          label: 'Bỏ cuộc (0 EXP · xem lời giải)',
                          icon: MindClockIconKind.clock,
                          variant: MindClockButtonVariant.secondary,
                          onPressed:
                              pvm.isBusy ? null : pvm.abandonActiveSession,
                        ),
                      ],
                      if (isAbandoned &&
                          pvm.postAttemptRevealVi != null &&
                          pvm.postAttemptRevealVi!.isNotEmpty) ...<Widget>[
                        SizedBox(height: mc.space8),
                        MindClockNoticeBanner(
                          key: const ValueKey<String>(
                              'popup-post-attempt-reveal'),
                          message: 'Lời giải: ${pvm.postAttemptRevealVi}',
                          isWarm: false,
                        ),
                        SizedBox(height: mc.space8),
                        MindClockButton(
                          key: const ValueKey<String>('popup-close-abandoned'),
                          label: 'Đóng về Hôm nay',
                          icon: MindClockIconKind.check,
                          onPressed: widget.onDismissAbandoned,
                        ),
                      ],
                      SizedBox(height: mc.space12),
                      MindClockButton(
                        key: const ValueKey<String>('popup-emergency-stop'),
                        label: AppStrings.ringEmergencyStop,
                        icon: MindClockIconKind.warning,
                        variant: MindClockButtonVariant.subtle,
                        onPressed: widget.onEmergencyStop,
                      ),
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
