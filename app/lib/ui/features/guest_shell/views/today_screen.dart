import 'dart:async';
import 'package:flutter/material.dart';

import '../../../../domain/models/alarm_config.dart';
import '../../../../domain/models/alarm_occurrence.dart';
import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/daily_study_plan.dart';
import '../../../../domain/models/learning_progress_models.dart';
import '../../../../domain/models/study_focus_models.dart';
import '../../../../domain/models/study_profile.dart';
import '../../../../domain/models/timetable.dart';
import '../../../../domain/services/community_repository.dart';
import '../../../../domain/services/diagnostic_question_bank.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../../domain/services/morning_question_selector.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_avatar_view.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../../core/widgets/mindclock_pressable.dart';
import '../../../core/widgets/mindclock_streak_badge.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../../study_focus/view_models/study_focus_view_model.dart';
import '../view_models/guest_workspace_view_model.dart';
import 'day_schedule_timeline_card.dart';
import 'diagnostic_practice_sheet.dart';

/// Màn hình Tab `Báo thức` tối giản cho học sinh (`T129`):
/// 1. Đồng hồ thực + **1 Báo thức Sáng Chính** (duy nhất Giữ Chuỗi + EXP + Xu).
/// 2. **Báo thức Phụ** không giới hạn (thêm nhanh 2 giây, tắt 1 chạm, không tính Chuỗi).
/// 3. **Lịch trình hằng tuần (`T2..CN`)** kèm nhập nhanh 1 dòng & `Up ảnh / Up file` tự bóc TKB.
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.viewModel,
    required this.onCreateAlarm,
    required this.onEditAlarm,
    required this.onOpenTimetableAndProfile,
    this.personalViewModel,
    this.studyViewModel,
    this.communityRepository,
    this.mediaPickerGateway,
    this.onOpenStudySpace,
    this.onOpenMorningQuestionPopup,
    this.onSelectTab,
    this.lastActionBanner,
  });

  final GuestWorkspaceViewModel viewModel;
  final VoidCallback onCreateAlarm;
  final ValueChanged<AlarmConfig> onEditAlarm;
  final VoidCallback onOpenTimetableAndProfile;
  final PersonalFlowViewModel? personalViewModel;
  final StudyFocusViewModel? studyViewModel;
  final CommunityRepository? communityRepository;
  final MediaPickerGateway? mediaPickerGateway;
  final VoidCallback? onOpenStudySpace;
  final VoidCallback? onOpenMorningQuestionPopup;
  final ValueChanged<int>? onSelectTab;
  final String? lastActionBanner;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late int _selectedWeekday;
  late DateTime _currentTime;
  Timer? _clockTicker;

  @override
  void initState() {
    super.initState();
    _selectedWeekday = DateTime.now().weekday;
    _currentTime = DateTime.now();
    _clockTicker = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (mounted) {
        setState(() {
          _currentTime = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _clockTicker?.cancel();
    super.dispose();
  }

  String _formatAlarmCountdown(AlarmConfig alarm, DateTime now) {
    DateTime candidate =
        DateTime(now.year, now.month, now.day, alarm.hour, alarm.minute);
    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    if (alarm.repeatWeekdays.isNotEmpty) {
      for (int i = 0; i < 7; i++) {
        final DateTime d = DateTime(
            now.year, now.month, now.day + i, alarm.hour, alarm.minute);
        if (alarm.repeatWeekdays.contains(d.weekday) && d.isAfter(now)) {
          candidate = d;
          break;
        }
      }
    }
    final Duration diff = candidate.difference(now);
    final int hours = diff.inHours;
    final int minutes = diff.inMinutes % 60;
    final int seconds = diff.inSeconds % 60;
    if (hours > 0) {
      return 'Còn $hours giờ $minutes phút';
    } else if (minutes > 0) {
      return 'Còn $minutes phút $seconds giây';
    } else {
      return 'Còn $seconds giây chuẩn bị reo!';
    }
  }

  Future<void> _showQuickSecondaryAlarmSheet(BuildContext context) async {
    int hour = (_currentTime.hour + 1) % 24;
    int minute = 0;
    final Set<int> repeatDays = <int>{};
    final TextEditingController labelCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.mc.paper,
      builder: (BuildContext sheetCtx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            final MindClockTheme mc = ctx.mc;
            void step({int dh = 0, int dm = 0}) {
              final int next =
                  (((hour * 60 + minute) + dh * 60 + dm) % 1440 + 1440) % 1440;
              setSheetState(() {
                hour = next ~/ 60;
                minute = next % 60;
              });
            }

            final String hm =
                '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

            return Padding(
              padding: EdgeInsets.fromLTRB(
                mc.space20,
                mc.space16,
                mc.space20,
                MediaQuery.of(ctx).viewInsets.bottom + mc.space20,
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
                            'Thêm báo thức phụ (2 giây)',
                            style: mc.sectionTitleStyle,
                          ),
                        ),
                        const MindClockStatusPill(
                          label: 'Không tính Chuỗi',
                          accentWarm: false,
                        ),
                      ],
                    ),
                    SizedBox(height: mc.space12),
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: mc.space8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        MindClockPressable(
                          key: const ValueKey<String>(
                              'quick-secondary-time-tap'),
                          onPressed: () async {
                            final TimeOfDay? picked = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay(hour: hour, minute: minute),
                            );
                            if (picked != null) {
                              setSheetState(() {
                                hour = picked.hour;
                                minute = picked.minute;
                              });
                            }
                          },
                          child: Text(
                            hm,
                            key: const ValueKey<String>(
                                'quick-secondary-time-text'),
                            style: mc.alarmHeroStyle.copyWith(color: mc.ink),
                          ),
                        ),
                        Wrap(
                          spacing: mc.space4,
                          children: <Widget>[
                            ActionChip(
                              key: const ValueKey<String>(
                                  'quick-sec-hour-minus'),
                              label: const Text('-1g'),
                              onPressed: () => step(dh: -1),
                            ),
                            ActionChip(
                              key:
                                  const ValueKey<String>('quick-sec-hour-plus'),
                              label: const Text('+1g'),
                              onPressed: () => step(dh: 1),
                            ),
                            ActionChip(
                              key: const ValueKey<String>(
                                  'quick-sec-min-minus-5'),
                              label: const Text('-5p'),
                              onPressed: () => step(dm: -5),
                            ),
                            ActionChip(
                              key:
                                  const ValueKey<String>('quick-sec-min-plus-5'),
                              label: const Text('+5p'),
                              onPressed: () => step(dm: 5),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: mc.space8),
                    TextField(
                      key: const ValueKey<String>('quick-secondary-label'),
                      controller: labelCtrl,
                      decoration: InputDecoration(
                        hintText: 'Nhãn ngắn (VD: Đi học thêm, Nghỉ trưa...)',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(mc.radiusControl),
                        ),
                      ),
                    ),
                    SizedBox(height: mc.space8),
                    Wrap(
                      spacing: mc.space4,
                      runSpacing: mc.space4,
                      children: List<Widget>.generate(7, (int idx) {
                        final int d = idx + 1;
                        final bool sel = repeatDays.contains(d);
                        return FilterChip(
                          key: ValueKey<String>('quick-sec-day-$d'),
                          label: Text(WeeklyTimetable.shortWeekdayLabel(d)),
                          selected: sel,
                          onSelected: (bool next) {
                            setSheetState(() {
                              if (next) {
                                repeatDays.add(d);
                              } else {
                                repeatDays.remove(d);
                              }
                            });
                          },
                        );
                      }),
                    ),
                    SizedBox(height: mc.space12),
                    MindClockButton(
                      key: const ValueKey<String>('quick-secondary-save'),
                      label: 'Lưu báo thức phụ ($hm)',
                      icon: MindClockIconKind.check,
                      onPressed: () async {
                        final List<int> sorted = repeatDays.toList()..sort();
                        final String rawLabel = labelCtrl.text.trim();
                        final AlarmConfig draft = AlarmConfig(
                          id: 'sec_${DateTime.now().microsecondsSinceEpoch}',
                          hour: hour,
                          minute: minute,
                          repeatWeekdays: sorted,
                          enabled: true,
                          mode: AlarmMode.normal,
                          isExtraChallenge: false,
                          subjectRule: AlarmSubjectRule.none,
                          label: rawLabel.isNotEmpty ? rawLabel : 'Báo thức phụ',
                        );
                        await widget.viewModel.saveAlarm(draft);
                        if (sheetCtx.mounted) {
                          Navigator.of(sheetCtx).pop();
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final StudyProfile profile = widget.viewModel.profile;
    final List<AlarmConfig> alarms = widget.viewModel.alarms;

    AlarmConfig? primaryAlarm;
    final List<AlarmConfig> secondaryAlarms = <AlarmConfig>[];
    for (final AlarmConfig a in alarms) {
      if (primaryAlarm == null &&
          a.mode == AlarmMode.challenge &&
          !a.isExtraChallenge) {
        primaryAlarm = a;
      } else {
        secondaryAlarms.add(a);
      }
    }

    final AlarmConfig? nextEnabledAlarm = (primaryAlarm != null &&
            primaryAlarm.enabled)
        ? primaryAlarm
        : alarms.cast<AlarmConfig?>().firstWhere(
              (AlarmConfig? a) => a?.enabled == true,
              orElse: () => primaryAlarm ?? (alarms.isNotEmpty ? alarms.first : null),
            );

    final MorningQuestionProposal? morningProposal = primaryAlarm != null
        ? MorningQuestionSelector.resolveForAlarm(
            alarm: primaryAlarm,
            profile: profile,
            timetable: widget.viewModel.timetable,
            weekday: _selectedWeekday,
          )
        : null;

    final int currentStreak = widget.personalViewModel?.progressSummary.streak ??
        (widget.viewModel.hasCompletedAlarmToday ? 1 : 0);
    final CafeEconomyState econ = widget.viewModel.cafeEconomy;
    final int cafeCoins = econ.cafeCoins;
    final int stars = econ.stars;
    final int breakTickets = econ.breakTickets;
    final int streakShields = econ.streakShields;

    return SingleChildScrollView(
      padding: EdgeInsets.all(mc.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Header gọn: Avatar + Báo thức + Ví Chung (Xu / Sao / Vé Phá Chuông tối đa 1/1)
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              MindClockAvatarView(
                avatarId: profile.avatarId,
                customAvatarPath: profile.customAvatarPath,
                size: 36,
                selected: true,
              ),
              Text(AppStrings.navToday, style: mc.screenTitleStyle),
              MindClockStatusPill(
                key: const ValueKey<String>('today-header-coins-pill'),
                label: '$cafeCoins Xu',
                accentWarm: false,
              ),
              if (stars > 0)
                MindClockStatusPill(
                  key: const ValueKey<String>('today-header-stars-pill'),
                  label: '$stars Sao',
                  accentWarm: true,
                ),
              MindClockStatusPill(
                key: const ValueKey<String>('today-header-break-ticket-pill'),
                label:
                    'Vé Phá Chuông $breakTickets/${CafeEconomyState.maxBreakTickets}',
                accentWarm: breakTickets > 0,
              ),
              if (breakTickets < CafeEconomyState.maxBreakTickets)
                ActionChip(
                  key: const ValueKey<String>('today-buy-break-ticket'),
                  label: const Text(
                    'Mua Vé Phá Chuông (100 Xu · tối đa 1/1)',
                  ),
                  onPressed: () async {
                    final String? err =
                        await widget.viewModel.buyBreakTicketWithCoins();
                    if (err == null) {
                      final Map<String, dynamic>? remoteWallet = await widget
                          .personalViewModel
                          ?.buyRemoteBreakTicketIfSignedIn();
                      if (remoteWallet != null && mounted) {
                        await widget.viewModel
                            .applyRemoteWalletSnapshot(remoteWallet);
                      }
                    }
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          err ??
                              'Đã mua 1 Vé Phá Chuông dự phòng (tối đa giữ 1/1 vé trong túi).',
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),

          // Banner Ngọn Lửa Chuỗi Sinh Động + Tiến Độ Mốc + Mua Thẻ Bảo Lưu Chuỗi (T147)
          MindClockStreakFlameBanner(
            pillKey: const ValueKey<String>('today-header-streak-pill'),
            streakDays: currentStreak,
            streakShields: streakShields,
            shieldCostCoins: CafeEconomyState.streakShieldCostCoins,
            cafeCoins: cafeCoins,
            onBuyShield: () async {
              final String? err =
                  await widget.viewModel.buyStreakShieldWithCoins();
              if (err == null) {
                final Map<String, dynamic>? remoteWallet = await widget
                    .personalViewModel
                    ?.buyRemoteStreakShieldIfSignedIn();
                if (remoteWallet != null && mounted) {
                  await widget.viewModel
                      .applyRemoteWalletSnapshot(remoteWallet);
                }
              }
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    err ??
                        'Đã trang bị thêm 1 Thẻ Bảo Lưu Chuỗi! Chuỗi sáng của bạn đã được bảo vệ.',
                  ),
                ),
              );
            },
          ),

          // Đồng hồ thời gian thực gọn sạch
          Container(
            width: double.infinity,
            margin: EdgeInsets.only(top: mc.space12, bottom: mc.space12),
            padding: EdgeInsets.all(mc.space16),
            decoration: BoxDecoration(
              color: mc.surface,
              borderRadius: BorderRadius.circular(mc.radiusCard),
              border: Border.all(color: mc.outline),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Giờ hiện tại',
                        style: mc.captionStyle.copyWith(color: mc.inkMuted),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: <Widget>[
                            Text(
                              '${_currentTime.hour.toString().padLeft(2, '0')}:${_currentTime.minute.toString().padLeft(2, '0')}',
                              key: const ValueKey<String>(
                                  'today-realtime-clock-hm'),
                              style: mc.alarmHeroStyle.copyWith(
                                fontSize: 32,
                                letterSpacing: -1,
                                color: mc.ink,
                              ),
                            ),
                            SizedBox(width: mc.space4),
                            Text(
                              ':${_currentTime.second.toString().padLeft(2, '0')}',
                              key: const ValueKey<String>(
                                  'today-realtime-clock-sec'),
                              style: mc.alarmHeroStyle.copyWith(
                                fontSize: 18,
                                color: mc.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${WeeklyTimetable.weekdayLabel(_currentTime.weekday)}, ${_currentTime.day.toString().padLeft(2, '0')}/${_currentTime.month.toString().padLeft(2, '0')}',
                        style: mc.captionStyle.copyWith(color: mc.inkMuted),
                      ),
                      if (nextEnabledAlarm != null && nextEnabledAlarm.enabled)
                        Padding(
                          padding: EdgeInsets.only(top: mc.space4),
                          child: Text(
                            '${_formatAlarmCountdown(nextEnabledAlarm, _currentTime)} (${nextEnabledAlarm.formattedTime})',
                            style: mc.captionStyle.copyWith(
                              color: mc.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _buildCompactCafeShortcut(mc),
              ],
            ),
          ),

          if (widget.viewModel.profile.confirmedPlan != null &&
              widget.viewModel.profile.confirmedPlan!.isConfirmed)
            Container(
              key: const ValueKey<String>('today-confirmed-plan-card'),
              width: double.infinity,
              margin: EdgeInsets.only(bottom: mc.space12),
              padding: EdgeInsets.all(mc.space12),
              decoration: BoxDecoration(
                color: mc.surface,
                borderRadius: BorderRadius.circular(mc.radiusCard),
                border: Border.all(color: mc.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Kế hoạch hôm nay đã xác nhận',
                          style: mc.sectionTitleStyle,
                        ),
                      ),
                      MindClockStatusPill(
                        label:
                            '${widget.viewModel.profile.confirmedPlan!.items.length} việc',
                        accentWarm: false,
                      ),
                    ],
                  ),
                  SizedBox(height: mc.space4),
                  for (final DailyPlanItem item
                      in widget.viewModel.profile.confirmedPlan!.items)
                    Padding(
                      padding: EdgeInsets.only(top: mc.space4),
                      child: Text(
                        '• ${item.subjectNameVi} (${item.durationMinutes} phút): ${item.titleVi}',
                        style: mc.captionStyle.copyWith(color: mc.ink),
                      ),
                    ),
                ],
              ),
            ),

          if (widget.lastActionBanner != null) ...<Widget>[
            MindClockNoticeBanner(
              message: widget.lastActionBanner!,
              isWarm: false,
            ),
            SizedBox(height: mc.space12),
          ],

          if (widget.viewModel.needsOsPermissions) ...<Widget>[
            Container(
              width: double.infinity,
              margin: EdgeInsets.only(bottom: mc.space12),
              padding: EdgeInsets.all(mc.space12),
              decoration: BoxDecoration(
                color: mc.sunriseSoft,
                borderRadius: BorderRadius.circular(mc.radiusControl),
                border: Border.all(color: mc.sunrise),
              ),
              child: Row(
                children: <Widget>[
                  MindClockIcon(
                    MindClockIconKind.warning,
                    color: mc.ink,
                    size: 20,
                  ),
                  SizedBox(width: mc.space8),
                  Expanded(
                    child: Text(
                      'Cấp quyền hệ thống để chuông reo trên màn khóa.',
                      style: mc.captionStyle.copyWith(
                        color: mc.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (widget.viewModel.missingPermissionActions.isNotEmpty)
                    MindClockPressable(
                      key: const ValueKey<String>('today-grant-perm-quick'),
                      onPressed: () => widget.viewModel.openPermissionSettings(
                        widget.viewModel.missingPermissionActions.first,
                      ),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: mc.space12,
                          vertical: mc.space4 + 2,
                        ),
                        decoration: BoxDecoration(
                          color: mc.surface,
                          borderRadius: BorderRadius.circular(mc.radiusChip),
                          border: Border.all(color: mc.sunrise),
                        ),
                        child: Text(
                          'Cấp quyền',
                          style: mc.chipLabelStyle.copyWith(color: mc.ink),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],

          // 1. BÁO THỨC SÁNG CHÍNH (1 CHUÔNG DUY NHẤT GIỮ CHUỖI · +EXP · +XU)
          _buildPrimaryAlarmSection(mc, primaryAlarm, morningProposal),
          SizedBox(height: mc.space16),

          // 1b. RÈN LUYỆN MỖI NGÀY & PHÁT HIỆN - SỬA LỖI SAI (T133)
          _buildDailyPracticeAndErrorRepairCard(context, mc),
          SizedBox(height: mc.space16),

          // 2. BÁO THỨC PHỤ (KHÔNG GIỚI HẠN, TẠO 2 GIÂY, KHÔNG TÍNH CHUỖI)
          _buildSecondaryAlarmsSection(context, mc, secondaryAlarms),
          SizedBox(height: mc.space16),

          // 3. LỊCH TRÌNH HẰNG TUẦN (T2..CN + UP ẢNH / UP FILE TỰ BÓC TKB, KHÔNG TÍNH CHUỖI)
          DayScheduleTimelineCard(
            viewModel: widget.viewModel,
            personalViewModel: widget.personalViewModel,
            mediaPickerGateway: widget.mediaPickerGateway,
            selectedDate: _currentTime.add(
              Duration(days: _selectedWeekday - _currentTime.weekday),
            ),
            now: _currentTime,
            onSelectWeekday: (int weekday) {
              setState(() => _selectedWeekday = weekday);
            },
            onOpenFullTimetable: widget.onOpenTimetableAndProfile,
          ),
          const SizedBox(height: 64),
        ],
      ),
    );
  }

  Widget _buildCompactCafeShortcut(MindClockTheme mc) {
    Widget buildChip() {
      final StudyFocusSessionSnapshot? activeStudy =
          widget.studyViewModel?.activeSnapshot;
      final bool ongoing = activeStudy != null && activeStudy.status.isOngoing;
      final int secs = widget.studyViewModel?.displayClockSeconds ?? 25 * 60;
      final String mmss =
          '${(secs ~/ 60).toString().padLeft(2, '0')}:${(secs % 60).toString().padLeft(2, '0')}';
      return MindClockPressable(
        key: const ValueKey<String>('today-dir-cafe'),
        semanticLabel: 'Mở Game Cafe',
        onPressed: widget.onSelectTab != null
            ? () => widget.onSelectTab!(1)
            : widget.onOpenStudySpace,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: mc.space12,
            vertical: mc.space8,
          ),
          decoration: BoxDecoration(
            color: ongoing ? mc.sunriseSoft : mc.primarySoft,
            borderRadius: BorderRadius.circular(mc.radiusControl),
            border: Border.all(color: ongoing ? mc.sunrise : mc.primary),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              MindClockIcon(
                MindClockIconKind.book,
                color: mc.primary,
                size: 20,
              ),
              SizedBox(height: mc.space4),
              Text(
                ongoing ? 'Đang đốt giờ $mmss' : 'Vào Cafe',
                style: mc.chipLabelStyle.copyWith(color: mc.ink),
              ),
            ],
          ),
        ),
      );
    }

    if (widget.studyViewModel != null) {
      return ListenableBuilder(
        listenable: widget.studyViewModel!,
        builder: (_, __) => buildChip(),
      );
    }
    return buildChip();
  }

  Widget _buildPrimaryAlarmSection(
    MindClockTheme mc,
    AlarmConfig? primary,
    MorningQuestionProposal? proposal,
  ) {
    if (primary == null) {
      return MindClockCard(
        key: const ValueKey<String>('today-primary-alarm-card'),
        highlighted: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: mc.space8,
              runSpacing: mc.space4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text('Báo thức Sáng Chính', style: mc.sectionTitleStyle),
                const MindClockStatusPill(
                  label: 'Giữ Chuỗi · +EXP · +30 Xu',
                  accentWarm: true,
                ),
              ],
            ),
            SizedBox(height: mc.space8),
            Text(
              'Đặt 1 giờ dậy sáng cố định. Giải xong 1 câu THPT khi chuông reo để giữ Chuỗi ngày và nhận thưởng.',
              style: mc.bodyStyle,
            ),
            SizedBox(height: mc.space12),
            MindClockButton(
              key: const ValueKey<String>('today-add-first-alarm'),
              label: 'Đặt Báo thức Sáng Chính',
              icon: MindClockIconKind.bell,
              onPressed: widget.onCreateAlarm,
            ),
          ],
        ),
      );
    }

    final AlarmOccurrenceRecord? todayOcc =
        widget.viewModel.occurrenceForToday(primary.id);
    final bool isDone = todayOcc?.state == AlarmOccurrenceState.completed ||
        widget.viewModel.hasCompletedAlarmToday;
    final bool isWaitingAnswer = todayOcc?.isWaitingQuestion ?? false;
    final String repeatText = primary.repeatWeekdays.isEmpty
        ? 'Một lần'
        : primary.repeatWeekdays.map(WeeklyTimetable.shortWeekdayLabel).join(', ');
    final String subjectText = proposal != null
        ? '${proposal.subjectNameVi} · ${proposal.topicNameVi}'
        : widget.viewModel.explainAlarmModeAndSubject(primary);

    return MindClockCard(
      key: const ValueKey<String>('today-primary-alarm-card'),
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
              Text('Báo thức Sáng Chính', style: mc.sectionTitleStyle),
              MindClockStatusPill(
                key: const ValueKey<String>('today-morning-occurrence-status'),
                label: isDone
                    ? 'Đã hoàn thành hôm nay · +1 Chuỗi'
                    : (isWaitingAnswer
                        ? 'Đang mở câu sáng'
                        : 'Giữ Chuỗi · +EXP · +30 Xu'),
                accentWarm: !isDone,
              ),
            ],
          ),
          SizedBox(height: mc.space8),
          Wrap(
            spacing: mc.space12,
            runSpacing: mc.space8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                primary.formattedTime,
                key: ValueKey<String>('alarm-card-time-${primary.id}'),
                style: mc.alarmHeroStyle.copyWith(color: mc.ink),
              ),
              MindClockStatusPill(
                key: ValueKey<String>('alarm-os-status-${primary.id}'),
                label: widget.viewModel.statusLabelForAlarm(primary),
                accentWarm: !widget.viewModel.isOsBridgeConnected ||
                    primary.syncStatus != AlarmSyncStatus.scheduledReady ||
                    !widget.viewModel.permissionSnapshot.allGranted,
              ),
            ],
          ),
          SizedBox(height: mc.space4),
          Text(
            '$repeatText · $subjectText',
            style: mc.captionStyle.copyWith(
              color: mc.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: mc.space12),
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            children: <Widget>[
              MindClockPressable(
                key: ValueKey<String>('alarm-toggle-${primary.id}'),
                semanticLabel:
                    primary.enabled ? 'Tắt báo thức chính' : 'Bật báo thức chính',
                onPressed: () => widget.viewModel
                    .toggleAlarmEnabled(primary.id, !primary.enabled),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: mc.space12,
                    vertical: mc.space8,
                  ),
                  decoration: BoxDecoration(
                    color: primary.enabled ? mc.primary : mc.paper,
                    borderRadius: BorderRadius.circular(mc.radiusChip),
                    border: Border.all(
                      color: primary.enabled ? mc.primary : mc.outline,
                    ),
                  ),
                  child: Text(
                    primary.enabled ? 'Đang bật' : 'Đang tắt',
                    style: mc.chipLabelStyle.copyWith(
                      color: primary.enabled ? mc.onPrimary : mc.ink,
                    ),
                  ),
                ),
              ),
              MindClockPressable(
                key: ValueKey<String>('alarm-edit-${primary.id}'),
                semanticLabel: 'Sửa Báo thức Sáng Chính',
                onPressed: () => widget.onEditAlarm(primary),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: mc.space12,
                    vertical: mc.space8,
                  ),
                  decoration: BoxDecoration(
                    color: mc.paper,
                    borderRadius: BorderRadius.circular(mc.radiusChip),
                    border: Border.all(color: mc.outline),
                  ),
                  child: Text(
                    'Đổi giờ / môn',
                    style: mc.chipLabelStyle.copyWith(color: mc.ink),
                  ),
                ),
              ),
              if (isWaitingAnswer && widget.onOpenMorningQuestionPopup != null)
                MindClockButton(
                  key: const ValueKey<String>('today-resume-morning-question'),
                  label: 'Giải câu sáng ngay',
                  icon: MindClockIconKind.book,
                  expand: false,
                  onPressed: widget.onOpenMorningQuestionPopup,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSecondaryAlarmsSection(
    BuildContext context,
    MindClockTheme mc,
    List<AlarmConfig> secondaryAlarms,
  ) {
    return MindClockCard(
      key: const ValueKey<String>('today-secondary-alarms-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Báo thức phụ', style: mc.sectionTitleStyle),
                  Text(
                    'Đặt bao nhiêu tuỳ ý · Tắt 1 chạm · Không tính Chuỗi',
                    style: mc.captionStyle,
                  ),
                ],
              ),
              MindClockButton(
                key: const ValueKey<String>('today-add-another-alarm'),
                label: '+ Thêm nhanh',
                icon: MindClockIconKind.plus,
                variant: MindClockButtonVariant.secondary,
                expand: false,
                onPressed: () => _showQuickSecondaryAlarmSheet(context),
              ),
            ],
          ),
          if (secondaryAlarms.isNotEmpty) ...<Widget>[
            SizedBox(height: mc.space12),
            for (final AlarmConfig alarm in secondaryAlarms)
              Container(
                margin: EdgeInsets.only(bottom: mc.space8),
                padding: EdgeInsets.all(mc.space12),
                decoration: BoxDecoration(
                  color: mc.paper,
                  borderRadius: BorderRadius.circular(mc.radiusControl),
                  border: Border.all(
                    color: alarm.enabled ? mc.primary : mc.outline,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: MindClockPressable(
                        key: ValueKey<String>('alarm-edit-${alarm.id}'),
                        semanticLabel: 'Sửa ${alarm.label}',
                        onPressed: () => widget.onEditAlarm(alarm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              alarm.formattedTime,
                              key: ValueKey<String>(
                                  'alarm-card-time-${alarm.id}'),
                              style: mc.sectionTitleStyle.copyWith(
                                fontSize: 22,
                                color: alarm.enabled ? mc.ink : mc.inkMuted,
                              ),
                            ),
                            Text(
                              '${alarm.label} · ${alarm.repeatWeekdays.isEmpty ? "Một lần" : alarm.repeatWeekdays.map(WeeklyTimetable.shortWeekdayLabel).join(", ")}',
                              style: mc.captionStyle,
                            ),
                            Text(
                              widget.viewModel.statusLabelForAlarm(alarm),
                              style: mc.captionStyle.copyWith(
                                color: mc.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Switch(
                      key: ValueKey<String>('alarm-toggle-${alarm.id}'),
                      value: alarm.enabled,
                      onChanged: (bool next) =>
                          widget.viewModel.toggleAlarmEnabled(alarm.id, next),
                    ),
                    IconButton(
                      key: ValueKey<String>('alarm-delete-${alarm.id}'),
                      tooltip: 'Xoá báo thức phụ',
                      icon: const Icon(Icons.delete_outline, size: 20),
                      onPressed: () => widget.viewModel.deleteAlarm(alarm.id),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildDailyPracticeAndErrorRepairCard(
    BuildContext context,
    MindClockTheme mc,
  ) {
    final LearningProgressLedger ledger = widget.viewModel.learningLedger;
    final List<MistakeNotebookEntry> openMistakes = ledger.unresolvedMistakes;
    final int streakDays = widget.personalViewModel?.progressSummary.streak ??
        (widget.viewModel.hasCompletedAlarmToday ? 1 : 0);
    final progBand = DiagnosticQuestionBank.computeProgressiveBand(
      totalPracticed: ledger.totalPracticed,
      accuracyPercent: ledger.accuracyPercent,
      streakDays: streakDays,
    );

    return MindClockCard(
      key: const ValueKey<String>('today-daily-diagnostic-card'),
      highlighted: openMistakes.isNotEmpty,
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
                'Đề chuẩn THPT 3 Phần & Sửa lỗi hôm nay',
                style: mc.sectionTitleStyle.copyWith(fontSize: 19),
              ),
              MindClockStatusPill(
                label: progBand.labelVi,
                accentWarm: openMistakes.isNotEmpty,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Đã luyện ${ledger.totalPracticed} câu (Đúng ${ledger.accuracyPercent}%) · Đủ 3 Phần: Phần I (A-D) · Phần II (Đúng/Sai a,b,c,d) · Phần III (Trả lời ngắn).',
            style: mc.captionStyle.copyWith(
              color: mc.primary,
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            DiagnosticQuestionBank.currentCurriculumBannerVi(
              widget.viewModel.profile.gradeLevel,
            ),
            style: mc.captionStyle.copyWith(fontSize: 13, height: 1.35),
          ),
          SizedBox(height: mc.space8),
          Text(
            openMistakes.isNotEmpty
                ? 'Phát hiện ${openMistakes.length} lỗi sai cần khắc phục (${openMistakes.first.topicTitleVi}). Sửa đúng nhận ngay +5 Xu/lỗi!'
                : 'Luyện 3 câu chuẩn khối lớp mỗi ngày để phát hiện sớm chỗ nhầm công thức/đơn vị và nắm vững chuyên đề.',
            style: mc.bodyStyle.copyWith(fontSize: 15, height: 1.4),
          ),
          SizedBox(height: mc.space12),
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            children: <Widget>[
              if (openMistakes.isNotEmpty)
                MindClockButton(
                  key: const ValueKey<String>('today-fix-mistakes-btn'),
                  label: 'Sửa ${openMistakes.length} lỗi sai ngay (+5 Xu)',
                  icon: MindClockIconKind.check,
                  expand: false,
                  onPressed: () => showDiagnosticPracticeSheet(
                    context: context,
                    workspaceViewModel: widget.viewModel,
                    personalViewModel: widget.personalViewModel,
                    focusMistakeQuestionIds: openMistakes
                        .map((MistakeNotebookEntry m) => m.questionId)
                        .toList(growable: false),
                  ),
                ),
              MindClockButton(
                key: const ValueKey<String>('today-start-diagnostic-btn'),
                label: 'Luyện đề 3 Phần chuẩn THPT',
                icon: MindClockIconKind.book,
                variant: openMistakes.isEmpty
                    ? MindClockButtonVariant.primary
                    : MindClockButtonVariant.secondary,
                expand: false,
                onPressed: () => showDiagnosticPracticeSheet(
                  context: context,
                  workspaceViewModel: widget.viewModel,
                  personalViewModel: widget.personalViewModel,
                ),
              ),
              if (widget.onSelectTab != null)
                MindClockButton(
                  key: const ValueKey<String>('today-open-group-study-btn'),
                  label: 'Học nhóm & Thách đấu đề',
                  icon: MindClockIconKind.user,
                  variant: MindClockButtonVariant.subtle,
                  expand: false,
                  onPressed: () => widget.onSelectTab!(1),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
