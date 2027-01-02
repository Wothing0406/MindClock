import 'package:flutter/material.dart';

import '../../domain/models/learning_progress_models.dart';
import '../../domain/models/subject_catalog.dart';
import '../../domain/services/diagnostic_question_bank.dart';
import '../core/theme/mindclock_theme.dart';
import '../core/widgets/mindclock_cards.dart';
import '../core/widgets/mindclock_icon.dart';

class MasteryReadinessData {
  const MasteryReadinessData({
    required this.masteryPercent,
    required this.masteryBandVi,
    required this.challengeLevelVi,
    required this.primarySubjectVi,
    required this.minhBossPromptVi,
    required this.khoiPaceTipVi,
    this.hasPracticeData = true,
  });

  final int masteryPercent;
  final String masteryBandVi;
  final String challengeLevelVi;
  final String primarySubjectVi;
  final String minhBossPromptVi;
  final String khoiPaceTipVi;
  final bool hasPracticeData;

  /// Compact label suitable for the Android home screen widget.
  String get widgetLabelVi => '$masteryBandVi · $primarySubjectVi';

  static String challengeLevelForPercent(int percent, {required int practiced}) {
    if (practiced <= 0 || percent < 35) return 'Khởi động';
    if (percent < 65) return 'Vừa sức';
    if (percent < 85) return 'Nâng cao';
    return 'Chinh phục';
  }

  static String masteryBandForPercent(int percent, {required int practiced}) {
    if (practiced <= 0 || percent < 45) return 'Cần củng cố';
    if (percent < 70) return 'Đang lên tay';
    if (percent < 88) return 'Vững kiến thức';
    return 'Làm chủ';
  }

  /// Khôi's study pace suggestion with circadian guard:
  /// NO coffee suggestion after 20:00 (20:00–04:59).
  static String buildKhoiPaceTip({
    required int hourOfDay,
    required int masteryPercent,
    required int openMistakesCount,
  }) {
    final int safeHour = ((hourOfDay % 24) + 24) % 24;
    if (safeHour >= 20 || safeHour < 5) {
      if (openMistakesCount > 0) {
        return 'Khôi nhắc: Buổi tối uống nước ấm hoặc trà thảo mộc, ôn nhẹ 1 lỗi sai rồi đi ngủ đúng giờ.';
      }
      return 'Khôi nhắc: Sau 20:00 hãy uống nước ấm, học chậm 20 phút rồi chuẩn bị nghỉ ngơi.';
    }
    if (safeHour < 11) {
      return 'Khôi gợi ý: Buổi sáng đầu óc tỉnh táo — làm 1 hiệp ngắn cùng ly nước mát hoặc cà phê sữa nhẹ.';
    }
    if (safeHour < 14) {
      return 'Khôi gợi ý: Nghỉ trưa ngắn 15–20 phút để chiều vào ca học tập trung hơn.';
    }
    if (masteryPercent >= 80) {
      return 'Khôi gợi ý: Nhịp đang rất tốt, uống thêm nước lọc và thử nâng lên mức câu khó hơn.';
    }
    return 'Khôi gợi ý: Chia ca 25 phút học – 5 phút nghỉ mắt và uống nước lọc đều đặn.';
  }

  factory MasteryReadinessData.fromLedger({
    required LearningProgressLedger ledger,
    required List<String> selectedSubjectCodes,
    required DateTime now,
  }) {
    final int practiced = ledger.totalPracticed;
    final int pct = practiced > 0 ? ledger.accuracyPercent.clamp(0, 100) : 0;
    final String subjCode = selectedSubjectCodes.isNotEmpty
        ? selectedSubjectCodes.first
        : (ledger.topics.isNotEmpty ? ledger.topics.first.subjectCode : 'TOAN');
    final String subjName = SubjectCatalog.nameFor(subjCode);

    final List<MistakeNotebookEntry> openMistakes = ledger.unresolvedMistakes;
    final String minhPrompt;
    if (openMistakes.isNotEmpty) {
      final String topic = DiagnosticQuestion.cleanStudentUiText(
        openMistakes.first.topicTitleVi,
      );
      minhPrompt =
          'Minh gợi ý: Chinh phục lỗi sai "$topic" trước khi vào màn thử thách tổng hợp.';
    } else if (ledger.topics.isNotEmpty) {
      final TopicMasteryRecord weakest = ledger.topics.reduce(
        (TopicMasteryRecord a, TopicMasteryRecord b) =>
            a.accuracyPercent <= b.accuracyPercent ? a : b,
      );
      final String weakName = DiagnosticQuestion.cleanStudentUiText(
        weakest.topicTitleVi,
      );
      minhPrompt = weakest.accuracyPercent < 75
          ? 'Minh gợi ý: Ôn thêm chuyên đề "$weakName" (${weakest.accuracyPercent}%) để bứt tốc nhé.'
          : 'Minh gợi ý: Bạn đang vững chuyên đề "$weakName" — thử sức màn nâng cao ngay!';
    } else {
      minhPrompt =
          'Minh gợi ý: Làm 3 câu $subjName đầu tiên để mở lộ trình ôn tập sát lực học.';
    }

    return MasteryReadinessData(
      masteryPercent: pct,
      masteryBandVi: masteryBandForPercent(pct, practiced: practiced),
      challengeLevelVi: challengeLevelForPercent(pct, practiced: practiced),
      primarySubjectVi: subjName,
      minhBossPromptVi: minhPrompt,
      khoiPaceTipVi: buildKhoiPaceTip(
        hourOfDay: now.hour,
        masteryPercent: pct,
        openMistakesCount: openMistakes.length,
      ),
      hasPracticeData: practiced > 0,
    );
  }
}

