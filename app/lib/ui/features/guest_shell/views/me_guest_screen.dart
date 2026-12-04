import 'package:flutter/material.dart';

import '../../../../data/debug/debug_fixture_community_repository.dart';
import '../../../../data/services/method_channel_media_picker_gateway.dart';
import '../../../../domain/models/community_models.dart';
import '../../../../domain/models/learning_progress_models.dart';
import '../../../../domain/models/personal_flow_models.dart';
import '../../../../domain/models/study_profile.dart';
import '../../../../domain/models/subject_catalog.dart';
import '../../../../domain/services/community_repository.dart';
import '../../../../domain/services/diagnostic_question_bank.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_avatar_view.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../community/views/commitment_group_sheet.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../../study_focus/views/study_community_sheet.dart';
import '../view_models/guest_workspace_view_model.dart';
import '../widgets/weekly_leaderboard_sheet.dart';
import 'app_settings_screen.dart';
import 'diagnostic_practice_sheet.dart';

enum _ProfileSubTab { all, badges, friends }

/// Trang cá nhân học sinh thiết kế chuẩn mạng xã hội hiện đại (kiểu Facebook Profile):
/// Ảnh bìa + Avatar tròn đè mép + Tên & Bio gọn + 2 nút hành động + Tab con + Xem nhanh thân thiện.
/// Toàn bộ Cài đặt kỹ thuật & Hệ thống được tách riêng sang màn `Menu & Cài đặt` (`☰`).
class MeGuestScreen extends StatefulWidget {
  const MeGuestScreen({
    super.key,
    required this.viewModel,
    required this.onEditProfileAndTimetable,
    required this.onResetGuestData,
    this.personalViewModel,
    this.communityRepository,
    this.mediaPickerGateway,
    this.onDeleteAccount,
    this.onRoomJoined,
  });

  final GuestWorkspaceViewModel viewModel;
  final PersonalFlowViewModel? personalViewModel;
  final CommunityRepository? communityRepository;
  final MediaPickerGateway? mediaPickerGateway;
  final VoidCallback onEditProfileAndTimetable;
  final VoidCallback onResetGuestData;
  final Future<void> Function()? onDeleteAccount;
  final ValueChanged<StudyRoomDetail>? onRoomJoined;

  @override
  State<MeGuestScreen> createState() => _MeGuestScreenState();
}

class _MeGuestScreenState extends State<MeGuestScreen> {
  _ProfileSubTab _subTab = _ProfileSubTab.all;
  bool _pickingAvatar = false;
  bool _syncingProfile = false;
  String? _avatarFeedbackVi;

  GuestWorkspaceViewModel get viewModel => widget.viewModel;
  PersonalFlowViewModel? get personalViewModel => widget.personalViewModel;

  Future<void> _syncRealProfileNow() async {
    final PersonalFlowViewModel? pvm = personalViewModel;
    if (pvm == null || !pvm.authSession.isAuthenticated || _syncingProfile) {
      return;
    }
    setState(() {
      _syncingProfile = true;
      _avatarFeedbackVi = null;
    });
    try {
      await pvm.refreshProgressAndHistory();
      final StudyProfile? remoteProfile =
          await pvm.fetchRemoteProfileIfSignedIn();
      if (remoteProfile != null &&
          (remoteProfile.selectedSubjectCodes.isNotEmpty ||
              remoteProfile.alias.isNotEmpty)) {
        final StudyProfile merged = viewModel.profile.copyWith(
          alias: remoteProfile.alias.isNotEmpty
              ? remoteProfile.alias
              : viewModel.profile.alias,
          avatarId: remoteProfile.avatarId.isNotEmpty
              ? remoteProfile.avatarId
              : viewModel.profile.avatarId,
          gradeLevel: remoteProfile.gradeLevel ?? viewModel.profile.gradeLevel,
          selectedSubjectCodes: remoteProfile.selectedSubjectCodes.isNotEmpty
              ? remoteProfile.selectedSubjectCodes
              : viewModel.profile.selectedSubjectCodes,
          goalLabel: remoteProfile.goalLabel.isNotEmpty
              ? remoteProfile.goalLabel
              : viewModel.profile.goalLabel,
        );
        await viewModel.saveStudyProfile(merged);
      } else if (viewModel.profile.selectedSubjectCodes.isNotEmpty ||
          viewModel.profile.alias.isNotEmpty) {
        await pvm.syncProfileToServer(viewModel.profile);
      }
      if (!mounted) return;
      setState(() => _avatarFeedbackVi = 'Đã đồng bộ trang cá nhân.');
    } catch (_) {
      if (!mounted) return;
      setState(() =>
          _avatarFeedbackVi = 'Đang lưu trên máy · sẽ đồng bộ khi có mạng.');
    } finally {
      if (mounted) setState(() => _syncingProfile = false);
    }
  }

