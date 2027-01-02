import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../data/services/method_channel_media_picker_gateway.dart';
import '../../../../domain/models/alarm_config.dart';
import '../../../../domain/models/daily_todo_task.dart';
import '../../../../domain/models/subject_catalog.dart';
import '../../../../domain/models/timetable.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../../core/widgets/mindclock_pressable.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../view_models/guest_workspace_view_model.dart';

class DayScheduleTimelineCard extends StatefulWidget {
  const DayScheduleTimelineCard({
    super.key,
    required this.viewModel,
    required this.selectedDate,
    required this.now,
    required this.onSelectWeekday,
    this.personalViewModel,
    this.mediaPickerGateway,
    this.onOpenFullTimetable,
  });

  final GuestWorkspaceViewModel viewModel;
  final DateTime selectedDate;
  final DateTime now;
  final ValueChanged<int> onSelectWeekday;
  final PersonalFlowViewModel? personalViewModel;
  final MediaPickerGateway? mediaPickerGateway;
  final VoidCallback? onOpenFullTimetable;

  static List<({int weekday, int startMinutes, String subjectCode, String title})>
      parseScheduleText(String rawText, {required int defaultWeekday}) {
    final List<({int weekday, int startMinutes, String subjectCode, String title})>
        results =
        <({int weekday, int startMinutes, String subjectCode, String title})>[];
    final String trimmed = rawText.trim();
    if (trimmed.isEmpty) return results;

    if (trimmed.startsWith('[') || trimmed.startsWith('{')) {
      try {
        final dynamic decoded = jsonDecode(trimmed);
        final List<dynamic> items = decoded is List
            ? decoded
            : ((decoded is Map && decoded['slots'] is List)
                ? decoded['slots'] as List<dynamic>
                : const <dynamic>[]);
        for (final dynamic raw in items) {
          if (raw is! Map) continue;
          final int w = ((raw['weekday'] as num?)?.toInt() ?? defaultWeekday)
              .clamp(1, 7);
          final int pos = ((raw['position'] as num?)?.toInt() ?? 1).clamp(1, 12);
          final String code =
              inferSubjectCode((raw['subjectCode'] ?? raw['title'] ?? '').toString()) ??
                  'TOAN';
          results.add((
            weekday: w,
            startMinutes: 420 + (pos - 1) * 50,
            subjectCode: code,
            title: (raw['title'] ?? SubjectCatalog.nameFor(code)).toString(),
          ));
        }
        if (results.isNotEmpty) return results;
      } catch (_) {
      }
    }

    int activeDay = defaultWeekday.clamp(1, 7);
    final List<String> lines = trimmed.split(RegExp(r'[\r\n;]+'));
    for (String line in lines) {
      String clean = line.trim();
      if (clean.isEmpty) continue;

      final RegExp dayPrefix = RegExp(
        r'^(?:thứ\s*([2-7])|t([2-7])|chủ\s*nhật|cn)\s*[:\-–,]?\s*(.*)$',
        caseSensitive: false,
      );
      final RegExpMatch? dm = dayPrefix.firstMatch(clean);
      if (dm != null) {
        final String? g1 = dm.group(1) ?? dm.group(2);
        activeDay = g1 != null ? int.parse(g1) : 7;
        clean = (dm.group(3) ?? '').trim();
        if (clean.isEmpty) continue;
      }

      final List<String> chunks = clean.split(',');
      int slotIdx = 0;
      for (final String rawChunk in chunks) {
        final String item = rawChunk.trim();
        if (item.isEmpty) continue;
        final ({int startMinutes, String title}) parsedTime =
            parseInlineTaskTime(item, fallbackMinutes: 420 + slotIdx * 55);
        final String? subj = inferSubjectCode(parsedTime.title);
        results.add((
          weekday: activeDay,
          startMinutes: parsedTime.startMinutes,
          subjectCode: subj ?? 'TOAN',
          title: parsedTime.title,
        ));
        slotIdx += 1;
      }
    }
    return results;
  }

