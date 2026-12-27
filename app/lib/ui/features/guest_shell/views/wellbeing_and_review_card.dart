import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';

enum _SubLevel { strong, shaky, weak }

class WellbeingAndReviewCard extends StatefulWidget {
  const WellbeingAndReviewCard({super.key});

  @override
  State<WellbeingAndReviewCard> createState() => _WellbeingAndReviewCardState();
}

class _WellbeingAndReviewCardState extends State<WellbeingAndReviewCard> {
  // Nhịp ngủ MCTQ cục bộ (offline-first, riêng tư 100%, không hỏi phụ huynh)
  int _schoolBedMin = 23 * 60;
  int _schoolWakeMin = 5 * 60 + 45;
  int _freeBedMin = 0;
  int _freeWakeMin = 8 * 60 + 30;
  static const int _solMin = 15;
  bool _showSleepSummary = false;

  // Kế hoạch Nếu–Thì
  final TextEditingController _cueCtrl = TextEditingController();
  final TextEditingController _actionCtrl = TextEditingController();
  String? _savedIfThenVi;
  String? _planErrVi;

  // Ưu tiên ôn ý yếu Phần II Đúng/Sai 4 ý (FSRS-6 power-law)
  final Map<String, _SubLevel> _levels = <String, _SubLevel>{
    'a': _SubLevel.strong,
    'b': _SubLevel.strong,
    'c': _SubLevel.strong,
    'd': _SubLevel.weak,
  };
  bool _showReviewPlan = false;

  static const double _fsrsDecay = 0.1542;
  static const List<double> _qd764Score = <double>[0.0, 0.10, 0.25, 0.50, 1.0];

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

  double _fsrsRetrievability(double elapsedDays, double stabilityDays) {
    final double factor = math.pow(0.9, -1.0 / _fsrsDecay).toDouble() - 1.0;
    return math
        .pow(1.0 + factor * (elapsedDays / math.max(0.05, stabilityDays)), -_fsrsDecay)
        .toDouble()
        .clamp(0.0, 1.0);
  }

  int _nextIntervalDays(double stabilityDays, double desiredRetention) {
    final double factor = math.pow(0.9, -1.0 / _fsrsDecay).toDouble() - 1.0;
    final double raw = (stabilityDays / factor) *
        (math.pow(desiredRetention, -1.0 / _fsrsDecay).toDouble() - 1.0);
    return raw.round().clamp(1, 365);
  }