  Future<void> _pickAvatarFromDevice() async {
    if (_pickingAvatar) return;
    setState(() {
      _pickingAvatar = true;
      _avatarFeedbackVi = null;
    });
    final MediaPickerGateway gateway =
        widget.mediaPickerGateway ?? MethodChannelMediaPickerGateway();
    final MediaPickResult res = await gateway.pickAvatarImage();
    if (!mounted) return;
    if (res.picked && res.localPath != null) {
      final StudyProfile next = viewModel.profile.copyWith(
        customAvatarPath: res.localPath,
      );
      await viewModel.saveStudyProfile(next);
      if (!mounted) return;
      setState(() {
        _pickingAvatar = false;
        _avatarFeedbackVi = 'Đã đổi ảnh đại diện mới.';
      });
      return;
    }
    setState(() {
      _pickingAvatar = false;
      if (!res.cancelled && res.errorMessageVi != null) {
        _avatarFeedbackVi = res.errorMessageVi;
      }
    });
  }

  Future<void> _clearCustomAvatar() async {
    final StudyProfile next = viewModel.profile.copyWith(
      clearCustomAvatarPath: true,
    );
    await viewModel.saveStudyProfile(next);
    if (!mounted) return;
    setState(() => _avatarFeedbackVi = 'Đã quay về avatar mặc định.');
  }

  Color _parseHexColor(String hex, Color fallback) {
    final String clean = hex.replaceFirst('#', '').trim();
    if (clean.length == 6) {
      final int? v = int.tryParse('FF$clean', radix: 16);
      if (v != null) return Color(v);
    }
    return fallback;
  }

  String _nextRankProgressVi(int xp, ProfileSeasonRank? rank) {
    final int? target = rank?.nextMinXp ??
        (xp < 100
            ? 100
            : (xp < 300 ? 300 : (xp < 700 ? 700 : (xp < 1500 ? 1500 : null))));
    if (target == null) return 'Đã đạt bậc cao nhất mùa này';
    final int remain = (target - xp).clamp(0, 99999);
    final String nextTierName = switch (target) {
      100 => 'Bạc',
      300 => 'Vàng',
      700 => 'Bạch Kim',
      _ => 'Học Bá',
    };
    return 'Còn $remain điểm lên bậc $nextTierName';
  }

  MindClockIconKind _stampIcon(String kind) => switch (kind) {
        'sunrise' => MindClockIconKind.sunrise,
        'book' => MindClockIconKind.book,
        _ => MindClockIconKind.flame,
      };

