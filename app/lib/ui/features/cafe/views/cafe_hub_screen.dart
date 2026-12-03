import 'package:flutter/widgets.dart';

import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/models/study_focus_models.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../study_focus/view_models/study_focus_view_model.dart';

/// Tab `Quán Cafe` (`V2-01`): cổng bước vào không gian học cafe (chờ nhúng Unity 2D URP ở `V2-04`).
///
/// Bảo toàn mọi đồng hồ tập trung đang chạy và hiển thị nhanh cài đặt đồ họa/FPS hiện tại.
class CafeHubScreen extends StatelessWidget {
  const CafeHubScreen({
    super.key,
    required this.cafeSettings,
    this.studyViewModel,
    this.onOpenStudySpace,
    this.onOpenSettingsTab,
  });

  final CafeGraphicsSettings cafeSettings;
  final StudyFocusViewModel? studyViewModel;
  final VoidCallback? onOpenStudySpace;
  final VoidCallback? onOpenSettingsTab;

  String _qualityLabelVi(String q) => switch (q) {
        'low' => 'Thấp',
        'high' => 'Cao',
        _ => 'Trung bình',
      };

  String _characterLabelVi(String id) =>
      id == 'gia-huy' ? 'Gia Huy (Nam)' : 'An Nhiên (Nữ)';

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final StudyFocusSessionSnapshot? activeStudy =
        studyViewModel?.activeSnapshot;
    final bool hasOngoingTimer =
        activeStudy != null && activeStudy.status.isOngoing;

    return SingleChildScrollView(
      key: const ValueKey<String>('cafe-hub-screen'),
      padding: EdgeInsets.all(mc.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text('Quán Cafe MindClock', style: mc.screenTitleStyle),
              MindClockStatusPill(
                label:
                    '${_qualityLabelVi(cafeSettings.graphicsQuality)} · ${cafeSettings.targetFps} FPS',
                accentWarm: false,
              ),
            ],
          ),
          SizedBox(height: mc.space8),
          Text(
            'Học một mình, ghép bàn cùng bạn bè và hỏi bài 10+ NPC theo môn THPT/ĐGNL.',
            style: mc.captionStyle,
          ),
          SizedBox(height: mc.space16),
          MindClockCard(
            highlighted: hasOngoingTimer,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    MindClockIcon(MindClockIconKind.book, color: mc.primary),
                    SizedBox(width: mc.space8),
                    Expanded(
                      child: Text(
                        hasOngoingTimer
                            ? 'Phiên học đang mở: ${activeStudy.taskTitle}'
                            : 'Vào bàn học & Đồng hồ tập trung',
                        style: mc.sectionTitleStyle,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: mc.space8),
                Text(
                  hasOngoingTimer
                      ? 'Trạng thái: ${activeStudy.status == StudyFocusStatus.interrupted ? "Tạm gián đoạn" : "Đang chạy"} · Mở lại ngay mà không mất thời gian đã học.'
                      : 'Chọn nhịp Học ngắt quãng (25p) hoặc Chuyên sâu, kèm ghép phòng học mở theo môn.',
                  style: mc.bodyStyle,
                ),
                SizedBox(height: mc.space12),
                MindClockButton(
                  key: const ValueKey<String>('cafe-open-study-space'),
                  label: hasOngoingTimer
                      ? 'Quay lại đồng hồ đang học'
                      : 'Vào Quán Cafe & Bắt đầu học',
                  icon: MindClockIconKind.play,
                  onPressed: onOpenStudySpace,
                ),
              ],
            ),
          ),
          SizedBox(height: mc.space16),
          MindClockCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Nhân vật & Khung hình 2D', style: mc.sectionTitleStyle),
                SizedBox(height: mc.space8),
                Text(
                  'Nhân vật đang chọn: ${_characterLabelVi(cafeSettings.cafeCharacterId)}',
                  style: mc.bodyStyle,
                ),
                SizedBox(height: mc.space4),
                Text(
                  'Cấu hình hiển thị: ${_qualityLabelVi(cafeSettings.graphicsQuality)} · ${cafeSettings.targetFps} FPS${cafeSettings.reduceMotion ? " · Giảm chuyển động" : ""}',
                  style: mc.captionStyle,
                ),
                SizedBox(height: mc.space12),
                const MindClockNoticeBanner(
                  message:
                      'Cảnh quán Cafe 2D màn hình ngang (Unity 2D) sẽ gắn trực tiếp vào tab này ở bản nâng cấp V2-04. Trong lúc này bạn vẫn mở đồng hồ tập trung và phòng bạn bè đầy đủ bên trên.',
                  isWarm: false,
                ),
                if (onOpenSettingsTab != null) ...<Widget>[
                  SizedBox(height: mc.space12),
                  MindClockButton(
                    key: const ValueKey<String>('cafe-open-settings-tab'),
                    label: 'Đổi đồ họa, FPS & nhân vật ở tab Tôi',
                    icon: MindClockIconKind.user,
                    variant: MindClockButtonVariant.secondary,
                    onPressed: onOpenSettingsTab,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
