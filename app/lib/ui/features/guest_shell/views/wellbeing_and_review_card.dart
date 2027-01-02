import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';

class WellbeingAndReviewCard extends StatefulWidget {
  const WellbeingAndReviewCard({super.key});

  @override
  State<WellbeingAndReviewCard> createState() => _WellbeingAndReviewCardState();
}

class _WellbeingAndReviewCardState extends State<WellbeingAndReviewCard> {
  int _schoolBedMin = 22 * 60 + 45;
  int _schoolWakeMin = 5 * 60 + 45;
  int _freeBedMin = 23 * 60 + 30;
  int _freeWakeMin = 8 * 60;
  static const int _solMin = 15;
  bool _showSleepDetails = false;
  bool _showSleepSummary = false;

  final TextEditingController _cueCtrl = TextEditingController();
  final TextEditingController _actionCtrl = TextEditingController();
  String? _savedIfThenVi;
  String? _planErrVi;

  static const List<({String label, String cue, String action})> _quickPresets =
      <({String label, String cue, String action})>[
    (
      label: 'Đặt máy xa giường',
      cue: 'đến 22h45 vẫn cầm điện thoại',
      action: 'đặt máy xa giường và đi ngủ',
    ),
    (
      label: '22h30 tắt thông báo',
      cue: 'tới 22h30 học xong',
      action: 'tắt thông báo mạng xã hội tới sáng',
    ),
    (
      label: 'Sạc ngoài bàn học',
      cue: 'chuẩn bị lên giường ngủ',
      action: 'cắm sạc máy ngoài bàn học',
    ),
  ];

  @override
  void dispose() {
    _cueCtrl.dispose();
    _actionCtrl.dispose();
    super.dispose();
  }

  double _forwardDiffMin(int start, int end) => ((end - start) % 1440).toDouble();

  double _circularDiffMin(double a, double b) {
    final double d = ((a - b) % 1440).abs();
    return math.min(d, 1440.0 - d);
  }