  void _openMenuAndSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppSettingsScreen(
          viewModel: viewModel,
          personalViewModel: personalViewModel,
          onEditProfileAndTimetable: widget.onEditProfileAndTimetable,
          onResetGuestData: widget.onResetGuestData,
          onDeleteAccount: widget.onDeleteAccount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final StudyProfile profile = viewModel.profile;
    final bool isAuthed = personalViewModel?.authSession.isAuthenticated ?? false;
    final String? email = personalViewModel?.authSession.email;
    final ProfileShowcase? showcase = personalViewModel?.profileShowcase;
    final ProgressSummary? progress = personalViewModel?.progressSummary;
    final int level = showcase?.level ?? progress?.level ?? 1;
    final int xp = showcase?.xp ?? progress?.xp ?? 0;
    final int streak = showcase?.streak ?? progress?.streak ?? 0;
    final int bestStreak = showcase?.bestStreak ?? progress?.bestStreak ?? 0;
    final String rankLabel =
        showcase?.seasonRank.labelVi ?? 'Đồng · Khởi hành';
    final Color rankColor = showcase != null
        ? _parseHexColor(showcase.seasonRank.frameColorHex, mc.sunrise)
        : mc.primary;
    final String titleVi =
        showcase?.equippedTitleVi ?? 'Bạn đồng hành MindClock';
    final String badgeId = showcase?.equippedBadgeId ?? 'tan_binh';
    final int earlyDays = showcase?.earlyBirdDaysThisWeek ?? 0;
    final String topSubjName = showcase?.topSubject.subjectNameVi ??
        (profile.selectedSubjectCodes.isNotEmpty
            ? SubjectCatalog.nameFor(profile.selectedSubjectCodes.first)
            : 'Toán');

    final List<ProfileStamp> stamps = showcase?.stamps ??
        <ProfileStamp>[
          ProfileStamp(
            id: 'streak',
            titleVi: 'Chuỗi ngày',
            valueVi: '$streak ngày',
            subtitleVi: 'Kỷ lục $bestStreak ngày',
            kind: 'flame',
          ),
          ProfileStamp(
            id: 'early_bird',
            titleVi: 'Dậy đúng giờ',
            valueVi: '$earlyDays/7 sáng',
            subtitleVi: 'Tuần này',
            kind: 'sunrise',
          ),
          ProfileStamp(
            id: 'top_subject',
            titleVi: 'Môn yêu thích',
            valueVi: topSubjName,
            subtitleVi: profile.gradeLevel ?? 'Lớp 11',
            kind: 'book',
          ),
        ];

    final String subjectsLine = profile.selectedSubjectCodes.isNotEmpty
        ? profile.selectedSubjectCodes.map(SubjectCatalog.nameFor).join(', ')
        : 'Toán, Ngữ Văn, Tiếng Anh';

    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: mc.space24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // 1. Thanh tiêu đề kiểu mạng xã hội + nút ☰ Menu & Cài đặt riêng
          Padding(
            padding: EdgeInsets.fromLTRB(
              mc.space16,
              mc.space12,
              mc.space16,
              mc.space8,
            ),
            child: Wrap(
              spacing: mc.space8,
              runSpacing: mc.space8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Trang cá nhân', style: mc.screenTitleStyle),
                    Text('Hồ sơ học sinh', style: mc.captionStyle),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (isAuthed)
                      IconButton(
                        key: const ValueKey<String>('me-sync-profile-now'),
                        tooltip: 'Đồng bộ ngay',
                        onPressed: _syncingProfile ? null : _syncRealProfileNow,
                        icon: Icon(Icons.sync_rounded, color: mc.primary),
                      ),
                    MindClockButton(
                      key: const ValueKey<String>('me-open-settings-btn'),
                      label: 'Menu & Cài đặt',
                      variant: MindClockButtonVariant.secondary,
                      expand: false,
                      onPressed: () => _openMenuAndSettings(context),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 2. Cover Photo + Avatar tròn đè mép chuẩn Facebook Profile
          Container(
            key: const ValueKey<String>('me-profile-summary-card'),
            color: mc.surface,
            padding: EdgeInsets.only(bottom: mc.space16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: double.infinity,
                  height: 174,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      // Ảnh bìa Quán Cafe Sáng ấm
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 132,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: <Color>[mc.primarySoft, mc.sunriseSoft],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: <Widget>[
                              Opacity(
                                opacity: 0.36,
                                child: Image.asset(
                                  'assets/cafe_v2/maps/cafe-main.png',
                                  fit: BoxFit.cover,
                                  filterQuality: FilterQuality.none,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                              Positioned(
                                top: 10,
                                right: 12,
                                child: MindClockStatusPill(
                                  key: const ValueKey<String>(
                                      'me-season-rank-pill'),
                                  label: rankLabel,
                                  accentWarm: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Avatar lớn + nút máy ảnh nhỏ góc dưới phải nằm trọn trong vùng hit-test
                      Positioned(
                        left: mc.space16,
                        bottom: 0,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: mc.surface,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: rankColor, width: 3.5),
                              ),
                              child: MindClockAvatarView(
                                avatarId: profile.avatarId,
                                customAvatarPath: profile.customAvatarPath,
                                size: 86,
                                selected: true,
                              ),
                            ),
                            Positioned(
                              right: -2,
                              bottom: 2,
                              child: Material(
                                color: mc.paper,
                                shape: CircleBorder(
                                  side: BorderSide(color: mc.outline),
                                ),
                                child: InkWell(
                                  key: const ValueKey<String>(
                                      'me-pick-avatar-btn'),
                                  customBorder: const CircleBorder(),
                                  onTap: _pickingAvatar
                                      ? null
                                      : _pickAvatarFromDevice,
                                  child: Padding(
                                    padding: const EdgeInsets.all(7),
                                    child: Icon(
                                      Icons.camera_alt_rounded,
                                      size: 17,
                                      color: mc.ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Tên, Bio học tập & 2 nút hành động ngang chuẩn FB
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: mc.space16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: mc.space8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            profile.alias.isNotEmpty
                                ? profile.alias
                                : 'Học sinh MindClock',
                            key: const ValueKey<String>('me-profile-alias'),
                            style: mc.screenTitleStyle,
                          ),
                          MindClockStatusPill(
                            key: const ValueKey<String>('me-level-pill'),
                            label: 'Cấp $level · $xp điểm',
                          ),
                          if (viewModel.profile.customAvatarPath != null)
                            ActionChip(
                              key: const ValueKey<String>('me-clear-avatar-btn'),
                              visualDensity: VisualDensity.compact,
                              label: const Text('Ảnh gốc'),
                              onPressed: _clearCustomAvatar,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAuthed
                            ? (email ?? 'Đã kết nối tài khoản đồng bộ')
                            : '${profile.gradeLevel ?? "Lớp 11"} · Chuỗi $streak ngày dậy sớm',
                        key: const ValueKey<String>('me-profile-account'),
                        style: mc.captionStyle,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Icon(
                              Icons.flag_rounded,
                              size: 17,
                              color: mc.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              profile.goalLabel.isNotEmpty
                                  ? profile.goalLabel
                                  : 'Dậy đúng giờ mỗi sáng & chinh phục kỳ thi THPT',
                              key: const ValueKey<String>('me-profile-goal'),
                              style: mc.bodyStyle,
                            ),
                          ),
                        ],
                      ),
                      if (_avatarFeedbackVi != null) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(_avatarFeedbackVi!, style: mc.captionStyle),
                      ],
                      const SizedBox(height: 14),

                      // 2 nút ngang kiểu [Thêm vào tin] [Chỉnh sửa trang cá nhân] (tự xếp dọc ở 320dp chữ 200%)
                      LayoutBuilder(
                        builder: (BuildContext ctx, BoxConstraints bc) {
                          final bool stackButtons = bc.maxWidth < 330 ||
                              MediaQuery.textScalerOf(ctx).scale(1) > 1.25;
                          final Widget btnTitle = MindClockButton(
                            key: const ValueKey<String>(
                                'me-customize-title-btn'),
                            label: 'Đổi Danh hiệu',
                            icon: MindClockIconKind.sunrise,
                            onPressed: () => _openTitleAndProfileCustomizer(
                              context,
                              profile: profile,
                              showcase: showcase,
                              isAuthed: isAuthed,
                            ),
                          );
                          final Widget btnEdit = MindClockButton(
                            key: const ValueKey<String>('me-edit-profile-top'),
                            label: 'Chỉnh sửa hồ sơ',
                            icon: MindClockIconKind.edit,
                            variant: MindClockButtonVariant.secondary,
                            onPressed: widget.onEditProfileAndTimetable,
                          );
                          if (stackButtons) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                btnTitle,
                                SizedBox(height: mc.space8),
                                btnEdit,
                              ],
                            );
                          }
                          return Row(
                            children: <Widget>[
                              Expanded(child: btnTitle),
                              SizedBox(width: mc.space8),
                              Expanded(child: btnEdit),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 14),

                      // Thanh Tab con kiểu FB: Tất cả | Huy hiệu | Bạn bè
                      Wrap(
                        spacing: mc.space8,
                        children: <Widget>[
                          ChoiceChip(
                            selected: _subTab == _ProfileSubTab.all,
                            selectedColor: mc.primarySoft,
                            label: Text('Tất cả', style: mc.chipLabelStyle),
                            onSelected: (_) =>
                                setState(() => _subTab = _ProfileSubTab.all),
                          ),
                          ChoiceChip(
                            selected: _subTab == _ProfileSubTab.badges,
                            selectedColor: mc.primarySoft,
                            label: Text('Huy hiệu', style: mc.chipLabelStyle),
                            onSelected: (_) =>
                                setState(() => _subTab = _ProfileSubTab.badges),
                          ),
                          ChoiceChip(
                            selected: _subTab == _ProfileSubTab.friends,
                            selectedColor: mc.primarySoft,
                            label: Text('Bạn bè', style: mc.chipLabelStyle),
                            onSelected: (_) =>
                                setState(() => _subTab = _ProfileSubTab.friends),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: mc.space12),

          // 3. Nội dung theo Tab con gọn đẹp, không từ ngữ kỹ thuật
          if (_subTab != _ProfileSubTab.friends) ...<Widget>[
            Padding(
              padding: EdgeInsets.symmetric(horizontal: mc.space16),
              child: _buildLearningMasteryAndMistakeCard(context, mc),
            ),
            SizedBox(height: mc.space12),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: mc.space16),
              child: MindClockCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text('Xem nhanh', style: mc.sectionTitleStyle),
                        TextButton(
                          onPressed: widget.onEditProfileAndTimetable,
                          child: const Text('Chỉnh sửa'),
                        ),
                      ],
                    ),
                    _QuickInfoRow(
                      icon: Icons.school_outlined,
                      text: 'Đang học ${profile.gradeLevel ?? "Lớp 11"}',
                    ),
                    _QuickInfoRow(
                      icon: Icons.menu_book_outlined,
                      text: 'Môn đang ôn: $subjectsLine',
                    ),
                    if (profile.selectedSubjectCodes.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: profile.selectedSubjectCodes
                            .map(
                              (String code) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: mc.primarySoft,
                                  borderRadius:
                                      BorderRadius.circular(mc.radiusChip),
                                  border: Border.all(color: mc.outline),
                                ),
                                child: Text(
                                  SubjectCatalog.nameFor(code),
                                  style: mc.chipLabelStyle,
                                ),
                              ),
                            )
                            .toList(growable: false),
                      ),
                      const SizedBox(height: 6),
                    ],
                    _QuickInfoRow(
                      icon: Icons.local_cafe_outlined,
                      text:
                          'Ví Quán Cafe: ${viewModel.cafeEconomy.cafeCoins} Xu',
                    ),
                    const SizedBox(height: 8),
                    // Danh hiệu đang đeo
                    Container(
                      padding: EdgeInsets.all(mc.space12),
                      decoration: BoxDecoration(
                        color: mc.sunriseSoft.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(mc.radiusControl),
                        border: Border.all(color: mc.sunrise),
                      ),
                      child: Row(
                        children: <Widget>[
                          Image.asset(
                            'assets/cafe_v2/badges/$badgeId.png',
                            key: const ValueKey<String>('me-equipped-badge-img'),
                            width: 38,
                            height: 38,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => MindClockIcon(
                              MindClockIconKind.sunrise,
                              size: 22,
                              color: mc.ink,
                            ),
                          ),
                          SizedBox(width: mc.space12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Danh hiệu: $titleVi',
                                  key: const ValueKey<String>(
                                      'me-equipped-title'),
                                  style: mc.bodyStrongStyle,
                                ),
                                Text(
                                  _nextRankProgressVi(xp, showcase?.seasonRank),
                                  key: const ValueKey<String>(
                                      'me-next-rank-hint'),
                                  style: mc.captionStyle,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: mc.space12),
                    // 3 ô Dấu ấn ngắn gọn
                    LayoutBuilder(
                      builder:
                          (BuildContext context, BoxConstraints constraints) {
                        final double itemWidth = constraints.maxWidth >= 320
                            ? (constraints.maxWidth - mc.space8 * 2) / 3
                            : constraints.maxWidth;
                        return Wrap(
                          spacing: mc.space8,
                          runSpacing: mc.space8,
                          children: stamps
                              .map(
                                (ProfileStamp s) => SizedBox(
                                  width: itemWidth,
                                  child: Container(
                                    key: ValueKey<String>('me-stamp-${s.id}'),
                                    padding: EdgeInsets.all(mc.space8),
                                    decoration: BoxDecoration(
                                      color: mc.paper,
                                      borderRadius: BorderRadius.circular(
                                          mc.radiusControl),
                                      border: Border.all(color: mc.outline),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Row(
                                          children: <Widget>[
                                            MindClockIcon(
                                              _stampIcon(s.kind),
                                              size: 14,
                                              color: mc.primary,
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                s.titleVi,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: mc.captionStyle,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(s.valueVi,
                                            style: mc.bodyStrongStyle),
                                        Text(s.subtitleVi,
                                            style: mc.captionStyle),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                        );
                      },
                    ),
                    if (showcase != null &&
                        showcase.groups.isNotEmpty) ...<Widget>[
                      SizedBox(height: mc.space12),
                      Wrap(
                        spacing: mc.space8,
                        runSpacing: mc.space8,
                        children: showcase.groups
                            .map(
                              (ProfileShowcaseGroupItem g) => Container(
                                key: ValueKey<String>('me-group-chip-${g.id}'),
                                padding: EdgeInsets.symmetric(
                                  horizontal: mc.space12,
                                  vertical: mc.space8,
                                ),
                                decoration: BoxDecoration(
                                  color: mc.primarySoft,
                                  borderRadius:
                                      BorderRadius.circular(mc.radiusChip),
                                  border: Border.all(color: mc.outline),
                                ),
                                child: Text(
                                  '${g.name} · ${g.streakDays} ngày (${g.memberCount}/${g.maxMembers})',
                                  style: mc.captionStyle.copyWith(color: mc.ink),
                                ),
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],

          if (_subTab == _ProfileSubTab.badges) ...<Widget>[
            SizedBox(height: mc.space12),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: mc.space16),
              child: MindClockCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Bộ sưu tập Huy hiệu', style: mc.sectionTitleStyle),
                    SizedBox(height: mc.space8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: (showcase?.availableBadges ??
                              ProfileShowcase.defaultBadgeOptions)
                          .map(
                            (ProfileBadgeOption b) => Container(
                              width: 100,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: mc.paper,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: b.id == badgeId
                                      ? mc.sunrise
                                      : mc.outline,
                                ),
                              ),
                              child: Column(
                                children: <Widget>[
                                  Image.asset(
                                    b.flutterAssetPath,
                                    width: 44,
                                    height: 44,
                                    errorBuilder: (_, __, ___) =>
                                        const SizedBox(height: 44),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    b.nameVi,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: mc.captionStyle,
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (_subTab != _ProfileSubTab.badges) ...<Widget>[
            SizedBox(height: mc.space12),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: mc.space16),
              child: MindClockCard(
                key: const ValueKey<String>('me-community-card'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text('Bạn bè & Thi đua', style: mc.sectionTitleStyle),
                        TextButton(
                          key: const ValueKey<String>('me-open-community-hub'),
                          onPressed: () async {
                            final String? owner =
                                personalViewModel?.authSession.ownerScopeKey;
                            final CommunityRepository repo =
                                widget.communityRepository ??
                                    DebugFixtureCommunityRepository();
                            final StudyRoomDetail? room =
                                await showStudyCommunityHub(
                              context: context,
                              repository: repo,
                              currentProfile: viewModel.profile,
                            );
                            if (room != null &&
                                mounted &&
                                owner ==
                                    personalViewModel
                                        ?.authSession.ownerScopeKey) {
                              widget.onRoomJoined?.call(room);
                            }
                          },
                          child: const Text('Xem tất cả'),
                        ),
                      ],
                    ),
                    Text(
                      'Kết bạn cùng khối lớp, vào nhóm giữ chuỗi dậy sớm và so tài bảng xếp hạng tuần.',
                      style: mc.captionStyle,
                    ),
                    SizedBox(height: mc.space12),
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: mc.space8,
                      children: <Widget>[
                        if (personalViewModel != null)
                          MindClockButton(
                            key: const ValueKey<String>(
                                'me-open-weekly-leaderboard-btn'),
                            label: 'Bảng xếp hạng tuần',
                            icon: MindClockIconKind.sunrise,
                            variant: MindClockButtonVariant.secondary,
                            expand: false,
                            onPressed: () => showWeeklyLeaderboardSheet(
                              context: context,
                              viewModel: personalViewModel!,
                              initialSubjectCode:
                                  profile.selectedSubjectCodes.isNotEmpty
                                      ? profile.selectedSubjectCodes.first
                                      : 'TOAN',
                            ),
                          ),
                        MindClockButton(
                          key: const ValueKey<String>(
                              'me-open-commitment-group'),
                          label: 'Nhóm giữ chuỗi & Pet',
                          icon: MindClockIconKind.shield,
                          variant: MindClockButtonVariant.secondary,
                          expand: false,
                          onPressed: () => showCommitmentGroupSheet(
                            context: context,
                            repository: widget.communityRepository ??
                                DebugFixtureCommunityRepository(),
                          ),
                        ),
                        MindClockButton(
                          key: const ValueKey<String>(
                              'me-preview-public-profile'),
                          label: 'Xem trang công khai',
                          icon: MindClockIconKind.user,
                          variant: MindClockButtonVariant.subtle,
                          expand: false,
                          onPressed: () {
                            final CommunityRepository repo =
                                widget.communityRepository ??
                                    DebugFixtureCommunityRepository();
                            showPublicStudentProfileDialog(
                              context: context,
                              profile: PublicStudentProfile(
                                userId:
                                    personalViewModel?.authSession.uid ?? 'self',
                                alias: profile.alias.isNotEmpty
                                    ? profile.alias
                                    : 'Học sinh MindClock',
                                avatarId: profile.avatarId,
                                gradeLevel: profile.gradeLevel ?? 'Lớp 11',
                                selectedSubjects: profile.selectedSubjectCodes,
                                goalLabel: profile.goalLabel,
                                studyLevel: 'exam_prep',
                                studyLevelLabelVi: 'Đang ôn thi',
                                friendStatus: 'self',
                              ),
                              repository: repo,
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openTitleAndProfileCustomizer(
    BuildContext context, {
    required StudyProfile profile,
    required ProfileShowcase? showcase,
    required bool isAuthed,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.mc.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.mc.radiusPaper),
        ),
      ),
      builder: (BuildContext sheetContext) {
        return _TitleAndBadgeCustomizerSheet(
          initialAlias: profile.alias,
          initialGoal: profile.goalLabel,
          initialGrade: profile.gradeLevel ?? 'Lớp 11',
          initialTitleId: showcase?.equippedTitleId ?? 'auto',
          initialBadgeId: showcase?.equippedBadgeId ?? 'tan_binh',
          titles: showcase?.availableTitles ??
              ProfileShowcase.defaultTitleOptions,
          badges: showcase?.availableBadges ??
              ProfileShowcase.defaultBadgeOptions,
          isAuthed: isAuthed,
          onSave: ({
            required String alias,
            required String goalLabel,
            required String gradeLevel,
            required String titleId,
            required String badgeId,
          }) async {
            final StudyProfile nextProfile = profile.copyWith(
              alias: alias.isNotEmpty ? alias : profile.alias,
              goalLabel: goalLabel,
              gradeLevel: gradeLevel,
            );
            await viewModel.saveStudyProfile(nextProfile);
            if (isAuthed && personalViewModel != null) {
              return personalViewModel!.updateProfileCustomization(
                alias: alias,
                goalLabel: goalLabel,
                gradeLevel: gradeLevel,
                equippedTitleId: titleId,
                equippedBadgeId: badgeId,
              );
            }
            return true;
          },
        );
      },
    );
  }

  Widget _buildLearningMasteryAndMistakeCard(
    BuildContext context,
    MindClockTheme mc,
  ) {
    final LearningProgressLedger ledger = viewModel.learningLedger;
    final List<MistakeNotebookEntry> openMistakes = ledger.unresolvedMistakes;

    Widget buildStatTile({
      required String keyId,
      required String labelVi,
      required String valueVi,
      bool highlight = false,
    }) {
      return Container(
        key: ValueKey<String>(keyId),
        padding: EdgeInsets.all(mc.space12),
        decoration: BoxDecoration(
          color: highlight ? mc.primarySoft : mc.paper,
          borderRadius: BorderRadius.circular(mc.radiusControl),
          border: Border.all(color: highlight ? mc.primary : mc.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              valueVi,
              style: mc.sectionTitleStyle.copyWith(
                fontSize: 21,
                color: highlight ? mc.primary : mc.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              labelVi,
              style: mc.bodyStyle.copyWith(fontSize: 14),
            ),
          ],
        ),
      );
    }

    return MindClockCard(
      key: const ValueKey<String>('me-learning-mastery-card'),
      highlighted: true,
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
                'Đã luyện tập & Học được những gì',
                style: mc.sectionTitleStyle.copyWith(fontSize: 19),
              ),
              MindClockButton(
                key: const ValueKey<String>('me-open-diagnostic-btn'),
                label: 'Rèn luyện thêm',
                icon: MindClockIconKind.book,
                variant: MindClockButtonVariant.secondary,
                expand: false,
                onPressed: () => showDiagnosticPracticeSheet(
                  context: context,
                  workspaceViewModel: viewModel,
                  personalViewModel: personalViewModel,
                ),
              ),
            ],
          ),
          SizedBox(height: mc.space12),
          LayoutBuilder(
            builder: (BuildContext ctx, BoxConstraints bc) {
              final double tileW = bc.maxWidth >= 300
                  ? (bc.maxWidth - mc.space8) / 2
                  : bc.maxWidth;
              return Wrap(
                spacing: mc.space8,
                runSpacing: mc.space8,
                children: <Widget>[
                  SizedBox(
                    width: tileW,
                    child: buildStatTile(
                      keyId: 'me-stat-practiced',
                      labelVi: 'Câu đã rèn luyện',
                      valueVi: '${ledger.totalPracticed} câu',
                      highlight: true,
                    ),
                  ),
                  SizedBox(
                    width: tileW,
                    child: buildStatTile(
                      keyId: 'me-stat-accuracy',
                      labelVi: 'Độ chính xác',
                      valueVi: '${ledger.accuracyPercent}%',
                    ),
                  ),
                  SizedBox(
                    width: tileW,
                    child: buildStatTile(
                      keyId: 'me-stat-focus-mins',
                      labelVi: 'Phút tập trung MindClock',
                      valueVi: '${ledger.focusMinutes} phút',
                    ),
                  ),
                  SizedBox(
                    width: tileW,
                    child: buildStatTile(
                      keyId: 'me-stat-fixed-mistakes',
                      labelVi: 'Lỗi sai đã khắc phục',
                      valueVi: '${ledger.resolvedMistakeCount} lỗi',
                      highlight: ledger.resolvedMistakeCount > 0,
                    ),
                  ),
                ],
              );
            },
          ),
          SizedBox(height: mc.space16),
          Text(
            'Chuyên đề đã học (${ledger.masteredTopicCount}/${ledger.topics.length} vững):',
            style: mc.bodyStrongStyle.copyWith(fontSize: 16),
          ),
          SizedBox(height: mc.space8),
          if (ledger.topics.isEmpty)
            Text(
              'Chưa có chuyên đề nào được ghi nhận — hãy bấm "Rèn luyện thêm" để kiểm tra 3 câu đầu tiên nhé!',
              style: mc.bodyStyle.copyWith(color: mc.inkMuted),
            )
          else
            for (final TopicMasteryRecord topic in ledger.topics.take(6))
              Container(
                key: ValueKey<String>('me-topic-row-${topic.topicId}'),
                margin: EdgeInsets.only(bottom: mc.space8),
                padding: EdgeInsets.all(mc.space12),
                decoration: BoxDecoration(
                  color: mc.paper,
                  borderRadius: BorderRadius.circular(mc.radiusControl),
                  border: Border.all(
                    color: topic.isMastered ? mc.primary : mc.outline,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          '${DiagnosticQuestionBank.subjectLabelOf(topic.subjectCode)} · ${topic.topicTitleVi}',
                          style: mc.bodyStrongStyle.copyWith(fontSize: 15),
                        ),
                        MindClockStatusPill(
                          label:
                              '${topic.statusLabelVi} (${topic.correctCount}/${topic.attemptsCount})',
                          accentWarm: !topic.isMastered,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: (topic.accuracyPercent / 100.0).clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: mc.outline.withValues(alpha: 0.3),
                        color: topic.isMastered ? mc.primary : mc.sunrise,
                      ),
                    ),
                  ],
                ),
              ),
          if (openMistakes.isNotEmpty) ...<Widget>[
            SizedBox(height: mc.space12),
            Text(
              'Sổ tay Lỗi sai cần sửa (${openMistakes.length}):',
              style: mc.bodyStrongStyle.copyWith(
                fontSize: 16,
                color: mc.error,
              ),
            ),
            SizedBox(height: mc.space8),
            for (final MistakeNotebookEntry m in openMistakes.take(4))
              Container(
                key: ValueKey<String>('me-mistake-row-${m.questionId}'),
                margin: EdgeInsets.only(bottom: mc.space8),
                padding: EdgeInsets.all(mc.space12),
                decoration: BoxDecoration(
                  color: mc.sunriseSoft,
                  borderRadius: BorderRadius.circular(mc.radiusControl),
                  border: Border.all(color: mc.sunrise),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${DiagnosticQuestionBank.subjectLabelOf(m.subjectCode)} · ${m.topicTitleVi}',
                      style: mc.bodyStrongStyle.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      m.detectedMisconceptionVi,
                      style: mc.bodyStyle.copyWith(fontSize: 14, height: 1.35),
                    ),
                    SizedBox(height: mc.space8),
                    MindClockButton(
                      key: ValueKey<String>('me-fix-mistake-${m.questionId}'),
                      label: 'Luyện sửa lỗi này (+5 Xu)',
                      icon: MindClockIconKind.check,
                      expand: false,
                      onPressed: () => showDiagnosticPracticeSheet(
                        context: context,
                        workspaceViewModel: viewModel,
                        personalViewModel: personalViewModel,
                        focusMistakeQuestionIds: <String>[m.questionId],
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
}

class _QuickInfoRow extends StatelessWidget {
  const _QuickInfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20, color: mc.inkMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: mc.bodyStyle),
          ),
        ],
      ),
    );
  }
}

class _TitleAndBadgeCustomizerSheet extends StatefulWidget {
  const _TitleAndBadgeCustomizerSheet({
    required this.initialAlias,
    required this.initialGoal,
    required this.initialGrade,
    required this.initialTitleId,
    required this.initialBadgeId,
    required this.titles,
    required this.badges,
    required this.isAuthed,
    required this.onSave,
  });

  final String initialAlias;
  final String initialGoal;
  final String initialGrade;
  final String initialTitleId;
  final String initialBadgeId;
  final List<ProfileTitleOption> titles;
  final List<ProfileBadgeOption> badges;
  final bool isAuthed;
  final Future<bool> Function({
    required String alias,
    required String goalLabel,
    required String gradeLevel,
    required String titleId,
    required String badgeId,
  }) onSave;

  @override
  State<_TitleAndBadgeCustomizerSheet> createState() =>
      _TitleAndBadgeCustomizerSheetState();
}

class _TitleAndBadgeCustomizerSheetState
    extends State<_TitleAndBadgeCustomizerSheet> {
  late final TextEditingController _aliasCtrl;
  late final TextEditingController _goalCtrl;
  late String _grade;
  late String _titleId;
  late String _badgeId;
  bool _saving = false;
  String? _errorVi;

  @override
  void initState() {
    super.initState();
    _aliasCtrl = TextEditingController(text: widget.initialAlias);
    _goalCtrl = TextEditingController(text: widget.initialGoal);
    _grade = widget.initialGrade;
    _titleId = widget.initialTitleId;
    _badgeId = widget.initialBadgeId;
  }

  @override
  void dispose() {
    _aliasCtrl.dispose();
    _goalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final ProfileTitleOption selectedTitle = widget.titles.firstWhere(
      (ProfileTitleOption t) => t.id == _titleId,
      orElse: () => widget.titles.first,
    );
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: mc.space20,
          right: mc.space20,
          top: mc.space16,
          bottom: MediaQuery.viewInsetsOf(context).bottom + mc.space20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Chỉnh nhanh Trang cá nhân & Danh hiệu',
                  style: mc.sectionTitleStyle),
              SizedBox(height: mc.space12),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(mc.space12),
                decoration: BoxDecoration(
                  color: mc.sunriseSoft.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(mc.radiusControl),
                  border: Border.all(color: mc.sunrise),
                ),
                child: Row(
                  children: <Widget>[
                    Image.asset(
                      'assets/cafe_v2/badges/$_badgeId.png',
                      width: 40,
                      height: 40,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => MindClockIcon(
                        MindClockIconKind.sunrise,
                        color: mc.ink,
                        size: 26,
                      ),
                    ),
                    SizedBox(width: mc.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            _aliasCtrl.text.trim().isNotEmpty
                                ? _aliasCtrl.text.trim()
                                : 'Học sinh MindClock',
                            style: mc.bodyStrongStyle,
                          ),
                          Text(selectedTitle.labelVi, style: mc.captionStyle),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: mc.space12),
              TextField(
                key: const ValueKey<String>('customizer-alias-input'),
                controller: _aliasCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Tên hiển thị',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: mc.space12),
              TextField(
                key: const ValueKey<String>('customizer-goal-input'),
                controller: _goalCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tiểu sử / Mục tiêu học tập',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: mc.space12),
              Text('Khối lớp', style: mc.bodyStrongStyle),
              SizedBox(height: mc.space8),
              Wrap(
                spacing: mc.space8,
                runSpacing: mc.space8,
                children: <String>['Lớp 10', 'Lớp 11', 'Lớp 12']
                    .map(
                      (String g) => ChoiceChip(
                        label: Text(g),
                        selected: _grade == g,
                        onSelected: (_) => setState(() => _grade = g),
                      ),
                    )
                    .toList(growable: false),
              ),
              SizedBox(height: mc.space12),
              Text('Chọn Danh hiệu', style: mc.bodyStrongStyle),
              SizedBox(height: mc.space8),
              Wrap(
                spacing: mc.space8,
                runSpacing: mc.space8,
                children: widget.titles.map((ProfileTitleOption t) {
                  final bool isSel = _titleId == t.id;
                  return ChoiceChip(
                    key: ValueKey<String>('customizer-title-${t.id}'),
                    label: Text(t.unlocked ? t.labelVi : '🔒 ${t.labelVi}'),
                    selected: isSel,
                    onSelected: t.unlocked
                        ? (_) => setState(() {
                              _titleId = t.id;
                              _errorVi = null;
                            })
                        : (_) => setState(() {
                              _errorVi =
                                  'Chưa mở khóa "${t.labelVi}": ${t.unlockRuleVi}';
                            }),
                  );
                }).toList(growable: false),
              ),
              SizedBox(height: mc.space12),
              Text('Chọn Huy hiệu', style: mc.bodyStrongStyle),
              SizedBox(height: mc.space8),
              Wrap(
                spacing: mc.space8,
                runSpacing: mc.space8,
                children: widget.badges.map((ProfileBadgeOption b) {
                  final bool isSel = _badgeId == b.id;
                  return ChoiceChip(
                    key: ValueKey<String>('customizer-badge-${b.id}'),
                    avatar: Image.asset(
                      b.flutterAssetPath,
                      width: 24,
                      height: 24,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                    label: Text(b.unlocked ? b.nameVi : '🔒 ${b.nameVi}'),
                    selected: isSel,
                    onSelected: b.unlocked
                        ? (_) => setState(() {
                              _badgeId = b.id;
                              _errorVi = null;
                            })
                        : (_) => setState(() {
                              _errorVi =
                                  'Chưa mở khóa "${b.nameVi}": ${b.unlockRuleVi}';
                            }),
                  );
                }).toList(growable: false),
              ),
              if (_errorVi != null) ...<Widget>[
                SizedBox(height: mc.space8),
                MindClockNoticeBanner(message: _errorVi!, isWarm: true),
              ],
              SizedBox(height: mc.space16),
              MindClockButton(
                key: const ValueKey<String>('customizer-save-btn'),
                label: _saving ? 'Đang lưu...' : 'Lưu thay đổi',
                onPressed: _saving
                    ? null
                    : () async {
                        setState(() => _saving = true);
                        final NavigatorState navigator = Navigator.of(context);
                        final bool ok = await widget.onSave(
                          alias: _aliasCtrl.text.trim(),
                          goalLabel: _goalCtrl.text.trim(),
                          gradeLevel: _grade,
                          titleId: _titleId,
                          badgeId: _badgeId,
                        );
                        if (!mounted) return;
                        setState(() => _saving = false);
                        if (ok) {
                          navigator.pop();
                        } else {
                          setState(() => _errorVi =
                              'Không lưu được lên máy chủ. Vui lòng thử lại.');
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
