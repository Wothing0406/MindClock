import 'package:flutter/material.dart';

import '../../../../data/services/method_channel_media_picker_gateway.dart';
import '../../../../domain/models/alarm_config.dart';
import '../../../../domain/models/study_profile.dart';
import '../../../../domain/models/subject_catalog.dart';
import '../../../../domain/models/timetable.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../../domain/services/morning_question_selector.dart';
import '../../../../domain/services/study_ai_gateway.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../../core/widgets/mindclock_pressable.dart';
import '../view_models/guest_workspace_view_model.dart';

class AlarmConfigScreen extends StatefulWidget {
  const AlarmConfigScreen({
    super.key,
    required this.viewModel,
    this.editingAlarm,
    this.mediaPickerGateway,
    this.studyAiGateway,
    this.initialModeOverride,
    required this.onSaved,
    required this.onCancel,
  });

  final GuestWorkspaceViewModel viewModel;
  final AlarmConfig? editingAlarm;
  final MediaPickerGateway? mediaPickerGateway;
  final StudyAiGateway? studyAiGateway;
  final AlarmMode? initialModeOverride;
  final ValueChanged<String> onSaved;
  final VoidCallback onCancel;

  @override
  State<AlarmConfigScreen> createState() => _AlarmConfigScreenState();
}

class _AlarmConfigScreenState extends State<AlarmConfigScreen> {
  late int _hour;
  late int _minute;
  late Set<int> _repeatWeekdays;
  late bool _enabled;
  late bool _soundEnabled;
  late AlarmSoundOption _soundOption;
  String? _customSoundPath;
  String? _customSoundLabel;
  bool _pickingCustomSound = false;
  bool _isPreviewPlaying = false;
  String? _soundStatusVi;
  late bool _vibrateEnabled;
  late AlarmMode _mode;
  late AlarmChallengeStyle _challengeStyle;
  String? _selectedSubjectCode; // null = tự động theo lịch học hôm nay
  late TextEditingController _labelController;

  @override
  void initState() {
    super.initState();
    final AlarmConfig? existing = widget.editingAlarm;
    final bool hasPrimaryAlready = widget.viewModel.alarms.any(
      (AlarmConfig a) => a.mode == AlarmMode.challenge && !a.isExtraChallenge,
    );
    if (existing != null) {
      _hour = existing.hour;
      _minute = existing.minute;
      _repeatWeekdays = Set<int>.from(existing.repeatWeekdays);
      _enabled = existing.enabled;
      _soundEnabled = existing.soundEnabled;
      _soundOption = existing.soundOption;
      _customSoundPath = existing.customSoundPath;
      _customSoundLabel = existing.customSoundLabel;
      _vibrateEnabled = existing.vibrateEnabled;
      _mode = existing.mode;
      _challengeStyle = existing.challengeStyle;
      _selectedSubjectCode = existing.subjectRule == AlarmSubjectRule.fixedSubject
          ? existing.subjectCode
          : null;
      _labelController = TextEditingController(text: existing.label);
    } else {
      final AlarmMode defaultMode = widget.initialModeOverride ??
          (hasPrimaryAlready ? AlarmMode.normal : AlarmMode.challenge);
      _hour = defaultMode == AlarmMode.challenge ? 6 : 7;
      _minute = 0;
      _repeatWeekdays = <int>{1, 2, 3, 4, 5};
      _enabled = true;
      _soundEnabled = true;
      _soundOption = AlarmSoundOption.gentleDawn;
      _vibrateEnabled = true;
      _mode = defaultMode;
      _challengeStyle = AlarmChallengeStyle.quickQuestion;
      _selectedSubjectCode = null;
      _labelController = TextEditingController(
        text: defaultMode == AlarmMode.challenge
            ? 'Báo thức Sáng Chính'
            : 'Báo thức phụ',
      );
    }
  }

  @override
  void dispose() {
    if (_isPreviewPlaying) {
      _mediaPicker.stopAudioPreview();
    }
    _labelController.dispose();
    super.dispose();
  }

  MediaPickerGateway get _mediaPicker =>
      widget.mediaPickerGateway ?? MethodChannelMediaPickerGateway();

  void _adjustTime({int deltaHours = 0, int deltaMinutes = 0}) {
    final int currentTotal = _hour * 60 + _minute;
    final int nextTotal =
        ((currentTotal + deltaHours * 60 + deltaMinutes) % 1440 + 1440) % 1440;
    setState(() {
      _hour = nextTotal ~/ 60;
      _minute = nextTotal % 60;
    });
  }