class MasteryReadinessCard extends StatelessWidget {
  const MasteryReadinessCard({
    super.key,
    required this.data,
    this.onStartChallenge,
    this.actionLabel = 'Ôn ngay',
  });

  final MasteryReadinessData data;
  final VoidCallback? onStartChallenge;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final double ratio = (data.masteryPercent / 100.0).clamp(0.0, 1.0);
    final bool isWarmChallenge = data.challengeLevelVi == 'Khởi động';

    return MindClockCard(
      key: const ValueKey<String>('mastery-readiness-card'),
      padding: EdgeInsets.all(mc.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                'Độ vững kiến thức',
                style: mc.sectionTitleStyle.copyWith(fontSize: 17.5),
              ),
              MindClockStatusPill(
                key: const ValueKey<String>('mastery-challenge-pill'),
                label: 'Mức thử thách: ${data.challengeLevelVi}',
                accentWarm: isWarmChallenge,
              ),
            ],
          ),
          SizedBox(height: mc.space8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                '${data.masteryPercent}%',
                key: const ValueKey<String>('mastery-percent-text'),
                style: mc.screenTitleStyle.copyWith(
                  color: mc.primary,
                  fontSize: 28,
                ),
              ),
              SizedBox(width: mc.space8),
              Flexible(
                child: Text(
                  data.hasPracticeData
                      ? '${data.masteryBandVi} · ${data.primarySubjectVi}'
                      : 'Chưa có lượt luyện · ${data.primarySubjectVi}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mc.captionStyle.copyWith(
                    color: mc.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: mc.space8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: mc.outline.withValues(alpha: 0.35),
              color: data.masteryPercent >= 70 ? mc.primary : mc.sunrise,
            ),
          ),
          SizedBox(height: mc.space12),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(mc.space12),
            decoration: BoxDecoration(
              color: mc.sunriseSoft.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(mc.radiusControl),
              border: Border.all(color: mc.sunrise),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: MindClockIcon(
                    MindClockIconKind.arena,
                    size: 16,
                    color: mc.ink,
                  ),
                ),
                SizedBox(width: mc.space8),
                Expanded(
                  child: Text(
                    data.minhBossPromptVi,
                    key: const ValueKey<String>('mastery-minh-prompt'),
                    style: mc.captionStyle.copyWith(
                      color: mc.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: mc.space8),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(mc.space12),
            decoration: BoxDecoration(
              color: mc.primarySoft,
              borderRadius: BorderRadius.circular(mc.radiusControl),
              border: Border.all(color: mc.outline),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: MindClockIcon(
                    MindClockIconKind.clock,
                    size: 16,
                    color: mc.primary,
                  ),
                ),
                SizedBox(width: mc.space8),
                Expanded(
                  child: Text(
                    data.khoiPaceTipVi,
                    key: const ValueKey<String>('mastery-khoi-tip'),
                    style: mc.captionStyle.copyWith(color: mc.ink),
                  ),
                ),
              ],
            ),
          ),
          if (onStartChallenge != null) ...<Widget>[
            SizedBox(height: mc.space12),
            MindClockButton(
              key: const ValueKey<String>('mastery-start-challenge-btn'),
              label: actionLabel,
              icon: MindClockIconKind.book,
              variant: MindClockButtonVariant.secondary,
              expand: false,
              onPressed: onStartChallenge,
            ),
          ],
        ],
      ),
    );
  }
}