  static ({int startMinutes, String title}) parseInlineTaskTime(
    String input, {
    int fallbackMinutes = 19 * 60 + 30,
  }) {
    final RegExp timeRe = RegExp(r'^(\d{1,2})[:hH](\d{0,2})\s*[-–:]?\s*(.+)$');
    final RegExpMatch? m = timeRe.firstMatch(input.trim());
    if (m != null) {
      final int h = (int.tryParse(m.group(1) ?? '') ?? 19).clamp(0, 23);
      final int min = (int.tryParse(m.group(2) ?? '') ?? 0).clamp(0, 59);
      final String rest = (m.group(3) ?? '').trim();
      if (rest.isNotEmpty) {
        return (startMinutes: h * 60 + min, title: rest);
      }
    }
    return (startMinutes: fallbackMinutes, title: input.trim());
  }

  static String? inferSubjectCode(String text) {
    final String lower = text.toLowerCase();
    if (lower.contains('toán') || lower.contains('math') || lower.contains('toan')) {
      return 'TOAN';
    }
    if (lower.contains('lý') || lower.contains('lí') || lower.contains('vat_ly')) {
      return 'VAT_LY';
    }
    if (lower.contains('hóa') || lower.contains('hoá') || lower.contains('hoa')) {
      return 'HOA_HOC';
    }
    if (lower.contains('anh') || lower.contains('ielts') || lower.contains('english')) {
      return 'TIENG_ANH';
    }
    if (lower.contains('văn') || lower.contains('ngu_van')) {
      return 'NGU_VAN';
    }
    if (lower.contains('sinh')) return 'SINH_HOC';
    if (lower.contains('sử') || lower.contains('lich_su')) return 'LICH_SU';
    if (lower.contains('địa') || lower.contains('dia_ly')) return 'DIA_LY';
    if (lower.contains('tin') || lower.contains('it')) return 'TIN_HOC';
    if (lower.contains('nông nghiệp') ||
        lower.contains('trồng trọt') ||
        lower.contains('chăn nuôi') ||
        lower.contains('lâm nghiệp')) {
      return 'CONG_NGHE_NN';
    }
    if (lower.contains('công nghệ') || lower.contains('cơ khí')) {
      return 'CONG_NGHE_CN';
    }
    if (lower.contains('đgnl') || lower.contains('dgnl')) return 'GDKT_PL';
    return null;
  }

  @override
  State<DayScheduleTimelineCard> createState() =>
      _DayScheduleTimelineCardState();
}

class _DayScheduleTimelineCardState extends State<DayScheduleTimelineCard> {
  final TextEditingController _quickAddController = TextEditingController();
  bool _uploadingSchedule = false;
  bool _autoRingAlarm = true;
  int _quickPickMinutes = 19 * 60 + 30;
  String? _uploadFeedbackVi;

  String _blockAlarmId(DayScheduleBlock block) => 'sched_ring_${block.id}';

  AlarmConfig? _findAlarmForBlock(DayScheduleBlock block, int weekday) {
    final String exactId = _blockAlarmId(block);
    final AlarmConfig? byId = widget.viewModel.alarmById(exactId);
    if (byId != null) return byId;
    final int h = (block.startMinutes ~/ 60).clamp(0, 23);
    final int m = (block.startMinutes % 60).clamp(0, 59);
    for (final AlarmConfig a in widget.viewModel.alarms) {
      if (a.hour == h &&
          a.minute == m &&
          (a.repeatWeekdays.isEmpty || a.repeatWeekdays.contains(weekday))) {
        return a;
      }
    }
    return null;
  }

