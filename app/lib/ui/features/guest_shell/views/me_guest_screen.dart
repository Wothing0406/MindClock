import 'package:flutter/material.dart';

import '../../../../data/debug/debug_fixture_community_repository.dart';
import '../../../../data/services/method_channel_media_picker_gateway.dart';
import '../../../../domain/models/alarm_config.dart';
import '../../../../domain/models/community_models.dart';
import '../../../../domain/models/personal_flow_models.dart';
import '../../../../domain/models/study_profile.dart';
import '../../../../domain/models/subject_catalog.dart';
import '../../../../domain/services/alarm_scheduler_service.dart';
import '../../../../domain/services/community_repository.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_avatar_view.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../cafe/views/cafe_game_settings_panel.dart';
import '../../cafe/views/cafe_quest_and_pact_sheet.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../../personal_flow/views/account_auth_card.dart';
import '../../personal_flow/views/profile_progress_card.dart';
import '../../community/views/commitment_group_sheet.dart';
import '../../study_focus/views/study_community_sheet.dart';
import '../view_models/guest_workspace_view_model.dart';
import '../widgets/weekly_leaderboard_sheet.dart';

/// Tab Tôi: Hồ sơ học sinh, cộng đồng bạn học, đồng bộ tài khoản & quyền báo thức OS.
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

enum _MeSettingsScope { all, appOnly, gameOnly }