  Future<void> _pickClockDialog() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
      helpText: 'Chọn giờ báo thức',
      cancelText: 'Huỷ',
      confirmText: 'Chọn',
    );
    if (picked != null && mounted) {
      setState(() {
        _hour = picked.hour;
        _minute = picked.minute;
      });
    }
  }

  Future<void> _pickCustomAlarmAudio() async {
    if (_pickingCustomSound) return;
    await _mediaPicker.stopAudioPreview();
    setState(() {
      _isPreviewPlaying = false;
      _pickingCustomSound = true;
      _soundStatusVi = null;
    });
    final MediaPickResult res = await _mediaPicker.pickAlarmAudio();
    if (!mounted) return;
    setState(() {
      _pickingCustomSound = false;
      if (res.picked && res.localPath != null) {
        _soundOption = AlarmSoundOption.customLocal;
        _soundEnabled = true;
        _customSoundPath = res.localPath;
        _customSoundLabel = res.displayName ?? 'Nhạc báo thức đã chọn';
        _soundStatusVi = 'Đã chọn: $_customSoundLabel';
      } else if (!res.cancelled && res.errorMessageVi != null) {
        _soundStatusVi = res.errorMessageVi;
      }
    });
  }

  Future<void> _togglePreviewSound() async {
    if (_isPreviewPlaying) {
      await _mediaPicker.stopAudioPreview();
      if (!mounted) return;
      setState(() => _isPreviewPlaying = false);
      return;
    }
    if (_soundOption == AlarmSoundOption.silentVibrateOnly) return;
    if (_soundOption == AlarmSoundOption.customLocal &&
        (_customSoundPath == null || _customSoundPath!.isEmpty)) {
      setState(() {
        _soundStatusVi = 'Hãy chọn tệp nhạc trước khi nghe thử.';
      });
      return;
    }
    final bool started = await _mediaPicker.previewAudio(
      soundOption: _soundOption.id,
      customSoundPath: _customSoundPath,
      loop: false,
    );
    if (!mounted) return;
    setState(() {
      _isPreviewPlaying = started;
      _soundStatusVi =
          started ? 'Đang phát thử âm báo...' : 'Máy chưa hỗ trợ phát thử trực tiếp.';
    });
  }

  Future<void> _save() async {
    if (_isPreviewPlaying) {
      await _mediaPicker.stopAudioPreview();
    }
    final List<int> sortedWeekdays = _repeatWeekdays.toList()..sort();
    final bool isPrimaryChallenge = _mode == AlarmMode.challenge;

    AlarmConfig? existingPrimary;
    if (isPrimaryChallenge && widget.editingAlarm == null) {
      for (final AlarmConfig a in widget.viewModel.alarms) {
        if (a.mode == AlarmMode.challenge && !a.isExtraChallenge) {
          existingPrimary = a;
          break;
        }
      }
    }

    final String alarmId = widget.editingAlarm?.id ??
        existingPrimary?.id ??
        (isPrimaryChallenge
            ? 'primary_morning'
            : 'sec_${DateTime.now().microsecondsSinceEpoch}');

    final MorningQuestionProposal autoProposal =
        MorningQuestionSelector.resolveForAlarm(
      alarm: AlarmConfig(
        id: alarmId,
        hour: _hour,
        minute: _minute,
        repeatWeekdays: sortedWeekdays,
        mode: _mode,
        subjectRule: _selectedSubjectCode != null
            ? AlarmSubjectRule.fixedSubject
            : AlarmSubjectRule.todaySchedule,
        subjectCode: _selectedSubjectCode,
      ),
      profile: widget.viewModel.profile,
      timetable: widget.viewModel.timetable,
      weekday: DateTime.now().weekday,
    );

    final String cleanLabel = _labelController.text.trim();
    final AlarmConfig draft = AlarmConfig(
      id: alarmId,
      hour: _hour,
      minute: _minute,
      repeatWeekdays: sortedWeekdays,
      enabled: _enabled,
      soundEnabled:
          _soundEnabled && _soundOption != AlarmSoundOption.silentVibrateOnly,
      soundOption: _soundOption,
      customSoundPath:
          _soundOption == AlarmSoundOption.customLocal ? _customSoundPath : null,
      customSoundLabel:
          _soundOption == AlarmSoundOption.customLocal ? _customSoundLabel : null,
      vibrateEnabled: _vibrateEnabled,
      mode: _mode,
      challengeStyle: _challengeStyle,
      isExtraChallenge: widget.editingAlarm?.isExtraChallenge ?? false,
      subjectRule: isPrimaryChallenge
          ? (_selectedSubjectCode != null
              ? AlarmSubjectRule.fixedSubject
              : AlarmSubjectRule.todaySchedule)
          : AlarmSubjectRule.none,
      subjectCode: isPrimaryChallenge
          ? (_selectedSubjectCode ?? autoProposal.subjectCode)
          : null,
      label: cleanLabel.isNotEmpty
          ? cleanLabel
          : (isPrimaryChallenge ? 'Báo thức Sáng Chính' : 'Báo thức phụ'),
    );

    final result = await widget.viewModel.saveAlarm(draft);
    if (!mounted) return;
    widget.onSaved(result.messageVi);
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final String formattedSelected =
        '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}';
    final StudyProfile profile = widget.viewModel.profile;
    final List<String> candidateSubjects = <String>{
      ...profile.selectedSubjectCodes,
      'TOAN',
      'VAT_LY',
      'HOA_HOC',
      'TIENG_ANH',
      'NGU_VAN',
      'SINH_HOC',
    }.toList(growable: false);

    return Scaffold(
      backgroundColor: mc.paper,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(mc.space20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _mode == AlarmMode.challenge
                          ? 'Báo thức Sáng Chính'
                          : 'Báo thức phụ nhanh',
                      style: mc.screenTitleStyle,
                    ),
                  ),
                  MindClockPressable(
                    key: const ValueKey<String>('alarm-config-close'),
                    onPressed: widget.onCancel,
                    semanticLabel: 'Đóng cấu hình báo thức',
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: mc.space12),
                      child: Text(
                        'Đóng',
                        style: mc.bodyStrongStyle.copyWith(color: mc.primary),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: mc.space12),
              if (widget.viewModel.needsOsPermissions) ...<Widget>[
                const MindClockNoticeBanner(
                  message: AppStrings.alarmPermissionMissingExplain,
                ),
                SizedBox(height: mc.space8),
                ...widget.viewModel.missingPermissionActions.map(
                  (action) => Padding(
                    padding: EdgeInsets.only(bottom: mc.space8),
                    child: MindClockButton(
                      key: ValueKey<String>('config-perm-${action.wireAction}'),
                      label: widget.viewModel.labelForPermissionAction(action),
                      icon: MindClockIconKind.warning,
                      variant: MindClockButtonVariant.secondary,
                      onPressed: () =>
                          widget.viewModel.openPermissionSettings(action),
                    ),
                  ),
                ),
              ],
              MindClockCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: mc.space8,
                      children: <Widget>[
                        ChoiceChip(
                          key: const ValueKey<String>('alarm-mode-challenge'),
                          label: const Text('Sáng Chính · Giữ Chuỗi'),
                          selected: _mode == AlarmMode.challenge,
                          onSelected: (_) => setState(() {
                            _mode = AlarmMode.challenge;
                            if (_labelController.text == 'Báo thức phụ') {
                              _labelController.text = 'Báo thức Sáng Chính';
                            }
                          }),
                        ),
                        ChoiceChip(
                          key: const ValueKey<String>('alarm-mode-normal'),
                          label: const Text('Báo thức phụ'),
                          selected: _mode == AlarmMode.normal,
                          onSelected: (_) => setState(() {
                            _mode = AlarmMode.normal;
                            if (_labelController.text == 'Báo thức Sáng Chính') {
                              _labelController.text = 'Báo thức phụ';
                            }
                          }),
                        ),
                      ],
                    ),
                    SizedBox(height: mc.space8),
                    Text(
                      _mode == AlarmMode.challenge
                          ? 'Chuông duy nhất giữ Chuỗi ngày + cộng EXP + cộng Xu khi giải xong 1 câu sáng.'
                          : 'Báo thức phụ không giới hạn: reo đúng giờ, tắt 1 chạm, không kèm câu hỏi, không tính Chuỗi.',
                      style: mc.captionStyle,
                    ),
                  ],
                ),
              ),
              SizedBox(height: mc.space12),
              MindClockCard(
                highlighted: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: mc.space12,
                      runSpacing: mc.space8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        MindClockPressable(
                          key: const ValueKey<String>('alarm-open-clock-picker'),
                          onPressed: _pickClockDialog,
                          semanticLabel: 'Chạm để chọn giờ báo thức',
                          child: Text(
                            formattedSelected,
                            key: const ValueKey<String>(
                                'alarm-selected-time-text'),
                            style: mc.alarmHeroStyle.copyWith(color: mc.ink),
                          ),
                        ),
                        MindClockButton(
                          label: 'Chọn giờ',
                          icon: MindClockIconKind.clock,
                          variant: MindClockButtonVariant.secondary,
                          expand: false,
                          onPressed: _pickClockDialog,
                        ),
                      ],
                    ),
                    SizedBox(height: mc.space8),
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: mc.space8,
                      children: <Widget>[
                        _StepChip(
                          key: const ValueKey<String>('alarm-hour-minus'),
                          label: '-1g',
                          onPressed: () => _adjustTime(deltaHours: -1),
                        ),
                        _StepChip(
                          key: const ValueKey<String>('alarm-hour-plus'),
                          label: '+1g',
                          onPressed: () => _adjustTime(deltaHours: 1),
                        ),
                        _StepChip(
                          key: const ValueKey<String>('alarm-min-minus-5'),
                          label: '-5p',
                          onPressed: () => _adjustTime(deltaMinutes: -5),
                        ),
                        _StepChip(
                          key: const ValueKey<String>('alarm-min-plus-5'),
                          label: '+5p',
                          onPressed: () => _adjustTime(deltaMinutes: 5),
                        ),
                        _StepChip(
                          key: const ValueKey<String>('alarm-min-minus-1'),
                          label: '-1p',
                          onPressed: () => _adjustTime(deltaMinutes: -1),
                        ),
                        _StepChip(
                          key: const ValueKey<String>('alarm-min-plus-1'),
                          label: '+1p',
                          onPressed: () => _adjustTime(deltaMinutes: 1),
                        ),
                      ],
                    ),
                    SizedBox(height: mc.space12),
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: mc.space4,
                      children: <Widget>[
                        ActionChip(
                          key: const ValueKey<String>('repeat-preset-daily'),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          label: const Text('Mỗi ngày'),
                          onPressed: () => setState(
                              () => _repeatWeekdays = <int>{1, 2, 3, 4, 5, 6, 7}),
                        ),
                        ActionChip(
                          key: const ValueKey<String>('repeat-preset-weekdays'),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          label: const Text('Thứ 2–6'),
                          onPressed: () => setState(
                              () => _repeatWeekdays = <int>{1, 2, 3, 4, 5}),
                        ),
                        ActionChip(
                          key: const ValueKey<String>('repeat-preset-once'),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          label: const Text('Một lần'),
                          onPressed: () =>
                              setState(() => _repeatWeekdays = <int>{}),
                        ),
                      ],
                    ),
                    SizedBox(height: mc.space8),
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: mc.space8,
                      children: List<Widget>.generate(7, (int idx) {
                        final int day = idx + 1;
                        final bool selected = _repeatWeekdays.contains(day);
                        return MindClockPressable(
                          key: ValueKey<String>('repeat-day-$day'),
                          selected: selected,
                          semanticLabel: WeeklyTimetable.weekdayLabel(day),
                          onPressed: () {
                            setState(() {
                              if (selected) {
                                _repeatWeekdays.remove(day);
                              } else {
                                _repeatWeekdays.add(day);
                              }
                            });
                          },
                          child: Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected ? mc.primary : mc.paper,
                              borderRadius: BorderRadius.circular(mc.radiusChip),
                              border: Border.all(
                                color: selected ? mc.primary : mc.outline,
                              ),
                            ),
                            child: Text(
                              WeeklyTimetable.shortWeekdayLabel(day),
                              style: mc.chipLabelStyle.copyWith(
                                color: selected ? mc.onPrimary : mc.ink,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              SizedBox(height: mc.space12),
              if (_mode == AlarmMode.challenge)
                MindClockCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Môn câu hỏi sáng', style: mc.bodyStrongStyle),
                      SizedBox(height: mc.space8),
                      Wrap(
                        spacing: mc.space8,
                        runSpacing: mc.space8,
                        children: <Widget>[
                          ChoiceChip(
                            key: const ValueKey<String>('alarm-subj-auto'),
                            label: const Text('Tự động theo TKB'),
                            selected: _selectedSubjectCode == null,
                            onSelected: (_) =>
                                setState(() => _selectedSubjectCode = null),
                          ),
                          for (final String code in candidateSubjects)
                            ChoiceChip(
                              key: ValueKey<String>('alarm-subj-$code'),
                              label: Text(SubjectCatalog.nameFor(code)),
                              selected: _selectedSubjectCode == code,
                              onSelected: (_) =>
                                  setState(() => _selectedSubjectCode = code),
                            ),
                        ],
                      ),
                      SizedBox(height: mc.space12),
                      Wrap(
                        spacing: mc.space8,
                        runSpacing: mc.space8,
                        children: <Widget>[
                          ChoiceChip(
                            key: const ValueKey<String>(
                                'alarm-challenge-style-basic'),
                            label: const Text('1 câu chuẩn THPT (+10 EXP · +15 Xu)'),
                            selected: _challengeStyle ==
                                AlarmChallengeStyle.quickQuestion,
                            onSelected: (_) => setState(() => _challengeStyle =
                                AlarmChallengeStyle.quickQuestion),
                          ),
                          ChoiceChip(
                            key: const ValueKey<String>(
                                'alarm-challenge-style-advanced'),
                            label: const Text('Đề 4 ý Đúng/Sai (+20 EXP · +15 Xu)'),
                            selected:
                                _challengeStyle == AlarmChallengeStyle.miniQuiz,
                            onSelected: (_) => setState(() =>
                                _challengeStyle = AlarmChallengeStyle.miniQuiz),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else
                MindClockCard(
                  child: TextField(
                    key: const ValueKey<String>('alarm-secondary-label-input'),
                    controller: _labelController,
                    decoration: InputDecoration(
                      labelText: 'Nhãn nhắc (tuỳ chọn)',
                      hintText: 'VD: Đi học thêm, Nghỉ trưa...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(mc.radiusControl),
                      ),
                    ),
                  ),
                ),
              SizedBox(height: mc.space12),
              MindClockCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Âm chuông', style: mc.bodyStrongStyle),
                    SizedBox(height: mc.space8),
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: mc.space8,
                      children: AlarmSoundOption.values
                          .map((AlarmSoundOption opt) {
                        final bool selected = _soundOption == opt;
                        return ChoiceChip(
                          key: ValueKey<String>('sound-${opt.id}'),
                          label: Text(opt.labelVi),
                          selected: selected,
                          onSelected: (_) {
                            setState(() {
                              _soundOption = opt;
                              _soundEnabled =
                                  opt != AlarmSoundOption.silentVibrateOnly;
                            });
                          },
                        );
                      }).toList(growable: false),
                    ),
                    if (_soundOption == AlarmSoundOption.customLocal) ...<Widget>[
                      SizedBox(height: mc.space8),
                      MindClockButton(
                        key: const ValueKey<String>('pick-custom-alarm-audio-btn'),
                        label: _customSoundLabel != null
                            ? 'Đổi nhạc ($_customSoundLabel)'
                            : 'Chọn nhạc MP3 trên máy',
                        icon: MindClockIconKind.bell,
                        variant: MindClockButtonVariant.secondary,
                        expand: false,
                        onPressed:
                            _pickingCustomSound ? null : _pickCustomAlarmAudio,
                      ),
                    ],
                    if (_soundOption != AlarmSoundOption.silentVibrateOnly) ...<Widget>[
                      SizedBox(height: mc.space8),
                      MindClockButton(
                        key: const ValueKey<String>('preview-alarm-audio-btn'),
                        label:
                            _isPreviewPlaying ? 'Dừng nghe thử' : 'Nghe thử chuông',
                        icon: _isPreviewPlaying
                            ? MindClockIconKind.stop
                            : MindClockIconKind.volumeOn,
                        variant: MindClockButtonVariant.subtle,
                        expand: false,
                        onPressed: _togglePreviewSound,
                      ),
                    ],
                    if (_soundStatusVi != null) ...<Widget>[
                      SizedBox(height: mc.space4),
                      Text(_soundStatusVi!, style: mc.captionStyle),
                    ],
                  ],
                ),
              ),
              SizedBox(height: mc.space16),
              MindClockButton(
                key: const ValueKey<String>('save-alarm-config'),
                label: _mode == AlarmMode.challenge
                    ? 'Lưu Báo thức Sáng Chính'
                    : 'Lưu báo thức phụ',
                icon: MindClockIconKind.check,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return MindClockPressable(
      onPressed: onPressed,
      semanticLabel: label,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: mc.space12,
          vertical: mc.space8,
        ),
        decoration: BoxDecoration(
          color: mc.primarySoft,
          borderRadius: BorderRadius.circular(mc.radiusChip),
          border: Border.all(color: mc.outline),
        ),
        child: Text(
          label,
          style: mc.chipLabelStyle.copyWith(color: mc.ink),
        ),
      ),
    );
  }
}