  Future<void> _armStudyAlarmForSlot({
    required String alarmId,
    required String title,
    required int startMinutes,
    required List<int> repeatWeekdays,
    String? subjectCode,
  }) async {
    final String resolvedSubj = subjectCode ??
        DayScheduleTimelineCard.inferSubjectCode(title) ??
        'TOAN';
    final int h = (startMinutes ~/ 60).clamp(0, 23);
    final int m = (startMinutes % 60).clamp(0, 59);
    final AlarmConfig draft = AlarmConfig(
      id: alarmId,
      hour: h,
      minute: m,
      repeatWeekdays: repeatWeekdays,
      enabled: true,
      mode: AlarmMode.challenge,
      isExtraChallenge: true,
      challengeStyle: AlarmChallengeStyle.quickQuestion,
      subjectRule: AlarmSubjectRule.fixedSubject,
      subjectCode: resolvedSubj,
      label: 'Hẹn giờ học: $title',
    );
    await widget.viewModel.saveAlarm(draft);
  }

  Future<void> _toggleBlockAlarm(DayScheduleBlock block, int weekday) async {
    final String exactId = _blockAlarmId(block);
    final AlarmConfig? byId = widget.viewModel.alarmById(exactId);
    if (byId != null) {
      await widget.viewModel.toggleAlarmEnabled(byId.id, !byId.enabled);
      return;
    }
    final AlarmConfig? matched = _findAlarmForBlock(block, weekday);
    if (matched != null && matched.id != 'primary_morning') {
      await widget.viewModel.toggleAlarmEnabled(matched.id, !matched.enabled);
      return;
    }
    await _armStudyAlarmForSlot(
      alarmId: exactId,
      title: block.title,
      startMinutes: block.startMinutes,
      repeatWeekdays: block.isFromTimetable ? <int>[weekday] : const <int>[],
      subjectCode: block.subjectCode,
    );
    if (mounted) {
      setState(() {
        _uploadFeedbackVi =
            'Đã bật chuông hẹn giờ học lúc ${block.formattedStart} (${block.title}).';
      });
    }
  }

  @override
  void dispose() {
    _quickAddController.dispose();
    super.dispose();
  }

  Future<void> _submitQuickLine() async {
    final String raw = _quickAddController.text.trim();
    if (raw.isEmpty) return;
    _quickAddController.clear();

    if (raw.contains(',') ||
        RegExp(r'^(thứ|t[2-7]|cn)', caseSensitive: false).hasMatch(raw)) {
      final items = DayScheduleTimelineCard.parseScheduleText(
        raw,
        defaultWeekday: widget.selectedDate.weekday,
      );
      for (final item in items) {
        final DateTime targetDate = widget.selectedDate.add(
          Duration(days: item.weekday - widget.selectedDate.weekday),
        );
        await widget.viewModel.addDailyTodoTask(
          title: item.title,
          date: targetDate,
          startMinutes: item.startMinutes,
          subjectCode: DayScheduleTimelineCard.inferSubjectCode(item.title),
          remindOnTime: _autoRingAlarm,
        );
        if (_autoRingAlarm) {
          final List<DayScheduleBlock> updatedBlocks =
              widget.viewModel.timelineForDate(targetDate);
          final DayScheduleBlock? createdBlock = updatedBlocks
              .cast<DayScheduleBlock?>()
              .lastWhere(
                (DayScheduleBlock? b) =>
                    b != null &&
                    !b.isFromTimetable &&
                    b.title == item.title &&
                    b.startMinutes == item.startMinutes,
                orElse: () => null,
              );
          if (createdBlock != null) {
            await _armStudyAlarmForSlot(
              alarmId: _blockAlarmId(createdBlock),
              title: createdBlock.title,
              startMinutes: createdBlock.startMinutes,
              repeatWeekdays: <int>[item.weekday],
              subjectCode: createdBlock.subjectCode,
            );
          }
        }
      }
      if (mounted) {
        setState(() {
          _uploadFeedbackVi = _autoRingAlarm
              ? 'Đã thêm ${items.length} lịch học & bật chuông reo đúng giờ.'
              : 'Đã thêm ${items.length} lịch học.';
        });
      }
      return;
    }

    final ({int startMinutes, String title}) parsed =
        DayScheduleTimelineCard.parseInlineTaskTime(raw);
    final String? subj = DayScheduleTimelineCard.inferSubjectCode(parsed.title);
    await widget.viewModel.addDailyTodoTask(
      title: parsed.title,
      date: widget.selectedDate,
      startMinutes: parsed.startMinutes,
      subjectCode: subj,
      remindOnTime: _autoRingAlarm,
    );
    if (_autoRingAlarm) {
      final List<DayScheduleBlock> updatedBlocks =
          widget.viewModel.timelineForDate(widget.selectedDate);
      final DayScheduleBlock? createdBlock = updatedBlocks
          .cast<DayScheduleBlock?>()
          .lastWhere(
            (DayScheduleBlock? b) =>
                b != null &&
                !b.isFromTimetable &&
                b.title == parsed.title &&
                b.startMinutes == parsed.startMinutes,
            orElse: () => null,
          );
      if (createdBlock != null) {
        await _armStudyAlarmForSlot(
          alarmId: _blockAlarmId(createdBlock),
          title: createdBlock.title,
          startMinutes: createdBlock.startMinutes,
          repeatWeekdays: const <int>[],
          subjectCode: subj,
        );
        if (mounted) {
          setState(() {
            _uploadFeedbackVi =
                'Đã đặt chuông hẹn học lúc ${createdBlock.formattedStart} (${createdBlock.title}).';
          });
        }
      }
    }
  }