  String _fmtTime(int mins) {
    final int wrapped = mins % 1440;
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

  void _saveIfThenPlan() {
    final String cue = _cueCtrl.text.trim();
    final String action = _actionCtrl.text.trim();
    if (cue.length < 3 || action.length < 3) {
      setState(() => _planErrVi = 'Nhập ngắn tình huống và việc sẽ làm (ít nhất 3 ký tự).');
      return;
    }
    setState(() {
      _planErrVi = null;
      _savedIfThenVi =
          'Nếu $cue, thì mình sẽ $action. (Gợi ý nhắc nhẹ lúc ${_fmtTime((_schoolBedMin - 20) % 1440)})';
      _cueCtrl.clear();
      _actionCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;

    // MCTQ computed locally (offline-first)
    final double sOnset = ((_schoolBedMin + _solMin) % 1440).toDouble();
    final double sdWork = _forwardDiffMin(sOnset.round(), _schoolWakeMin);
    final double msw = (sOnset + sdWork / 2.0) % 1440;

    final double fOnset = ((_freeBedMin + _solMin) % 1440).toDouble();
    final double sdFree = _forwardDiffMin(fOnset.round(), _freeWakeMin);
    final double msf = (fOnset + sdFree / 2.0) % 1440;

    final double jetlagHours = _circularDiffMin(msf, msw) / 60.0;
    final double workHours = sdWork / 60.0;
    final double freeHours = sdFree / 60.0;

    final String sleepBandVi = workHours < 6.5
        ? 'Đang thiếu ngủ ngày học (<6,5h)'
        : (workHours < 8.0 ? 'Tạm đủ, có thể tối ưu (6,5–8h)' : 'Ổn định lành mạnh (≥8h)');

    // FSRS-6 Part II 4-item optimizer
    final List<Map<String, dynamic>> items = <String>['a', 'b', 'c', 'd'].map((String k) {
      final _SubLevel lv = _levels[k] ?? _SubLevel.shaky;
      final double stab = lv == _SubLevel.strong ? 18.0 : (lv == _SubLevel.shaky ? 6.0 : 1.5);
      final double elapsed = lv == _SubLevel.strong ? 1.0 : (lv == _SubLevel.shaky ? 3.0 : 7.0);
      final double r = _fsrsRetrievability(elapsed, stab);
      return <String, dynamic>{'key': k, 'stab': stab, 'r': r};
    }).toList(growable: false);

    List<double> dist = <double>[1.0, 0.0, 0.0, 0.0, 0.0];
    for (final Map<String, dynamic> it in items) {
      final double p = it['r'] as double;
      final List<double> nextD = List<double>.filled(5, 0.0);
      for (int k = 0; k < 5; k++) {
        nextD[k] += dist[k] * (1.0 - p);
        if (k + 1 <= 4) nextD[k + 1] += dist[k] * p;
      }
      dist = nextD;
    }
    double evScore = 0.0;
    for (int k = 0; k < 5; k++) {
      evScore += dist[k] * _qd764Score[k];
    }
    final int strongCount = items.where((Map<String, dynamic> it) => (it['r'] as double) >= 0.80).length;
    final bool cliffBoost = strongCount == 3;
    final List<Map<String, dynamic>> ordered = List<Map<String, dynamic>>.from(items)
      ..sort((Map<String, dynamic> x, Map<String, dynamic> y) =>
          (x['r'] as double).compareTo(y['r'] as double));

    return Column(
      children: <Widget>[
        MindClockCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Nhịp ngủ & kế hoạch tối', style: mc.sectionTitleStyle),
              const SizedBox(height: 4),
              Text('Riêng tư trên máy · tự theo dõi nhẹ nhàng', style: mc.captionStyle),
              SizedBox(height: mc.space8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton(
                    onPressed: () => _pickClock(_schoolBedMin, (int v) => _schoolBedMin = v),
                    child: Text('Ngủ học: ${_fmtTime(_schoolBedMin)}'),
                  ),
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
              const Divider(height: 24),
              Text('Kế hoạch Nếu–Thì buổi tối', style: mc.bodyStyle),
              const SizedBox(height: 6),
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
              const SizedBox(height: 6),
              OutlinedButton(
                onPressed: _saveIfThenPlan,
                child: const Text('Lưu kế hoạch'),
              ),
              if (_planErrVi != null)
                Text(_planErrVi!, style: mc.captionStyle.copyWith(color: Colors.redAccent)),
              if (_savedIfThenVi != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(_savedIfThenVi!, style: mc.bodyStyle),
              ],
            ],
          ),
        ),
        SizedBox(height: mc.space12),
        MindClockCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Ưu tiên ôn ý yếu (Đúng/Sai 4 ý)', style: mc.sectionTitleStyle),
              SizedBox(height: mc.space8),
              ...<String>['a', 'b', 'c', 'd'].map(
                (String k) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: <Widget>[
                      SizedBox(width: 38, child: Text('Ý $k)', style: mc.bodyStyle)),
                      Wrap(
                        spacing: 6,
                        children: <MapEntry<_SubLevel, String>>[
                          const MapEntry<_SubLevel, String>(_SubLevel.strong, 'Chắc'),
                          const MapEntry<_SubLevel, String>(_SubLevel.shaky, 'Mơ hồ'),
                          const MapEntry<_SubLevel, String>(_SubLevel.weak, 'Hay quên'),
                        ].map((MapEntry<_SubLevel, String> e) {
                          return ChoiceChip(
                            selected: _levels[k] == e.key,
                            label: Text(e.value, style: mc.chipLabelStyle),
                            onSelected: (_) => setState(() => _levels[k] = e.key),
                          );
                        }).toList(growable: false),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: mc.space8),
              ElevatedButton(
                onPressed: () => setState(() => _showReviewPlan = true),
                child: const Text('Xem thứ tự ôn'),
              ),
              if (_showReviewPlan) ...<Widget>[
                SizedBox(height: mc.space8),
                Text(
                  'Điểm kỳ vọng: ${evScore.toStringAsFixed(2)}đ'
                  '${cliffBoost ? ' · Ưu tiên ý quyết định (+0,25đ kỳ vọng)' : ''}',
                  style: mc.bodyStyle,
                ),
                const SizedBox(height: 6),
                ...ordered.asMap().entries.map((MapEntry<int, Map<String, dynamic>> entry) {
                  final Map<String, dynamic> it = entry.value;
                  final double r = it['r'] as double;
                  final bool boost = cliffBoost && r < 0.80;
                  final int days = _nextIntervalDays(it['stab'] as double, boost ? 0.94 : 0.90);
                  return Text(
                    '${entry.key + 1}. Ý ${it['key']})${boost ? ' · Ôn trước' : ''} — '
                    'Nhớ ~${(r * 100).round()}% · ôn sau $days ngày',
                    style: mc.captionStyle,
                  );
                }),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