  String _fmtTime(int mins) {
    final int wrapped = ((mins % 1440) + 1440) % 1440;
    final String hh = (wrapped ~/ 60).toString().padLeft(2, '0');
    final String mm = (wrapped % 60).toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _pickClock(int currentMin, ValueChanged<int> onPicked) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: currentMin ~/ 60, minute: currentMin % 60),
    );
    if (picked != null && mounted) {
      setState(() => onPicked(picked.hour * 60 + picked.minute));
    }
  }

  void _commitIfThenPlan(String rawCue, String rawAction) {
    final String cue = rawCue.trim();
    final String action = rawAction.trim();
    if (cue.length < 3 || action.length < 3) {
      setState(() => _planErrVi = 'Nhập ngắn tình huống và việc sẽ làm (ít nhất 3 ký tự).');
      return;
    }
    setState(() {
      _planErrVi = null;
      _savedIfThenVi =
          'Nếu $cue, thì mình sẽ $action. (Nhắc nhẹ lúc ${_fmtTime(_schoolBedMin - 20)})';
      _cueCtrl.clear();
      _actionCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;

    final double sOnset = ((_schoolBedMin + _solMin) % 1440).toDouble();
    final double sdWork = _forwardDiffMin(sOnset.round(), _schoolWakeMin);
    final double msw = (sOnset + sdWork / 2.0) % 1440;

    final double fOnset = ((_freeBedMin + _solMin) % 1440).toDouble();
    final double sdFree = _forwardDiffMin(fOnset.round(), _freeWakeMin);
    final double msf = (fOnset + sdFree / 2.0) % 1440;

    final double jetlagHours = _circularDiffMin(msf, msw) / 60.0;
    final double workHours = sdWork / 60.0;
    final double freeHours = sdFree / 60.0;
    final String suggestedBed = _fmtTime(_schoolWakeMin - 8 * 60 - _solMin);

    final String sleepBandVi = workHours < 6.5
        ? 'Đang thiếu ngủ ngày học (<6,5h)'
        : (workHours < 8.0 ? 'Tạm đủ, có thể tối ưu (6,5–8h)' : 'Ổn định lành mạnh (≥8h)');

    return MindClockCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: <Widget>[
              Text('Giờ đi ngủ & kế hoạch tối', style: mc.sectionTitleStyle),
              MindClockStatusPill(
                label: 'Dự kiến ${workHours.toStringAsFixed(1)}h',
                accentWarm: workHours < 6.5,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              OutlinedButton(
                onPressed: () => _pickClock(_schoolBedMin, (int v) => _schoolBedMin = v),
                child: Text('Ngủ tối nay: ${_fmtTime(_schoolBedMin)}'),
              ),
              Text('Đủ 8 tiếng: ngủ trước $suggestedBed', style: mc.captionStyle),
              TextButton(
                onPressed: () => setState(() => _showSleepDetails = !_showSleepDetails),
                child: Text(_showSleepDetails ? 'Thu gọn' : 'Chi tiết nhịp ngủ'),
              ),
            ],
          ),
          if (_showSleepDetails) ...<Widget>[
            SizedBox(height: mc.space8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton(
                  onPressed: () => _pickClock(_schoolWakeMin, (int v) => _schoolWakeMin = v),
                  child: Text('Dậy học: ${_fmtTime(_schoolWakeMin)}'),
                ),
                OutlinedButton(
                  onPressed: () => _pickClock(_freeBedMin, (int v) => _freeBedMin = v),
                  child: Text('Ngủ nghỉ: ${_fmtTime(_freeBedMin)}'),
                ),
                OutlinedButton(
                  onPressed: () => _pickClock(_freeWakeMin, (int v) => _freeWakeMin = v),
                  child: Text('Dậy nghỉ: ${_fmtTime(_freeWakeMin)}'),
                ),
              ],
            ),
            SizedBox(height: mc.space8),
            ElevatedButton(
              onPressed: () => setState(() => _showSleepSummary = true),
              child: const Text('Xem nhịp ngủ'),
            ),
            if (_showSleepSummary) ...<Widget>[
              SizedBox(height: mc.space8),
              Text(
                '$sleepBandVi · Ngày học ${workHours.toStringAsFixed(1)}h · Cuối tuần ${freeHours.toStringAsFixed(1)}h · Lệch giờ ${jetlagHours.toStringAsFixed(1)}h',
                style: mc.bodyStyle,
              ),
              const SizedBox(height: 4),
              Text(
                'Chỉ mang tính tự theo dõi thói quen, không thay thế tư vấn y khoa.',
                style: mc.captionStyle,
              ),
            ],
          ],
          const Divider(height: 20),
          Text('Chọn nhanh thói quen trước khi ngủ', style: mc.bodyStrongStyle),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _quickPresets
                .map(
                  (preset) => ActionChip(
                    label: Text(preset.label),
                    onPressed: () => _commitIfThenPlan(preset.cue, preset.action),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 8),
          if (_savedIfThenVi != null)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(mc.space12),
              decoration: BoxDecoration(
                color: mc.paper,
                borderRadius: BorderRadius.circular(mc.radiusControl),
                border: Border.all(color: mc.outline),
              ),
              child: Text(_savedIfThenVi!, style: mc.bodyStyle),
            )
          else ...<Widget>[
            TextField(
              controller: _cueCtrl,
              decoration: const InputDecoration(
                hintText: 'Nếu... (vd: lướt điện thoại 22h45)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _actionCtrl,
              decoration: const InputDecoration(
                hintText: 'Thì mình sẽ... (vd: đặt máy xa giường)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            if (_planErrVi != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(_planErrVi!, style: mc.captionStyle.copyWith(color: mc.error)),
            ],
            const SizedBox(height: 6),
            OutlinedButton(
              onPressed: () => _commitIfThenPlan(_cueCtrl.text, _actionCtrl.text),
              child: const Text('Lưu kế hoạch'),
            ),
          ],
        ],
      ),
    );
  }
}