  Future<void> _handleUploadImageOrFile() async {
    if (_uploadingSchedule) return;
    setState(() {
      _uploadingSchedule = true;
      _uploadFeedbackVi = null;
    });

    try {
      final MediaPickerGateway picker =
          widget.mediaPickerGateway ?? MethodChannelMediaPickerGateway();
      final MediaPickResult picked = picker is MethodChannelMediaPickerGateway
          ? await picker.pickScheduleFileOrImage()
          : await picker.pickScheduleDocument();

      if (picked.cancelled) {
        if (!mounted) return;
        setState(() => _uploadingSchedule = false);
        return;
      }

      if (!picked.picked || picked.localPath == null) {
        if (!mounted) return;
        setState(() => _uploadingSchedule = false);
        await _showPasteScheduleSheet(
          reasonVi: picked.errorMessageVi,
        );
        return;
      }

      final File file = File(picked.localPath!);
      if (!await file.exists()) {
        if (!mounted) return;
        setState(() {
          _uploadingSchedule = false;
          _uploadFeedbackVi = 'Không đọc được tệp vừa chọn.';
        });
        return;
      }

      final String lowerName =
          (picked.displayName ?? picked.localPath!).toLowerCase();
      final bool isTextSchedule = lowerName.endsWith('.txt') ||
          lowerName.endsWith('.csv') ||
          lowerName.endsWith('.json') ||
          lowerName.endsWith('.md') ||
          lowerName.endsWith('.ics');

      if (isTextSchedule) {
        final String content = await file.readAsString();
        final int applied = await _applyParsedTextItems(content);
        if (!mounted) return;
        setState(() {
          _uploadingSchedule = false;
          _uploadFeedbackVi = applied > 0
              ? 'Đã tự động bóc $applied mục lịch học từ file ${picked.displayName ?? "đã chọn"}.'
              : 'File chưa có dòng lịch hợp lệ (VD: T2: 07:00 Toán, Lý).';
        });
        return;
      }

      final List<int> bytes = await file.readAsBytes();
      final String mimeType = lowerName.endsWith('.pdf')
          ? 'application/pdf'
          : (lowerName.endsWith('.png') ? 'image/png' : 'image/jpeg');
      final PersonalFlowViewModel? pvm = widget.personalViewModel;
      if (pvm != null && pvm.authSession.isAuthenticated && bytes.isNotEmpty) {
        final List<Map<String, dynamic>> slots = await pvm.parseTimetableImage(
          imageBase64: base64Encode(bytes),
          mimeType: mimeType,
        );
        if (slots.isNotEmpty) {
          await _applyAiSlotsToTimetable(slots);
          if (!mounted) return;
          setState(() {
            _uploadingSchedule = false;
            _uploadFeedbackVi =
                'Đã tự bóc ${slots.length} tiết học từ ảnh/file vào lịch tuần!';
          });
          return;
        }
      }

      if (!mounted) return;
      setState(() => _uploadingSchedule = false);
      await _showPasteScheduleSheet(
        reasonVi:
            'Chưa đọc được ảnh lúc này — bạn có thể dán nhanh chữ lịch học vào đây nhé:',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _uploadingSchedule = false);
      await _showPasteScheduleSheet(
        reasonVi:
            'Chưa đọc được ảnh lúc này — dán nhanh lịch tuần (VD: T2: Toán, Lý) để tự điền nhé:',
      );
    }
  }

