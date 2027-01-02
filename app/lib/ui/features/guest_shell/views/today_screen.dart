import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';

import '../../../../data/services/method_channel_schedule_widget_bridge.dart';
import '../../../../domain/models/alarm_config.dart';
import '../../../../domain/models/alarm_occurrence.dart';
import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/daily_study_plan.dart';
import '../../../../domain/models/daily_todo_task.dart';
import '../../../../domain/models/learning_progress_models.dart';
import '../../../../domain/models/study_focus_models.dart';
import '../../../../domain/models/study_profile.dart';
import '../../../../domain/models/timetable.dart';
import '../../../../domain/services/community_repository.dart';
import '../../../../domain/services/diagnostic_question_bank.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../../domain/services/morning_question_selector.dart';
import '../../../../domain/services/schedule_widget_bridge.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/math_formula_text.dart';
import '../../../core/widgets/mindclock_avatar_view.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../../core/widgets/mindclock_pressable.dart';
import '../../../core/widgets/mindclock_streak_badge.dart';
import '../../../shared/mastery_readiness_card.dart';
import '../../../shared/mindclock_toast.dart';
import '../../community/views/commitment_group_screen.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../../study_focus/view_models/study_focus_view_model.dart';
import '../view_models/guest_workspace_view_model.dart';
import 'day_schedule_timeline_card.dart';
import 'diagnostic_practice_sheet.dart';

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
    this.scheduleWidgetBridge,
    this.notifications,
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
  final ScheduleWidgetBridge? scheduleWidgetBridge;
  final List<MindClockNotificationItem>? notifications;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late int _selectedWeekday;
  late DateTime _currentTime;
  bool _isLightDayToday = false;
  Map<String, dynamic>? _morningMicroQuiz;
  String? _morningMicroQuizFeedback;
  bool _morningMicroQuizBusy = false;
  final Set<String> _readNotificationIds = <String>{};
  String? _lastSyncedWidgetJson;

  @override
  void initState() {
    super.initState();
    _selectedWeekday = DateTime.now().weekday;
    _currentTime = DateTime.now();
    _loadMorningMicroQuiz();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _syncUpgradedWidgetSnapshot();
      }
    });
  }

  List<MindClockNotificationItem> _buildNotifications({
    required AlarmConfig? nextAlarm,
    required int openMistakesCount,
    required int currentStreak,
  }) {
    final List<MindClockNotificationItem> base =
        widget.notifications != null && widget.notifications!.isNotEmpty
            ? widget.notifications!
            : <MindClockNotificationItem>[
                if (nextAlarm != null && nextAlarm.enabled)
                  MindClockNotificationItem(
                    id: 'alarm_${nextAlarm.id}',
                    category: MindClockNotificationCategory.alarm,
                    titleVi: 'Báo thức ${nextAlarm.formattedTime} đã sẵn sàng',
                    bodyVi: 'Chuông chạy trực tiếp trên máy kể cả khi mất mạng.',
                    timeLabelVi: 'Hôm nay',
                  ),
                if (openMistakesCount > 0)
                  MindClockNotificationItem(
                    id: 'mistakes_pending',
                    category: MindClockNotificationCategory.study,
                    titleVi: 'Còn $openMistakesCount câu sai cần ôn lại',
                    bodyVi: 'Ôn sớm giúp nhớ chắc và sẵn sàng vào màn thử thách.',
                    timeLabelVi: 'Gợi ý',
                  ),
                if (currentStreak > 0)
                  MindClockNotificationItem(
                    id: 'streak_$currentStreak',
                    category: MindClockNotificationCategory.achievement,
                    titleVi: 'Đang giữ chuỗi $currentStreak ngày',
                    bodyVi: 'Hoàn thành 1 câu sáng mỗi ngày để duy trì nhịp học.',
                    timeLabelVi: 'Thành tích',
                  ),
                const MindClockNotificationItem(
                  id: 'sleep_evening_guard',
                  category: MindClockNotificationCategory.sleep,
                  titleVi: 'Nhắc nhịp nghỉ buổi tối',
                  bodyVi: 'Sau 20:00 nên uống nước ấm, giảm màn hình và ngủ đúng giờ.',
                  timeLabelVi: '20:00',
                ),
              ];
    return base
        .map(
          (MindClockNotificationItem item) => item.copyWith(
            isRead: item.isRead || _readNotificationIds.contains(item.id),
          ),
        )
        .toList(growable: false);
  }

  void _syncUpgradedWidgetSnapshot() {
    final int currentStreak = widget.personalViewModel?.progressSummary.streak ??
        (widget.viewModel.hasCompletedAlarmToday ? 1 : 0);
    final MasteryReadinessData masteryData = MasteryReadinessData.fromLedger(
      ledger: widget.viewModel.learningLedger,
      selectedSubjectCodes: widget.viewModel.profile.selectedSubjectCodes,
      now: _currentTime,
    );
    final ScheduleWidgetSnapshot base =
        widget.viewModel.buildWidgetSnapshotForDate(_currentTime);
    final String encoded = jsonEncode(<String, dynamic>{
      ...base.toJson(),
      'streakDays': currentStreak,
      'masteryLabelVi': masteryData.widgetLabelVi,
      'nextAlarmLabelVi': base.nextAlarmLabelVi,
    });
    if (encoded == _lastSyncedWidgetJson) return;
    _lastSyncedWidgetJson = encoded;
    final ScheduleWidgetBridge bridge =
        widget.scheduleWidgetBridge ?? const MethodChannelScheduleWidgetBridge();
    unawaited(bridge.syncWidgetSnapshotJson(encoded));
  }

  Future<void> _loadMorningMicroQuiz() async {
    final personalVm = widget.personalViewModel;
    if (personalVm == null) return;
    final Map<String, dynamic>? data =
        await personalVm.fetchMorningMicroQuizIfSignedIn();
    if (mounted && data != null) {
      setState(() {
        _morningMicroQuiz = data;
      });
    }
  }

  @override
  void dispose() {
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

  Future<void> _showQuickSecondaryAlarmSheet(
    BuildContext context, {
    AlarmConfig? editingAlarm,
  }) async {
    int hour = editingAlarm?.hour ??
        (_currentTime.hour >= 18 && _currentTime.hour < 21
            ? _currentTime.hour + 1
            : 20);
    int minute = editingAlarm?.minute ?? 0;
    String selectedSubject = editingAlarm?.subjectCode ?? 'TOAN';
    bool requireChallengeToStop =
        editingAlarm != null ? editingAlarm.mode == AlarmMode.challenge : true;
    final Set<int> repeatDays = editingAlarm != null
        ? Set<int>.from(editingAlarm.repeatWeekdays)
        : <int>{1, 2, 3, 4, 5, 6, 7};
    final TextEditingController labelCtrl =
        TextEditingController(text: editingAlarm?.label ?? '');

    const List<(int, int)> quickStudySlots = <(int, int)>[
      (14, 0),
      (19, 30),
      (20, 0),
      (20, 30),
      (21, 0),
    ];
    const List<(String, String)> studySubjects = <(String, String)>[
      ('TOAN', 'Toán'),
      ('VAT_LY', 'Vật lí'),
      ('HOA_HOC', 'Hóa học'),
      ('TIENG_ANH', 'Tiếng Anh'),
      ('NGU_VAN', 'Ngữ văn'),
    ];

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
                            'Đặt chuông hẹn giờ học',
                            style: mc.sectionTitleStyle,
                          ),
                        ),
                        MindClockStatusPill(
                          label: requireChallengeToStop
                              ? 'Reo chuông · Giải câu'
                              : 'Chuông nhắc thường',
                          accentWarm: requireChallengeToStop,
                        ),
                      ],
                    ),
                    SizedBox(height: mc.space8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: <Widget>[
                          for (final (int ph, int pm) in quickStudySlots)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                key: ValueKey<String>(
                                  'quick-study-preset-${ph.toString().padLeft(2, '0')}${pm.toString().padLeft(2, '0')}',
                                ),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                label: Text(
                                  '${ph.toString().padLeft(2, '0')}:${pm.toString().padLeft(2, '0')}',
                                ),
                                selected: hour == ph && minute == pm,
                                onSelected: (_) => setSheetState(() {
                                  hour = ph;
                                  minute = pm;
                                }),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(height: mc.space8),
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: mc.space4,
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
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              label: const Text('-1g'),
                              onPressed: () => step(dh: -1),
                            ),
                            ActionChip(
                              key:
                                  const ValueKey<String>('quick-sec-hour-plus'),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              label: const Text('+1g'),
                              onPressed: () => step(dh: 1),
                            ),
                            ActionChip(
                              key: const ValueKey<String>(
                                  'quick-sec-min-minus-5'),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              label: const Text('-5p'),
                              onPressed: () => step(dm: -5),
                            ),
                            ActionChip(
                              key:
                                  const ValueKey<String>('quick-sec-min-plus-5'),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              label: const Text('+5p'),
                              onPressed: () => step(dm: 5),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: mc.space8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: <Widget>[
                          ChoiceChip(
                            key: const ValueKey<String>(
                                'quick-study-mode-challenge'),
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            label: const Text('Giải 1 câu tắt chuông'),
                            selected: requireChallengeToStop,
                            onSelected: (_) => setSheetState(
                                () => requireChallengeToStop = true),
                          ),
                          const SizedBox(width: 6),
                          ChoiceChip(
                            key: const ValueKey<String>(
                                'quick-study-mode-normal'),
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            label: const Text('Tắt 1 chạm'),
                            selected: !requireChallengeToStop,
                            onSelected: (_) => setSheetState(
                                () => requireChallengeToStop = false),
                          ),
                        ],
                      ),
                    ),
                    if (requireChallengeToStop) ...<Widget>[
                      const SizedBox(height: 6),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: <Widget>[
                            for (final (String code, String name)
                                in studySubjects)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  key: ValueKey<String>(
                                      'quick-study-subj-$code'),
                                  visualDensity: VisualDensity.compact,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  label: Text(name),
                                  selected: selectedSubject == code,
                                  onSelected: (_) => setSheetState(
                                      () => selectedSubject = code),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    SizedBox(height: mc.space8),
                    TextField(
                      key: const ValueKey<String>('quick-secondary-label'),
                      controller: labelCtrl,
                      decoration: InputDecoration(
                        hintText:
                            'Ghi chú hẹn học (VD: Tự học Toán tối, Ôn Lý...)',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(mc.radiusControl),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List<Widget>.generate(7, (int idx) {
                          final int d = idx + 1;
                          final bool sel = repeatDays.contains(d);
                          return Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: FilterChip(
                              key: ValueKey<String>('quick-sec-day-$d'),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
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
                            ),
                          );
                        }),
                      ),
                    ),
                    SizedBox(height: mc.space12),
                    MindClockButton(
                      key: const ValueKey<String>('quick-secondary-save'),
                      label: editingAlarm != null
                          ? 'Lưu thay đổi chuông'
                          : 'Đặt chuông hẹn học',
                      icon: MindClockIconKind.bell,
                      onPressed: () async {
                        final List<int> sorted = repeatDays.toList()..sort();
                        final String rawLabel = labelCtrl.text.trim();
                        final String inferredSubj =
                            DayScheduleTimelineCard.inferSubjectCode(rawLabel) ??
                                selectedSubject;
                        final String subjName =
                            DiagnosticQuestionBank.subjectLabelOf(inferredSubj);
                        final AlarmConfig draft = AlarmConfig(
                          id: editingAlarm?.id ??
                              'study_${DateTime.now().microsecondsSinceEpoch}',
                          hour: hour,
                          minute: minute,
                          repeatWeekdays: sorted,
                          enabled: editingAlarm?.enabled ?? true,
                          mode: requireChallengeToStop
                              ? AlarmMode.challenge
                              : AlarmMode.normal,
                          isExtraChallenge: editingAlarm?.isExtraChallenge ??
                              requireChallengeToStop,
                          challengeStyle: editingAlarm?.challengeStyle ??
                              AlarmChallengeStyle.quickQuestion,
                          subjectRule: requireChallengeToStop
                              ? AlarmSubjectRule.fixedSubject
                              : AlarmSubjectRule.none,
                          subjectCode:
                              requireChallengeToStop ? inferredSubj : null,
                          label: rawLabel.isNotEmpty
                              ? rawLabel
                              : 'Hẹn giờ học $subjName',
                        );
                        await widget.viewModel.saveAlarm(draft);
                        if (sheetCtx.mounted) {
                          Navigator.of(sheetCtx).pop();
                        }
                      },
                    ),
                    if (editingAlarm != null) ...<Widget>[
                      SizedBox(height: mc.space8),
                      MindClockButton(
                        key: const ValueKey<String>('quick-secondary-delete'),
                        label: 'Xoá lịch hẹn giờ này',
                        icon: MindClockIconKind.trash,
                        variant: MindClockButtonVariant.subtle,
                        onPressed: () async {
                          await widget.viewModel.deleteAlarm(editingAlarm.id);
                          if (sheetCtx.mounted) {
                            Navigator.of(sheetCtx).pop();
                          }
                        },
                      ),
                    ],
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
    final int bestStreak = widget.personalViewModel?.progressSummary.bestStreak ?? currentStreak;
    final int lostStreakDays = widget.personalViewModel?.progressSummary.lostStreakDays ?? 0;
    final bool todaySparkDone =
        (widget.personalViewModel?.progressSummary.todayCompleted ?? false) ||
            widget.viewModel.hasCompletedAlarmToday;
    final List<bool>? recentCompletedFlags =
        widget.personalViewModel?.progressSummary.recentDays.isNotEmpty == true
            ? widget.personalViewModel!.progressSummary.recentDays
                .map((dynamic d) => d.completed == true)
                .toList()
            : null;
    final CafeEconomyState econ = widget.viewModel.cafeEconomy;
    final int cafeCoins = econ.cafeCoins;
    final int stars = econ.stars;
    final int breakTickets = econ.breakTickets;
    final int streakShields = econ.streakShields;
    final MasteryReadinessData masteryData = MasteryReadinessData.fromLedger(
      ledger: widget.viewModel.learningLedger,
      selectedSubjectCodes: profile.selectedSubjectCodes,
      now: _currentTime,
    );
    final List<MindClockNotificationItem> notifItems = _buildNotifications(
      nextAlarm: nextEnabledAlarm,
      openMistakesCount: widget.viewModel.learningLedger.unresolvedMistakes.length,
      currentStreak: currentStreak,
    );
    final int unreadNotifCount = notifItems.where((i) => !i.isRead).length;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncUpgradedWidgetSnapshot();
    });

    return SingleChildScrollView(
      padding: EdgeInsets.all(mc.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Wrap(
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
                  ],
                ),
              ),
              NotificationBellButton(
                buttonKey: const ValueKey<String>('today-notification-bell-btn'),
                unreadCount: unreadNotifCount,
                onPressed: () {
                  NotificationCenterSheet.show(
                    context,
                    items: notifItems,
                    onMarkRead: (String id) {
                      setState(() => _readNotificationIds.add(id));
                    },
                    onMarkAllRead: () {
                      setState(() {
                        for (final MindClockNotificationItem item in notifItems) {
                          _readNotificationIds.add(item.id);
                        }
                      });
                      MindClockToast.show(
                        context,
                        'Đã đánh dấu đọc tất cả thông báo.',
                        tone: MindClockToastTone.success,
                      );
                    },
                  );
                },
              ),
            ],
          ),
          SizedBox(height: mc.space8),
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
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
                MindClockButton(
                  key: const ValueKey<String>('today-buy-break-ticket'),
                  label: 'Mua vé (100 Xu)',
                  variant: MindClockButtonVariant.secondary,
                  expand: false,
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
                    MindClockToast.show(
                      context,
                      err ??
                          'Đã mua 1 Vé Phá Chuông dự phòng (tối đa giữ 1/1 vé trong túi).',
                      tone: err == null
                          ? MindClockToastTone.success
                          : MindClockToastTone.warning,
                    );
                  },
                ),
            ],
          ),

          MindClockStreakFlameBanner(
            pillKey: const ValueKey<String>('today-header-streak-pill'),
            streakDays: currentStreak,
            bestStreakDays: bestStreak,
            lostStreakDays: lostStreakDays,
            todayCompleted: todaySparkDone,
            recentCompletedFlags: recentCompletedFlags,
            streakShields: streakShields,
            shieldCostCoins: CafeEconomyState.streakShieldCostCoins,
            cafeCoins: cafeCoins,
            onSparkToday: widget.onOpenMorningQuestionPopup ?? widget.onCreateAlarm,
            onRecoverWithShield: () async {
              final personalVm = widget.personalViewModel;
              if (personalVm == null) return;
              try {
                final Map<String, dynamic>? res =
                    await personalVm.recoverRemoteYesterdayStreakIfSignedIn(
                  mode: 'shield',
                );
                final Map<String, dynamic>? remoteWallet =
                    res?['wallet'] as Map<String, dynamic>?;
                if (remoteWallet != null && mounted) {
                  await widget.viewModel
                      .applyRemoteWalletSnapshot(remoteWallet);
                }
                if (!context.mounted) return;
                MindClockToast.show(
                  context,
                  res?['messageVi'] as String? ??
                      'Đã dùng 1 Khiên nối lại chuỗi hôm qua!',
                  tone: MindClockToastTone.success,
                );
              } catch (e) {
                if (!context.mounted) return;
                MindClockToast.show(
                  context,
                  'Chưa dùng được Khiên: $e',
                  tone: MindClockToastTone.error,
                );
              }
            },
            onRecoverWithQuest: () async {
              final personalVm = widget.personalViewModel;
              if (personalVm == null) return;
              try {
                final Map<String, dynamic>? quest =
                    await personalVm.startRemoteStreakRecoverQuestIfSignedIn();
                if (quest == null || !context.mounted) return;
                final String questToken = quest['questToken'] as String? ?? '';
                final List<dynamic> rawQuestions =
                    quest['questions'] as List<dynamic>? ?? const <dynamic>[];
                if (questToken.isEmpty || rawQuestions.isEmpty) return;

                final Map<String, TextEditingController> controllers =
                    <String, TextEditingController>{};
                for (final dynamic item in rawQuestions) {
                  if (item is Map<String, dynamic>) {
                    final String qid = item['questionId'] as String? ?? '';
                    controllers[qid] = TextEditingController();
                  }
                }

                final bool? submitted = await showDialog<bool>(
                  context: context,
                  builder: (BuildContext dialogCtx) {
                    return AlertDialog(
                      title: const Text('Cày 3 câu cứu chuỗi'),
                      content: SizedBox(
                        width: double.maxFinite,
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              for (int i = 0; i < rawQuestions.length; i++)
                                if (rawQuestions[i] is Map<String, dynamic>) ...<Widget>[
                                  Text(
                                    'Câu ${i + 1}/3 · ${(rawQuestions[i] as Map<String, dynamic>)['subjectCode'] ?? ''}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${(rawQuestions[i] as Map<String, dynamic>)['prompt'] ?? ''}',
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: controllers[
                                        (rawQuestions[i] as Map<String, dynamic>)['questionId']
                                                as String? ??
                                            ''],
                                    decoration: const InputDecoration(
                                      hintText: 'Nhập đáp án ngắn...',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                            ],
                          ),
                        ),
                      ),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () => Navigator.of(dialogCtx).pop(false),
                          child: const Text('Đóng'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(dialogCtx).pop(true),
                          child: const Text('Nộp 3 câu'),
                        ),
                      ],
                    );
                  },
                );

                final List<Map<String, dynamic>> answers = rawQuestions
                    .whereType<Map<String, dynamic>>()
                    .map((Map<String, dynamic> q) {
                  final String qid = q['questionId'] as String? ?? '';
                  return <String, dynamic>{
                    'questionId': qid,
                    'answer': controllers[qid]?.text.trim() ?? '',
                  };
                }).toList(growable: false);

                for (final TextEditingController ctrl in controllers.values) {
                  ctrl.dispose();
                }

                if (submitted != true) return;
                final Map<String, dynamic>? res =
                    await personalVm.recoverRemoteYesterdayStreakIfSignedIn(
                  mode: 'quest',
                  questToken: questToken,
                  answers: answers,
                );
                final Map<String, dynamic>? remoteWallet =
                    res?['wallet'] as Map<String, dynamic>?;
                if (remoteWallet != null && mounted) {
                  await widget.viewModel
                      .applyRemoteWalletSnapshot(remoteWallet);
                }
                if (!context.mounted) return;
                MindClockToast.show(
                  context,
                  res?['messageVi'] as String? ??
                      'Đã nối lại chuỗi ngày thành công!',
                  tone: MindClockToastTone.success,
                );
              } catch (e) {
                if (!context.mounted) return;
                MindClockToast.show(
                  context,
                  'Chưa nối lại được chuỗi: $e',
                  tone: MindClockToastTone.error,
                );
              }
            },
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
              MindClockToast.show(
                context,
                err ??
                    'Đã trang bị thêm 1 Thẻ Bảo Lưu Chuỗi! Chuỗi sáng của bạn đã được bảo vệ.',
                tone: err == null
                    ? MindClockToastTone.success
                    : MindClockToastTone.warning,
              );
            },
          ),

          Container(
            key: const ValueKey<String>('today-3step-roadmap-card'),
            width: double.infinity,
            margin: EdgeInsets.only(top: mc.space12),
            padding: EdgeInsets.all(mc.space12),
            decoration: BoxDecoration(
              color: mc.surface,
              borderRadius: BorderRadius.circular(mc.radiusCard),
              border: Border.all(color: mc.primary),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Việc hôm nay (3 bước)',
                        style: mc.sectionTitleStyle,
                      ),
                    ),
                    MindClockButton(
                      key: const ValueKey<String>('today-light-day-toggle-btn'),
                      label: _isLightDayToday ? 'Tắt ngày nhẹ' : 'Hôm nay bận',
                      variant: MindClockButtonVariant.secondary,
                      expand: false,
                      onPressed: () {
                        setState(() {
                          _isLightDayToday = !_isLightDayToday;
                        });
                      },
                    ),
                  ],
                ),
                SizedBox(height: mc.space4),
                Text(
                  _isLightDayToday
                      ? 'Đang bật Ngày nhẹ 2 phút — hôm nay chỉ cần giải 1 câu giữ lửa.'
                      : '1. Giải 1 câu giữ lửa (2p) · 2. Đốt ca 15p tại Quán học · 3. Gỡ 1 lỗi sai',
                  style: mc.captionStyle.copyWith(color: mc.inkMuted),
                ),
                SizedBox(height: mc.space8),
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space8,
                  children: <Widget>[
                    if (!todaySparkDone)
                      MindClockButton(
                        key: const ValueKey<String>('today-step1-spark-btn'),
                        label: primaryAlarm != null ? 'Giải câu sáng' : 'Đặt báo thức',
                        expand: false,
                        onPressed: primaryAlarm != null
                            ? (widget.onOpenMorningQuestionPopup ?? widget.onCreateAlarm)
                            : widget.onCreateAlarm,
                      ),
                    if (!_isLightDayToday)
                      MindClockButton(
                        key: const ValueKey<String>('today-step2-cafe-btn'),
                        label: 'Vào bàn học',
                        variant: todaySparkDone
                            ? MindClockButtonVariant.primary
                            : MindClockButtonVariant.secondary,
                        expand: false,
                        onPressed: () => widget.onSelectTab?.call(1),
                      ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: mc.space12),
          MasteryReadinessCard(
            data: masteryData,
            actionLabel:
                widget.viewModel.learningLedger.unresolvedMistakes.isNotEmpty
                    ? 'Sửa lỗi ngay'
                    : 'Luyện nhanh',
            onStartChallenge: () => showDiagnosticPracticeSheet(
              context: context,
              workspaceViewModel: widget.viewModel,
              personalViewModel: widget.personalViewModel,
              focusMistakeQuestionIds: widget
                  .viewModel.learningLedger.unresolvedMistakes
                  .map((MistakeNotebookEntry m) => m.questionId)
                  .toList(growable: false),
            ),
          ),

          if (_morningMicroQuiz != null)
            Container(
              key: const ValueKey<String>('today-morning-micro-quiz-card'),
              width: double.infinity,
              margin: EdgeInsets.only(top: mc.space12),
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
                          'Môn đầu hôm nay · ${_morningMicroQuiz!['subjectCode'] ?? 'TOAN'}',
                          style: mc.sectionTitleStyle,
                        ),
                      ),
                      MindClockStatusPill(
                        label:
                            '${_morningMicroQuiz!['tierLabelVi'] ?? 'Mức 1'}',
                        accentWarm: false,
                      ),
                    ],
                  ),
                  SizedBox(height: mc.space8),
                  if (_morningMicroQuiz!['completedToday'] == true)
                    Text(
                      _morningMicroQuizFeedback ??
                          'Đã chốt câu sáng hôm nay (+5 XP)!',
                      style: mc.bodyStyle.copyWith(
                        color: mc.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  else ...<Widget>[
                    Text(
                      '${_morningMicroQuiz!['prompt'] ?? ''}',
                      style: mc.bodyStyle.copyWith(fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: mc.space8),
                    for (int i = 0;
                        i <
                            ((_morningMicroQuiz!['options'] as List<dynamic>?)
                                    ?.length ??
                                0);
                        i++)
                      Padding(
                        padding: EdgeInsets.only(bottom: mc.space8),
                        child: MindClockButton(
                          label:
                              '${(_morningMicroQuiz!['options'] as List<dynamic>)[i]}',
                          variant: MindClockButtonVariant.secondary,
                          onPressed: _morningMicroQuizBusy
                              ? null
                              : () async {
                                  final personalVm = widget.personalViewModel;
                                  if (personalVm == null) return;
                                  setState(() {
                                    _morningMicroQuizBusy = true;
                                    _morningMicroQuizFeedback = null;
                                  });
                                  try {
                                    final Map<String, dynamic>? res =
                                        await personalVm
                                            .submitMorningMicroQuizIfSignedIn(
                                      questionId:
                                          '${_morningMicroQuiz!['questionId'] ?? ''}',
                                      selectedIndex: i,
                                    );
                                    if (!mounted || res == null) return;
                                    setState(() {
                                      if (res['correct'] == true) {
                                        _morningMicroQuiz = <String, dynamic>{
                                          ..._morningMicroQuiz!,
                                          'completedToday': true,
                                        };
                                        _morningMicroQuizFeedback =
                                            res['messageVi'] as String? ??
                                                'Chuẩn luôn! +5 XP';
                                      } else {
                                        _morningMicroQuizFeedback =
                                            res['hintVi'] as String? ??
                                                res['messageVi'] as String? ??
                                                'Thử lại nhé!';
                                      }
                                    });
                                  } finally {
                                    if (mounted) {
                                      setState(() {
                                        _morningMicroQuizBusy = false;
                                      });
                                    }
                                  }
                                },
                        ),
                      ),
                    if (_morningMicroQuizFeedback != null)
                      Text(
                        _morningMicroQuizFeedback!,
                        style: mc.captionStyle.copyWith(
                          color: mc.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ],
              ),
            ),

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
                  child: _TodayRealtimeClockColumn(
                    nextEnabledAlarm: nextEnabledAlarm,
                    formatCountdown: _formatAlarmCountdown,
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
                      SizedBox(width: mc.space4),
                      MindClockPressable(
                        key: const ValueKey<String>('today-edit-confirmed-plan-btn'),
                        semanticLabel: 'Sửa lộ trình',
                        onPressed: widget.onOpenTimetableAndProfile,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: mc.space8,
                            vertical: mc.space4,
                          ),
                          child: Text(
                            'Sửa lộ trình',
                            style: mc.captionStyle.copyWith(
                              color: mc.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: mc.space4),
                  for (final DailyPlanItem item
                      in widget.viewModel.profile.confirmedPlan!.items)
                    Padding(
                      padding: EdgeInsets.only(top: mc.space4),
                      child: MathFormulaText(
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
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  return Wrap(
                    spacing: mc.space8,
                    runSpacing: mc.space8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            MindClockIcon(
                              MindClockIconKind.warning,
                              color: mc.ink,
                              size: 20,
                            ),
                            SizedBox(width: mc.space8),
                            Flexible(
                              child: Text(
                                'Cấp quyền hệ thống để chuông reo trên màn khóa.',
                                style: mc.captionStyle.copyWith(
                                  color: mc.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.viewModel.missingPermissionActions.isNotEmpty)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth,
                          ),
                          child: MindClockPressable(
                            key: const ValueKey<String>(
                                'today-grant-perm-quick'),
                            onPressed: () =>
                                widget.viewModel.openPermissionSettings(
                              widget.viewModel.missingPermissionActions.first,
                            ),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: mc.space12,
                                vertical: mc.space4 + 2,
                              ),
                              decoration: BoxDecoration(
                                color: mc.surface,
                                borderRadius:
                                    BorderRadius.circular(mc.radiusChip),
                                border: Border.all(color: mc.sunrise),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Cấp quyền',
                                  style: mc.chipLabelStyle
                                      .copyWith(color: mc.ink),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],

          _buildPrimaryAlarmSection(mc, primaryAlarm, morningProposal),
          SizedBox(height: mc.space16),

          _buildDailyPracticeAndErrorRepairCard(context, mc),
          SizedBox(height: mc.space16),

          _buildSecondaryAlarmsSection(context, mc, secondaryAlarms),
          SizedBox(height: mc.space16),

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
              label: 'Đặt báo thức',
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
          MathFormulaText(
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
                  label: 'Giải câu sáng',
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
      highlighted: secondaryAlarms.any((AlarmConfig a) => a.enabled),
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
                  Text('Lịch hẹn giờ học', style: mc.sectionTitleStyle),
                  Text(
                    'Đến giờ tự reo chuông như báo thức để gọi vào bàn học',
                    style: mc.captionStyle,
                  ),
                ],
              ),
              Wrap(
                spacing: mc.space8,
                runSpacing: mc.space4,
                children: <Widget>[
                  MindClockButton(
                    key: const ValueKey<String>('today-add-another-alarm'),
                    label: '+ Đặt hẹn học',
                    icon: MindClockIconKind.bell,
                    variant: MindClockButtonVariant.primary,
                    expand: false,
                    onPressed: () => _showQuickSecondaryAlarmSheet(context),
                  ),
                  if (widget.communityRepository != null)
                    MindClockButton(
                      key: const ValueKey<String>(
                          'today-open-group-schedule-btn'),
                      label: 'Hẹn nhóm',
                      icon: MindClockIconKind.user,
                      variant: MindClockButtonVariant.secondary,
                      expand: false,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CommitmentGroupScreen(
                              repository: widget.communityRepository!,
                              workspaceViewModel: widget.viewModel,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
          if (secondaryAlarms.isEmpty) ...<Widget>[
            SizedBox(height: mc.space8),
            Text(
              'Bạn chưa đặt chuông hẹn giờ học nào. Bấm "+ Đặt hẹn học" (VD: 19:30 Toán, 20:00 Vật lí) hoặc bấm chuông ở Lịch tuần bên dưới để máy tự reo khi tới giờ.',
              style: mc.captionStyle,
            ),
          ] else ...<Widget>[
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
                        onPressed: () => _showQuickSecondaryAlarmSheet(
                          context,
                          editingAlarm: alarm,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Wrap(
                              spacing: mc.space8,
                              crossAxisAlignment: WrapCrossAlignment.center,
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
                                MindClockStatusPill(
                                  label: alarm.mode == AlarmMode.challenge
                                      ? 'Giải câu tắt chuông'
                                      : 'Chuông nhắc',
                                  accentWarm: alarm.mode == AlarmMode.challenge,
                                ),
                              ],
                            ),
                            Text(
                              '${alarm.label} · ${alarm.repeatWeekdays.isEmpty ? "Một lần" : alarm.repeatWeekdays.map(WeeklyTimetable.shortWeekdayLabel).join(", ")}',
                              style: mc.captionStyle,
                            ),
                            if (alarm.enabled)
                              Text(
                                '${_formatAlarmCountdown(alarm, _currentTime)} · ${widget.viewModel.statusLabelForAlarm(alarm)}',
                                style: mc.captionStyle.copyWith(
                                  color: mc.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            else
                              Text(
                                'Đang tắt chuông',
                                style: mc.captionStyle,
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
                      tooltip: 'Xoá lịch hẹn giờ học',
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
                'Luyện đề & Sửa lỗi',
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
            'Đã luyện ${ledger.totalPracticed} câu · Chính xác ${ledger.accuracyPercent}%',
            style: mc.captionStyle.copyWith(
              color: mc.primary,
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
          SizedBox(height: mc.space8),
          MathFormulaText(
            openMistakes.isNotEmpty
                ? 'Còn ${openMistakes.length} câu sai cần ôn lại (${DiagnosticQuestion.cleanStudentUiText(openMistakes.first.topicTitleVi)}).'
                : 'Luyện nhanh theo môn mỗi ngày để phát hiện sớm lỗi sai và nắm chắc bài học.',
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
                  label: 'Sửa lỗi (+5 Xu)',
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
                label: 'Làm đề mới',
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
                  label: 'Vào quán học',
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

class _TodayRealtimeClockColumn extends StatefulWidget {
  const _TodayRealtimeClockColumn({
    required this.nextEnabledAlarm,
    required this.formatCountdown,
  });

  final AlarmConfig? nextEnabledAlarm;
  final String Function(AlarmConfig alarm, DateTime now) formatCountdown;

  @override
  State<_TodayRealtimeClockColumn> createState() =>
      _TodayRealtimeClockColumnState();
}

class _TodayRealtimeClockColumnState extends State<_TodayRealtimeClockColumn> {
  late DateTime _now;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final AlarmConfig? nextAlarm = widget.nextEnabledAlarm;
    return Column(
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
                '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}',
                key: const ValueKey<String>('today-realtime-clock-hm'),
                style: mc.alarmHeroStyle.copyWith(
                  fontSize: 32,
                  letterSpacing: -1,
                  color: mc.ink,
                ),
              ),
              SizedBox(width: mc.space4),
              Text(
                ':${_now.second.toString().padLeft(2, '0')}',
                key: const ValueKey<String>('today-realtime-clock-sec'),
                style: mc.alarmHeroStyle.copyWith(
                  fontSize: 18,
                  color: mc.primary,
                ),
              ),
            ],
          ),
        ),
        Text(
          '${WeeklyTimetable.weekdayLabel(_now.weekday)}, ${_now.day.toString().padLeft(2, '0')}/${_now.month.toString().padLeft(2, '0')}',
          style: mc.captionStyle.copyWith(color: mc.inkMuted),
        ),
        if (nextAlarm != null && nextAlarm.enabled)
          Padding(
            padding: EdgeInsets.only(top: mc.space4),
            child: Text(
              '${widget.formatCountdown(nextAlarm, _now)} (${nextAlarm.formattedTime})',
              style: mc.captionStyle.copyWith(
                color: mc.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