class _MeGuestScreenState extends State<MeGuestScreen> {
  bool _confirmingDeleteAccount = false;
  bool _deletingAccount = false;
  bool _pickingAvatar = false;
  bool _syncingProfile = false;
  _MeSettingsScope _settingsScope = _MeSettingsScope.all;
  String? _avatarFeedbackVi;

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
      final remoteTimetable = await pvm.fetchRemoteTimetableIfSignedIn();
      if (remoteTimetable != null &&
          viewModel.timetable.days.every((d) => d.entries.isEmpty)) {
        await viewModel.replaceEntireTimetable(remoteTimetable);
      }
      if (!mounted) return;
      setState(() {
        _avatarFeedbackVi = 'Đã đồng bộ hồ sơ & tiến độ.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _avatarFeedbackVi =
            'Chưa đồng bộ được lúc này. Dữ liệu trên thiết bị vẫn an toàn.';
      });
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
        _avatarFeedbackVi = 'Đã cập nhật ảnh đại diện từ máy.';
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
    setState(() {
      _avatarFeedbackVi = 'Đã chuyển về avatar minh họa MindClock.';
    });
  }

  GuestWorkspaceViewModel get viewModel => widget.viewModel;
  PersonalFlowViewModel? get personalViewModel => widget.personalViewModel;
  VoidCallback get onEditProfileAndTimetable =>
      widget.onEditProfileAndTimetable;
  VoidCallback get onResetGuestData => widget.onResetGuestData;

  String _permissionLabel(OsPermissionState state) {
    switch (state) {
      case OsPermissionState.granted:
        return 'Đã cấp';
      case OsPermissionState.denied:
        return 'Chưa cấp';
      case OsPermissionState.unknown:
        return 'Chưa kiểm tra';
    }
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
    if (target == null) return 'Đã đạt Hạng tối đa mùa này';
    final int remain = (target - xp).clamp(0, 99999);
    final String nextTierName = switch (target) {
      100 => 'Bạc',
      300 => 'Vàng',
      700 => 'Bạch Kim',
      _ => 'Học Bá',
    };
    return 'Còn $remain EXP lên hạng $nextTierName ($target EXP)';
  }

  MindClockIconKind _stampIcon(String kind) {
    switch (kind) {
      case 'sunrise':
        return MindClockIconKind.sunrise;
      case 'book':
        return MindClockIconKind.book;
      default:
        return MindClockIconKind.flame;
    }
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final AlarmPermissionSnapshot perms = viewModel.permissionSnapshot;
    final StudyProfile profile = viewModel.profile;
    final bool isAuthed = personalViewModel?.authSession.isAuthenticated ?? false;
    final String? email = personalViewModel?.authSession.email;
    final int enabledAlarms =
        viewModel.alarms.where((AlarmConfig a) => a.enabled).length;
    final int weeklyPeriods = viewModel.timetable.days
        .fold<int>(0, (int sum, d) => sum + d.entries.length);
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
        : mc.sunrise;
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
            titleVi: 'Chuỗi bền bỉ',
            valueVi: '$streak ngày',
            subtitleVi: 'Kỷ lục $bestStreak ngày',
            kind: 'flame',
          ),
          ProfileStamp(
            id: 'early_bird',
            titleVi: 'Dậy sớm tuần',
            valueVi: '$earlyDays/7 ngày',
            subtitleVi: 'Hoàn thành thử thách sáng',
            kind: 'sunrise',
          ),
          ProfileStamp(
            id: 'top_subject',
            titleVi: 'Sở trường',
            valueVi: 'Môn $topSubjName',
            subtitleVi: profile.gradeLevel ?? 'Lớp 11',
            kind: 'book',
          ),
        ];

    return SingleChildScrollView(
      padding: EdgeInsets.all(mc.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(AppStrings.navMe, style: mc.screenTitleStyle),
          SizedBox(height: mc.space12),
          MindClockCard(
            key: const ValueKey<String>('me-profile-summary-card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Cover banner phong cách sổ tay bình minh + khung rank avatar (T085)
                Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Container(
                      width: double.infinity,
                      height: 82,
                      padding: EdgeInsets.all(mc.space12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: <Color>[mc.primarySoft, mc.sunriseSoft],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(mc.radiusControl),
                        border: Border.all(color: mc.outline),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              'Hồ sơ học sinh',
                              style: mc.captionStyle.copyWith(
                                color: mc.ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          SizedBox(width: mc.space8),
                          Flexible(
                            child: Wrap(
                              spacing: mc.space8,
                              runSpacing: mc.space4,
                              alignment: WrapAlignment.end,
                              children: <Widget>[
                                MindClockStatusPill(
                                  key: const ValueKey<String>(
                                      'me-season-rank-pill'),
                                  label: rankLabel,
                                  accentWarm: true,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: mc.space12,
                      bottom: -24,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: mc.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: rankColor, width: 3.5),
                        ),
                        child: MindClockAvatarView(
                          avatarId: profile.avatarId,
                          customAvatarPath: profile.customAvatarPath,
                          size: 64,
                          selected: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      profile.alias.isNotEmpty
                          ? profile.alias
                          : 'Học sinh MindClock',
                      key: const ValueKey<String>('me-profile-alias'),
                      style: mc.sectionTitleStyle,
                    ),
                    MindClockStatusPill(
                      key: const ValueKey<String>('me-level-pill'),
                      label: 'Lv.$level · $xp EXP',
                    ),
                  ],
                ),
                SizedBox(height: mc.space4 / 2),
                Text(
                  isAuthed
                      ? (email ?? personalViewModel!.authSession.uid ?? 'Đã xác thực')
                      : 'Đăng nhập ở thẻ bên dưới để đồng bộ đa thiết bị',
                  key: const ValueKey<String>('me-profile-account'),
                  style: mc.captionStyle,
                ),
                SizedBox(height: mc.space8),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: mc.space12,
                    vertical: mc.space8,
                  ),
                  decoration: BoxDecoration(
                    color: mc.sunriseSoft.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(mc.radiusControl),
                    border: Border.all(color: mc.sunrise),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          ClipRRect(
                            borderRadius:
                                BorderRadius.circular(mc.radiusChip),
                            child: Image.asset(
                              'assets/cafe_v2/badges/$badgeId.png',
                              key: const ValueKey<String>(
                                  'me-equipped-badge-img'),
                              width: 38,
                              height: 38,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => MindClockIcon(
                                MindClockIconKind.sunrise,
                                size: 22,
                                color: mc.ink,
                              ),
                            ),
                          ),
                          SizedBox(width: mc.space8),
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
                                  style: mc.captionStyle.copyWith(color: mc.ink),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: mc.space8),
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space4,
                  children: <Widget>[
                    MindClockStatusPill(
                      label: profile.gradeLevel ?? 'Lớp 11',
                      accentWarm: true,
                    ),
                    MindClockStatusPill(
                      label: '$weeklyPeriods tiết/tuần · $enabledAlarms chuông bật',
                    ),
                  ],
                ),
                SizedBox(height: mc.space12),
                // 3 ô Dấu ấn thành tích (Chuỗi, Dậy sớm tuần X/7, Sở trường môn)
                Text('Dấu ấn nổi bật', style: mc.bodyStrongStyle),
                SizedBox(height: mc.space8),
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final double itemWidth = constraints.maxWidth >= 340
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
                                  borderRadius:
                                      BorderRadius.circular(mc.radiusControl),
                                  border: Border.all(color: mc.outline),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Wrap(
                                      spacing: mc.space4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: <Widget>[
                                        MindClockIcon(
                                          _stampIcon(s.kind),
                                          size: 14,
                                          color: mc.primary,
                                        ),
                                        Text(
                                          s.titleVi,
                                          style: mc.captionStyle,
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: mc.space4),
                                    Text(s.valueVi, style: mc.bodyStrongStyle),
                                    Text(s.subtitleVi, style: mc.captionStyle),
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(growable: false),
                    );
                  },
                ),
                if (showcase != null && showcase.groups.isNotEmpty) ...<Widget>[
                  SizedBox(height: mc.space12),
                  Text(
                    'Nhóm giữ chuỗi đang tham gia (${showcase.groups.length}/3)',
                    style: mc.bodyStrongStyle,
                  ),
                  SizedBox(height: mc.space8),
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
                                  BorderRadius.circular(mc.radiusControl),
                              border: Border.all(color: mc.outline),
                            ),
                            child: Text(
                              '${g.name} · Chuỗi ${g.streakDays} ngày (${g.memberCount}/${g.maxMembers})',
                              style: mc.captionStyle.copyWith(color: mc.ink),
                            ),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ],
                SizedBox(height: mc.space12),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(mc.space12),
                  decoration: BoxDecoration(
                    color: mc.paper,
                    borderRadius: BorderRadius.circular(mc.radiusControl),
                    border: Border.all(color: mc.outline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Mục tiêu: ${profile.goalLabel.isNotEmpty ? profile.goalLabel : "Chưa đặt mục tiêu"}',
                        key: const ValueKey<String>('me-profile-goal'),
                        style: mc.bodyStrongStyle,
                      ),
                      SizedBox(height: mc.space8),
                      Text('Môn học đã chọn:', style: mc.captionStyle),
                      SizedBox(height: mc.space4),
                      if (profile.selectedSubjectCodes.isEmpty)
                        Text(
                          'Chưa chọn môn học. Bấm "Chỉnh sửa hồ sơ" để thiết lập.',
                          style: mc.captionStyle,
                        )
                      else
                        Wrap(
                          spacing: mc.space8,
                          runSpacing: mc.space8,
                          children: profile.selectedSubjectCodes
                              .map(
                                (String code) => MindClockStatusPill(
                                  label: SubjectCatalog.nameFor(code),
                                ),
                              )
                              .toList(growable: false),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: mc.space12),
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space8,
                  children: <Widget>[
                    MindClockButton(
                      key: const ValueKey<String>('me-customize-title-btn'),
                      label: 'Tuỳ chỉnh Danh hiệu & Huy hiệu',
                      icon: MindClockIconKind.sunrise,
                      expand: false,
                      onPressed: () => _openTitleAndProfileCustomizer(
                        context,
                        profile: profile,
                        showcase: showcase,
                        isAuthed: isAuthed,
                      ),
                    ),
                    MindClockButton(
                      key: const ValueKey<String>('me-edit-profile-top'),
                      label: 'Chỉnh sửa hồ sơ & TKB',
                      icon: MindClockIconKind.edit,
                      variant: MindClockButtonVariant.secondary,
                      expand: false,
                      onPressed: onEditProfileAndTimetable,
                    ),
                    if (personalViewModel != null)
                      MindClockButton(
                        key: const ValueKey<String>(
                            'me-open-weekly-leaderboard-btn'),
                        label: 'BXH Học bá tuần',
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
                    if (isAuthed)
                      MindClockButton(
                        key: const ValueKey<String>('me-sync-profile-now'),
                        label: _syncingProfile
                            ? 'Đang đồng bộ...'
                            : 'Đồng bộ hồ sơ ngay',
                        icon: MindClockIconKind.check,
                        variant: MindClockButtonVariant.secondary,
                        expand: false,
                        onPressed: _syncingProfile ? null : _syncRealProfileNow,
                      ),
                    MindClockButton(
                      key: const ValueKey<String>('me-open-commitment-group'),
                      label: 'Nhóm cam kết & Pet Mầm',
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
                      key: const ValueKey<String>('me-pick-avatar-btn'),
                      label: _pickingAvatar
                          ? 'Đang mở thư viện...'
                          : 'Đổi ảnh đại diện từ máy',
                      icon: MindClockIconKind.user,
                      variant: MindClockButtonVariant.subtle,
                      expand: false,
                      onPressed: _pickingAvatar ? null : _pickAvatarFromDevice,
                    ),
                    if (viewModel.profile.customAvatarPath != null)
                      MindClockButton(
                        key: const ValueKey<String>('me-clear-avatar-btn'),
                        label: 'Dùng avatar mặc định',
                        icon: MindClockIconKind.trash,
                        variant: MindClockButtonVariant.subtle,
                        expand: false,
                        onPressed: _clearCustomAvatar,
                      ),
                  ],
                ),
                if (_avatarFeedbackVi != null) ...<Widget>[
                  SizedBox(height: mc.space8),
                  Text(_avatarFeedbackVi!, style: mc.captionStyle),
                ],
              ],
            ),
          ),
          SizedBox(height: mc.space16),
          MindClockCard(
            key: const ValueKey<String>('me-rules-summary-card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Cách tính EXP, Chuỗi & Báo thức', style: mc.sectionTitleStyle),
                SizedBox(height: mc.space8),
                Text(
                  '• Độ khó & EXP: 1 câu ngắn (+10 XP) · Vận dụng (+15 XP) · Đề ngắn >= 70% (+20 XP). Mốc Hạng: Đồng (0) -> Bạc (100) -> Vàng (300) -> Bạch Kim (700) -> Học Bá (1500).',
                  style: mc.captionStyle.copyWith(color: mc.ink),
                ),
                SizedBox(height: mc.space4),
                Text(
                  '• Khi mất chuỗi: Bỏ lỡ 1 ngày chỉ đưa Chuỗi hiện tại về 0; không trừ EXP, Cấp, Hạng, Danh hiệu hay Kỷ lục.',
                  style: mc.captionStyle.copyWith(color: mc.ink),
                ),
                SizedBox(height: mc.space4),
                Text(
                  '• Báo thức: Chuông sáng giữ chuỗi ngày (1 lần/ngày). Chuông ngoài giờ dậy vẫn mở thử thách & cộng XP rèn luyện mà không phải điền lại giờ ngủ.',
                  style: mc.captionStyle.copyWith(color: mc.ink),
                ),
              ],
            ),
          ),
          if (personalViewModel != null) ...<Widget>[
            SizedBox(height: mc.space16),
            AccountAuthCard(viewModel: personalViewModel!),
            SizedBox(height: mc.space16),
            ProfileProgressCard(viewModel: personalViewModel!),
          ],
          SizedBox(height: mc.space16),
          MindClockCard(
            key: const ValueKey<String>('me-community-card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Bạn học & Kết bạn',
                  style: mc.sectionTitleStyle,
                ),
                SizedBox(height: mc.space4),
                Text(
                  'Tìm bạn cùng khối/môn, xem hồ sơ công khai và kết bạn. Giờ dậy, TKB chi tiết và email luôn ẩn.',
                  style: mc.captionStyle,
                ),
                SizedBox(height: mc.space12),
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space8,
                  children: <Widget>[
                    MindClockButton(
                      key: const ValueKey<String>('me-open-community-hub'),
                      label: 'Tìm bạn & Phòng học',
                      icon: MindClockIconKind.user,
                      expand: false,
                      onPressed: () async {
                        final owner =
                            personalViewModel?.authSession.ownerScopeKey;
                        final CommunityRepository repo =
                            widget.communityRepository ??
                                DebugFixtureCommunityRepository();
                        final room = await showStudyCommunityHub(
                          context: context,
                          repository: repo,
                          currentProfile: viewModel.profile,
                        );
                        if (room != null &&
                            mounted &&
                            owner ==
                                personalViewModel?.authSession.ownerScopeKey) {
                          widget.onRoomJoined?.call(room);
                        }
                      },
                    ),
                    MindClockButton(
                      key: const ValueKey<String>('me-preview-public-profile'),
                      label: 'Xem thử hồ sơ công khai',
                      icon: MindClockIconKind.info,
                      variant: MindClockButtonVariant.secondary,
                      expand: false,
                      onPressed: () {
                        final CommunityRepository repo =
                            widget.communityRepository ??
                                DebugFixtureCommunityRepository();
                        showPublicStudentProfileDialog(
                          context: context,
                          profile: PublicStudentProfile(
                            userId: personalViewModel?.authSession.uid ?? 'self',
                            alias: viewModel.profile.alias.isNotEmpty
                                ? viewModel.profile.alias
                                : 'Học sinh MindClock',
                            avatarId: viewModel.profile.avatarId,
                            gradeLevel:
                                viewModel.profile.gradeLevel ?? 'Lớp 11',
                            selectedSubjects:
                                viewModel.profile.selectedSubjectCodes,
                            goalLabel: viewModel.profile.goalLabel,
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
          SizedBox(height: mc.space16),
          Wrap(
            key: const ValueKey<String>('me-settings-scope-filter'),
            spacing: mc.space8,
            runSpacing: mc.space8,
            children: <Widget>[
              ChoiceChip(
                key: const ValueKey<String>('me-settings-filter-all'),
                label: const Text('Tất cả Cài đặt'),
                selected: _settingsScope == _MeSettingsScope.all,
                onSelected: (_) =>
                    setState(() => _settingsScope = _MeSettingsScope.all),
              ),
              ChoiceChip(
                key: const ValueKey<String>('me-settings-filter-app'),
                label: const Text('Cài đặt App & Báo thức'),
                selected: _settingsScope == _MeSettingsScope.appOnly,
                onSelected: (_) =>
                    setState(() => _settingsScope = _MeSettingsScope.appOnly),
              ),
              ChoiceChip(
                key: const ValueKey<String>('me-settings-filter-game'),
                label: const Text('Cài đặt Game Cafe'),
                selected: _settingsScope == _MeSettingsScope.gameOnly,
                onSelected: (_) =>
                    setState(() => _settingsScope = _MeSettingsScope.gameOnly),
              ),
            ],
          ),
          if (_settingsScope != _MeSettingsScope.gameOnly) ...<Widget>[
            SizedBox(height: mc.space16),
            Container(
              key: const ValueKey<String>('me-app-settings-section'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: mc.space8,
                    runSpacing: mc.space4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text('1. Cài đặt Ứng dụng (App & Báo thức)',
                          style: mc.sectionTitleStyle),
                      const MindClockStatusPill(
                        label: 'Kênh Báo thức riêng',
                        accentWarm: false,
                      ),
                    ],
                  ),
                  SizedBox(height: mc.space8),
                  MindClockCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Quyền & Chuông báo thức OS',
                            style: mc.sectionTitleStyle),
                        SizedBox(height: mc.space8),
                        Text(
                          viewModel.isOsBridgeConnected
                              ? 'Báo thức đã sẵn sàng (kênh STREAM_ALARM độc lập với Game).'
                              : 'Báo thức hoạt động bình thường trên máy (độc lập với âm lượng Game).',
                          style: mc.bodyStrongStyle,
                        ),
                        SizedBox(height: mc.space8),
                        Text(
                          'Quyền báo thức chính xác: ${_permissionLabel(perms.exactAlarm)}',
                          style: mc.captionStyle,
                        ),
                        Text(
                          'Quyền thông báo: ${_permissionLabel(perms.notifications)}',
                          style: mc.captionStyle,
                        ),
                        Text(
                          'Quyền màn hình khóa: ${_permissionLabel(perms.fullScreenIntent)}',
                          style: mc.captionStyle,
                        ),
                        SizedBox(height: mc.space12),
                        if (!viewModel.isOsBridgeConnected)
                          const MindClockNoticeBanner(
                            message: AppStrings.alarmOsUnboundExplain,
                            isWarm: false,
                          )
                        else if (viewModel.needsOsPermissions) ...<Widget>[
                          const MindClockNoticeBanner(
                            message: AppStrings.alarmPermissionMissingExplain,
                          ),
                          SizedBox(height: mc.space12),
                          ...viewModel.missingPermissionActions.map(
                            (AlarmPermissionAction action) => Padding(
                              padding: EdgeInsets.only(bottom: mc.space8),
                              child: MindClockButton(
                                key: ValueKey<String>(
                                    'me-perm-${action.wireAction}'),
                                label: viewModel.labelForPermissionAction(action),
                                icon: MindClockIconKind.warning,
                                variant: MindClockButtonVariant.secondary,
                                onPressed: () =>
                                    viewModel.openPermissionSettings(action),
                              ),
                            ),
                          ),
                        ] else
                          const MindClockNoticeBanner(
                            message:
                                'Đã cấp đủ quyền báo thức, thông báo và màn hình khóa.',
                            isWarm: false,
                          ),
                        if (viewModel.isOsBridgeConnected) ...<Widget>[
                          SizedBox(height: mc.space8),
                          Text(
                            AppStrings.batteryOptimizationNote,
                            style: mc.captionStyle,
                          ),
                          SizedBox(height: mc.space8),
                          MindClockButton(
                            key: const ValueKey<String>('me-perm-battery'),
                            label: viewModel.labelForPermissionAction(
                              AlarmPermissionAction.batteryOptimizationSettings,
                            ),
                            icon: MindClockIconKind.clock,
                            variant: MindClockButtonVariant.subtle,
                            onPressed: () => viewModel.openPermissionSettings(
                              AlarmPermissionAction.batteryOptimizationSettings,
                            ),
                          ),
                          SizedBox(height: mc.space8),
                          MindClockButton(
                            key: const ValueKey<String>('me-refresh-os-status'),
                            label: 'Kiểm tra lại quyền báo thức OS',
                            icon: MindClockIconKind.check,
                            variant: MindClockButtonVariant.subtle,
                            onPressed: viewModel.refreshOsStatus,
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: mc.space12),
                  MindClockButton(
                    key: const ValueKey<String>('me-edit-profile'),
                    label: 'Chỉnh hồ sơ & Thời khóa biểu 7 ngày',
                    icon: MindClockIconKind.edit,
                    variant: MindClockButtonVariant.secondary,
                    onPressed: onEditProfileAndTimetable,
                  ),
                  SizedBox(height: mc.space12),
                  MindClockButton(
                    key: const ValueKey<String>('me-reset-local'),
                    label: 'Thiết lập lại dữ liệu ứng dụng',
                    icon: MindClockIconKind.trash,
                    variant: MindClockButtonVariant.subtle,
                    onPressed: onResetGuestData,
                  ),
                  if (personalViewModel != null &&
                      personalViewModel!.authSession.isAuthenticated &&
                      widget.onDeleteAccount != null) ...<Widget>[
                    SizedBox(height: mc.space16),
                    if (!_confirmingDeleteAccount)
                      MindClockButton(
                        key: const ValueKey<String>('me-delete-account-btn'),
                        label: 'Xóa tài khoản & dữ liệu trực tuyến',
                        icon: MindClockIconKind.trash,
                        variant: MindClockButtonVariant.subtle,
                        onPressed: _deletingAccount
                            ? null
                            : () => setState(
                                () => _confirmingDeleteAccount = true),
                      )
                    else
                      MindClockCard(
                        key: const ValueKey<String>(
                            'me-delete-account-confirm-card'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Xác nhận xóa tài khoản trực tuyến?',
                              style: mc.sectionTitleStyle,
                            ),
                            SizedBox(height: mc.space8),
                            Text(
                              'Hành động này xóa tài khoản, hồ sơ và lịch học của bạn. Báo thức đã đặt trên máy vẫn được giữ nguyên.',
                              style: mc.captionStyle,
                            ),
                            SizedBox(height: mc.space12),
                            MindClockButton(
                              key: const ValueKey<String>(
                                  'me-delete-account-confirm'),
                              label: _deletingAccount
                                  ? 'Đang xóa tài khoản...'
                                  : 'Xác nhận xóa tài khoản',
                              icon: MindClockIconKind.trash,
                              variant: MindClockButtonVariant.primary,
                              onPressed: _deletingAccount
                                  ? null
                                  : () async {
                                      setState(() => _deletingAccount = true);
                                      try {
                                        await widget.onDeleteAccount!();
                                      } finally {
                                        if (mounted) {
                                          setState(() {
                                            _deletingAccount = false;
                                            _confirmingDeleteAccount = false;
                                          });
                                        }
                                      }
                                    },
                            ),
                            SizedBox(height: mc.space8),
                            MindClockButton(
                              key: const ValueKey<String>(
                                  'me-delete-account-cancel'),
                              label: 'Giữ lại tài khoản',
                              icon: MindClockIconKind.check,
                              variant: MindClockButtonVariant.subtle,
                              onPressed: _deletingAccount
                                  ? null
                                  : () => setState(
                                      () => _confirmingDeleteAccount = false),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
          if (_settingsScope != _MeSettingsScope.appOnly) ...<Widget>[
            SizedBox(height: mc.space16),
            Container(
              key: const ValueKey<String>('me-game-settings-section'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: mc.space8,
                    runSpacing: mc.space4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text('2. Cài đặt Game (Quán Cafe & Đấu trường)',
                          style: mc.sectionTitleStyle),
                      const MindClockStatusPill(
                        label: 'Đồ họa & Âm lượng Game',
                        accentWarm: true,
                      ),
                    ],
                  ),
                  SizedBox(height: mc.space8),
                  CafeGameSettingsPanel(
                    settings: viewModel.cafeSettings,
                    onChanged: viewModel.saveCafeSettings,
                    extraFooter: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Ví Xu Cafe: ${viewModel.cafeEconomy.cafeCoins} Xu · Cảm xúc: ${viewModel.cafeEconomy.currentEmotion.labelVi}',
                          key: const ValueKey<String>('me-cafe-economy-line'),
                          style: mc.bodyStyle,
                        ),
                        SizedBox(height: mc.space4),
                        TextButton.icon(
                          key: const ValueKey<String>(
                              'me-open-quest-board-button'),
                          onPressed: () => showCafeQuestAndPactSheet(
                            context: context,
                            viewModel: viewModel,
                          ),
                          icon: const Icon(Icons.assignment_turned_in_outlined,
                              size: 18),
                          label:
                              const Text('Mở Bảng Nhiệm Vụ & Khế ước Cafe'),
                        ),
                      ],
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
              Text(
                'Tuỳ chỉnh Hồ sơ & Gắn Danh hiệu',
                style: mc.sectionTitleStyle,
              ),
              SizedBox(height: mc.space4),
              Text(
                widget.isAuthed
                    ? 'Lưu trực tiếp lên tài khoản dùng chung giữa Web, iOS & Android.'
                    : 'Lưu cục bộ trên máy; đăng nhập để đồng bộ đa thiết bị.',
                style: mc.captionStyle,
              ),
              SizedBox(height: mc.space12),
              // Live preview card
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
                          Text(
                            selectedTitle.labelVi,
                            style: mc.captionStyle.copyWith(color: mc.ink),
                          ),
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
                  labelText: 'Biệt danh hiển thị',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: mc.space12),
              TextField(
                key: const ValueKey<String>('customizer-goal-input'),
                controller: _goalCtrl,
                decoration: const InputDecoration(
                  labelText: 'Mục tiêu học kỳ',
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
              Text('Chọn Danh hiệu gắn Profile', style: mc.bodyStrongStyle),
              SizedBox(height: mc.space8),
              Wrap(
                spacing: mc.space8,
                runSpacing: mc.space8,
                children: widget.titles.map((ProfileTitleOption t) {
                  final bool isSel = _titleId == t.id;
                  return ChoiceChip(
                    key: ValueKey<String>('customizer-title-${t.id}'),
                    label: Text(
                      t.unlocked ? t.labelVi : '🔒 ${t.labelVi}',
                    ),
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
              Text('Chọn Huy hiệu trưng bày', style: mc.bodyStrongStyle),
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
                      errorBuilder: (_, __, ___) => MindClockIcon(
                        MindClockIconKind.sunrise,
                        size: 16,
                        color: mc.ink,
                      ),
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
                label: _saving ? 'Đang lưu...' : 'Lưu Danh hiệu & Hồ sơ',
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