  Future<int> _applyParsedTextItems(String content) async {
    final items = DayScheduleTimelineCard.parseScheduleText(
      content,
      defaultWeekday: widget.selectedDate.weekday,
    );
    if (items.isEmpty) return 0;

    WeeklyTimetable nextTimetable = widget.viewModel.timetable;
    for (final item in items) {
      final DaySchedule day = nextTimetable.dayFor(item.weekday);
      final TimetableEntry entry = TimetableEntry(
        id: 'up_${item.weekday}_${DateTime.now().microsecondsSinceEpoch}_${day.entries.length}',
        subjectCode: item.subjectCode,
        startMinutes: item.startMinutes,
        note: item.title,
      );
      nextTimetable = nextTimetable.updateDay(
        day.copyWith(
          isRestDay: false,
          entries: <TimetableEntry>[...day.entries, entry],
        ),
      );
    }
    await widget.viewModel.replaceEntireTimetable(nextTimetable);
    final PersonalFlowViewModel? pvm = widget.personalViewModel;
    if (pvm != null && pvm.authSession.isAuthenticated) {
      await pvm.syncTimetableToServer(nextTimetable);
    }
    return items.length;
  }

  Future<void> _applyAiSlotsToTimetable(List<Map<String, dynamic>> slots) async {
    final Map<int, List<TimetableEntry>> byDay = <int, List<TimetableEntry>>{
      for (int w = 1; w <= 7; w++)
        w: List<TimetableEntry>.from(widget.viewModel.timetable.dayFor(w).entries),
    };
    for (final Map<String, dynamic> s in slots) {
      final int w = ((s['weekday'] as num?)?.toInt() ?? 1).clamp(1, 7);
      final int pos = ((s['position'] as num?)?.toInt() ?? 1).clamp(1, 12);
      final String rawCode = (s['subjectCode'] as String? ?? 'TOAN').trim();
      final String code =
          DayScheduleTimelineCard.inferSubjectCode(rawCode) ?? rawCode.toUpperCase();
      byDay[w]!.add(
        TimetableEntry(
          id: 'ocr_${w}_${pos}_${DateTime.now().microsecondsSinceEpoch}',
          subjectCode: code,
          startMinutes: 420 + (pos - 1) * 50,
        ),
      );
    }
    final WeeklyTimetable updated = WeeklyTimetable(
      days: List<DaySchedule>.generate(7, (int idx) {
        final int w = idx + 1;
        final List<TimetableEntry> entries = byDay[w]!;
        return DaySchedule(
          weekday: w,
          isRestDay: entries.isEmpty && w == 7,
          entries: entries,
        );
      }),
    );
    await widget.viewModel.replaceEntireTimetable(updated);
    final PersonalFlowViewModel? pvm = widget.personalViewModel;
    if (pvm != null && pvm.authSession.isAuthenticated) {
      await pvm.syncTimetableToServer(updated);
    }
  }

  Future<void> _showPasteScheduleSheet({String? reasonVi}) async {
    final TextEditingController pasteCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.mc.paper,
      builder: (BuildContext ctx) {
        final MindClockTheme mc = ctx.mc;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            mc.space20,
            mc.space16,
            mc.space20,
            MediaQuery.of(ctx).viewInsets.bottom + mc.space20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Bóc lịch tuần tự động', style: mc.sectionTitleStyle),
              if (reasonVi != null && reasonVi.isNotEmpty) ...<Widget>[
                SizedBox(height: mc.space4),
                Text(reasonVi, style: mc.captionStyle),
              ],
              SizedBox(height: mc.space8),
              TextField(
                key: const ValueKey<String>('schedule-paste-text-input'),
                controller: pasteCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText:
                      'T2: 07:00 Toán, 08:00 Vật lí, 19:30 Học thêm Anh\nT3: 07:00 Hóa học, Ngữ văn',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(mc.radiusControl),
                  ),
                ),
              ),
              SizedBox(height: mc.space12),
              MindClockButton(
                key: const ValueKey<String>('schedule-paste-apply-btn'),
                label: 'Tự bóc vào lịch T2..CN',
                icon: MindClockIconKind.check,
                onPressed: () async {
                  final int count =
                      await _applyParsedTextItems(pasteCtrl.text);
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                  }
                  if (mounted) {
                    setState(() {
                      _uploadFeedbackVi = count > 0
                          ? 'Đã bóc tự động $count tiết/việc vào lịch tuần.'
                          : null;
                    });
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final List<DayScheduleBlock> blocks =
        widget.viewModel.timelineForDate(widget.selectedDate);
    final int selectedWeekday = widget.selectedDate.weekday;
    final int todayWeekday = widget.now.weekday;

    return MindClockCard(
      key: const ValueKey<String>('today-todo-timeline-card'),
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
                  Text('Lịch tuần & Hẹn giờ học', style: mc.sectionTitleStyle),
                  Text(
                    'Đến giờ tự reo chuông nhắc học · Bấm biểu tượng chuông từng môn',
                    style: mc.captionStyle,
                  ),
                ],
              ),
              Wrap(
                spacing: mc.space8,
                runSpacing: mc.space4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  if (widget.onOpenFullTimetable != null)
                    MindClockPressable(
                      key: const ValueKey<String>('today-edit-timetable-profile'),
                      semanticLabel: 'Quét TKB tuần',
                      onPressed: widget.onOpenFullTimetable,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: mc.space8,
                          vertical: mc.space4,
                        ),
                        child: Text(
                          'TKB tuần',
                          style: mc.captionStyle.copyWith(
                            color: mc.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  MindClockButton(
                    key: const ValueKey<String>('today-add-daily-task-button'),
                    label: _uploadingSchedule
                        ? 'Đang đọc lịch...'
                        : 'Up ảnh / Up file',
                    icon: MindClockIconKind.calendar,
                    variant: MindClockButtonVariant.secondary,
                    expand: false,
                    onPressed:
                        _uploadingSchedule ? null : _handleUploadImageOrFile,
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: mc.space12),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List<Widget>.generate(7, (int index) {
                final int weekday = index + 1;
                final bool isSelected = weekday == selectedWeekday;
                final bool isToday = weekday == todayWeekday;
                final String label = WeeklyTimetable.shortWeekdayLabel(weekday);
                return Padding(
                  padding: EdgeInsets.only(right: mc.space8),
                  child: MindClockPressable(
                    key: ValueKey<String>('weekday-picker-$weekday'),
                    semanticLabel: WeeklyTimetable.weekdayLabel(weekday),
                    selected: isSelected,
                    onPressed: () => widget.onSelectWeekday(weekday),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: mc.space12,
                        vertical: mc.space8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? mc.primary
                            : (isToday ? mc.sunriseSoft : mc.paper),
                        borderRadius: BorderRadius.circular(mc.radiusChip),
                        border: Border.all(
                          color: isSelected
                              ? mc.primary
                              : (isToday ? mc.sunrise : mc.outline),
                        ),
                      ),
                      child: Text(
                        label,
                        style: mc.chipLabelStyle.copyWith(
                          color: isSelected ? mc.onPrimary : mc.ink,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          SizedBox(height: mc.space12),

          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  key: const ValueKey<String>('schedule-quick-input'),
                  controller: _quickAddController,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submitQuickLine(),
                  decoration: InputDecoration(
                    hintText: 'Thêm nhanh: 07:00 Toán, 19:30 Học thêm Lý...',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: mc.space12,
                      vertical: mc.space8 + 2,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(mc.radiusControl),
                    ),
                  ),
                ),
              ),
              SizedBox(width: mc.space8),
              IconButton.filled(
                key: const ValueKey<String>('schedule-quick-add-btn'),
                tooltip: 'Thêm lịch hẹn học',
                onPressed: _submitQuickLine,
                icon: const Icon(Icons.add_rounded, size: 20),
              ),
            ],
          ),
          SizedBox(height: mc.space8),
          Builder(
            builder: (BuildContext context) {
              const List<(int, String)> timePresets = <(int, String)>[
                (7 * 60, '07:00'),
                (14 * 60, '14:00'),
                (19 * 60 + 30, '19:30'),
                (20 * 60 + 30, '20:30'),
              ];
              final List<String> quickSubjects = widget
                      .viewModel.profile.selectedSubjectCodes.isNotEmpty
                  ? widget.viewModel.profile.selectedSubjectCodes
                  : const <String>['TOAN', 'VAT_LY', 'HOA_HOC', 'TIENG_ANH', 'NGU_VAN'];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        for (final (int mins, String lbl) in timePresets)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              key: ValueKey<String>('schedule-quick-time-$mins'),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              label: Text(lbl),
                              selected: _quickPickMinutes == mins,
                              onSelected: (_) =>
                                  setState(() => _quickPickMinutes = mins),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: mc.space4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      for (final String code in quickSubjects.take(6))
                        ActionChip(
                          key: ValueKey<String>('schedule-quick-subj-$code'),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          label: Text('+ ${SubjectCatalog.nameFor(code)}'),
                          onPressed: () async {
                            final String title = SubjectCatalog.nameFor(code);
                            await widget.viewModel.addDailyTodoTask(
                              title: title,
                              date: widget.selectedDate,
                              startMinutes: _quickPickMinutes,
                              subjectCode: code,
                              remindOnTime: _autoRingAlarm,
                            );
                            if (_autoRingAlarm) {
                              final updated = widget.viewModel
                                  .timelineForDate(widget.selectedDate);
                              final DayScheduleBlock? blk = updated
                                  .cast<DayScheduleBlock?>()
                                  .lastWhere(
                                    (DayScheduleBlock? b) =>
                                        b != null &&
                                        !b.isFromTimetable &&
                                        b.title == title &&
                                        b.startMinutes == _quickPickMinutes,
                                    orElse: () => null,
                                  );
                              if (blk != null) {
                                await _armStudyAlarmForSlot(
                                  alarmId: _blockAlarmId(blk),
                                  title: blk.title,
                                  startMinutes: blk.startMinutes,
                                  repeatWeekdays: const <int>[],
                                  subjectCode: code,
                                );
                              }
                            }
                            if (mounted) {
                              setState(() {
                                _uploadFeedbackVi =
                                    'Đã thêm $title (${(_quickPickMinutes ~/ 60).toString().padLeft(2, '0')}:${(_quickPickMinutes % 60).toString().padLeft(2, '0')}).';
                              });
                            }
                          },
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
          SizedBox(height: mc.space8),
          Wrap(
            spacing: mc.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              FilterChip(
                key: const ValueKey<String>('schedule-auto-alarm-toggle'),
                selected: _autoRingAlarm,
                onSelected: (bool next) =>
                    setState(() => _autoRingAlarm = next),
                avatar: MindClockIcon(
                  MindClockIconKind.bell,
                  size: 16,
                  color: _autoRingAlarm ? mc.primary : mc.inkMuted,
                ),
                label: Text(
                  _autoRingAlarm
                      ? 'Tự reo chuông khi đến giờ học'
                      : 'Chỉ ghi lịch (không reo chuông)',
                  style: mc.captionStyle.copyWith(
                    color: mc.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          if (_uploadFeedbackVi != null) ...<Widget>[
            SizedBox(height: mc.space8),
            MindClockNoticeBanner(
              message: _uploadFeedbackVi!,
              isWarm: false,
            ),
          ],

          SizedBox(height: mc.space12),
          if (blocks.isEmpty)
            Text(
              'Chưa có tiết học hay việc nào trong ${WeeklyTimetable.weekdayLabel(selectedWeekday)}. Bấm "Up ảnh / Up file" hoặc gõ nhanh 1 dòng ở trên.',
              style: mc.captionStyle,
            )
          else
            for (final DayScheduleBlock block in blocks)
              Padding(
                padding: EdgeInsets.only(bottom: mc.space8),
                child: Container(
                  key: ValueKey<String>('timeline-block-${block.id}'),
                  padding: EdgeInsets.symmetric(
                    horizontal: mc.space12,
                    vertical: mc.space8,
                  ),
                  decoration: BoxDecoration(
                    color: block.isDone ? mc.primarySoft : mc.paper,
                    borderRadius: BorderRadius.circular(mc.radiusControl),
                    border: Border.all(
                      color: block.isDone ? mc.primary : mc.outline,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Checkbox(
                            key: ValueKey<String>('timeline-toggle-${block.id}'),
                            value: block.isDone,
                            onChanged: (_) => widget.viewModel
                                .toggleBlockDone(block, widget.selectedDate),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  block.title,
                                  style: mc.bodyStrongStyle.copyWith(
                                    decoration: block.isDone
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                Text(
                                  block.formattedStart,
                                  style: mc.captionStyle,
                                ),
                              ],
                            ),
                          ),
                          if (!block.isFromTimetable)
                            IconButton(
                              key: ValueKey<String>('timeline-delete-${block.id}'),
                              tooltip: 'Xoá việc này',
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () async {
                                final String alarmId = _blockAlarmId(block);
                                if (widget.viewModel.alarmById(alarmId) != null) {
                                  await widget.viewModel.deleteAlarm(alarmId);
                                }
                                await widget.viewModel
                                    .deleteDailyTodoTask(block.id);
                              },
                            ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 12, bottom: 4),
                        child: Builder(
                          builder: (BuildContext context) {
                            final AlarmConfig? linkedAlarm =
                                _findAlarmForBlock(block, selectedWeekday);
                            final bool armed =
                                linkedAlarm != null && linkedAlarm.enabled;
                            return MindClockPressable(
                              key: ValueKey<String>('timeline-bell-${block.id}'),
                              semanticLabel: armed
                                  ? 'Tắt chuông ${block.title}'
                                  : 'Bật chuông ${block.title}',
                              onPressed: () =>
                                  _toggleBlockAlarm(block, selectedWeekday),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: mc.space8 + 2,
                                  vertical: mc.space4 + 2,
                                ),
                                decoration: BoxDecoration(
                                  color: armed ? mc.sunriseSoft : mc.surface,
                                  borderRadius:
                                      BorderRadius.circular(mc.radiusChip),
                                  border: Border.all(
                                    color: armed ? mc.sunrise : mc.outline,
                                  ),
                                ),
                                child: Wrap(
                                  spacing: 4,
                                  runSpacing: 2,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: <Widget>[
                                    MindClockIcon(
                                      MindClockIconKind.bell,
                                      size: 15,
                                      color: armed ? mc.ink : mc.inkMuted,
                                    ),
                                    Text(
                                      armed ? 'Đang bật chuông' : 'Bật chuông',
                                      style: mc.captionStyle.copyWith(
                                        color: armed ? mc.ink : mc.inkMuted,
                                        fontWeight: armed
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
