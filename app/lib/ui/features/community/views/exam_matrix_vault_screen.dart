import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../data/services/method_channel_media_picker_gateway.dart';
import '../../../../data/services/personal_api_client.dart';
import '../../../../domain/models/exam_matrix_models.dart';
import '../../../../domain/models/personal_flow_models.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/math_formula_text.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';

const List<(String, String)> kThptMatrixSubjects = <(String, String)>[
  ('TOAN', 'Toán'),
  ('VAT_LY', 'Vật lí'),
  ('HOA_HOC', 'Hóa học'),
  ('SINH_HOC', 'Sinh học'),
  ('NGU_VAN', 'Ngữ văn'),
  ('TIENG_ANH', 'Tiếng Anh'),
  ('LICH_SU', 'Lịch sử'),
  ('DIA_LY', 'Địa lí'),
  ('GDKT_PL', 'GDKT & PL'),
  ('TIN_HOC', 'Tin học'),
  ('CONG_NGHE_CN', 'CN Công nghiệp'),
  ('CONG_NGHE_NN', 'CN Nông nghiệp'),
];

const List<String> kGradeLevelsVi = <String>['Lớp 10', 'Lớp 11', 'Lớp 12'];

String _guessUploadMimeType(String fileName) {
  final String low = fileName.toLowerCase();
  if (low.endsWith('.pdf')) return 'application/pdf';
  if (low.endsWith('.docx')) {
    return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
  }
  if (low.endsWith('.png')) return 'image/png';
  if (low.endsWith('.webp')) return 'image/webp';
  if (low.endsWith('.jpg') || low.endsWith('.jpeg')) return 'image/jpeg';
  return 'text/plain';
}

class ExamMatrixVaultScreen extends StatefulWidget {
  const ExamMatrixVaultScreen({
    super.key,
    required this.apiClient,
    this.initialScope = 'personal',
    this.activeGroupId,
    this.defaultGradeLevel = 'Lớp 12',
    this.defaultSubjectCode = 'TOAN',
    this.onActiveMatrixChanged,
  });

  final PersonalApiClient? apiClient;
  final String initialScope;
  final String? activeGroupId;
  final String defaultGradeLevel;
  final String defaultSubjectCode;
  final ValueChanged<ExamMatrixItem?>? onActiveMatrixChanged;

  @override
  State<ExamMatrixVaultScreen> createState() => _ExamMatrixVaultScreenState();
}

class _ExamMatrixVaultScreenState extends State<ExamMatrixVaultScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _textController = TextEditingController();
  final MethodChannelMediaPickerGateway _picker =
      MethodChannelMediaPickerGateway();

  late String _scope;
  late String _gradeLevel;
  late String _subjectCode;
  String _subjectFilter = 'ALL';

  bool _loading = false;
  bool _busy = false;
  String? _errorVi;
  String? _noticeVi;
  String? _confirmDeleteId;

  List<ExamMatrixItem> _items = const <ExamMatrixItem>[];
  ExamMatrixItem? _draftMatrix;
  Map<String, bool> _checkedCells = <String, bool>{};
  final Map<String, String> _forecasts = <String, String>{};
  MediaPickResult? _pickedFile;

  @override
  void initState() {
    super.initState();
    _scope = widget.initialScope == 'group' ? 'group' : 'personal';
    _gradeLevel = kGradeLevelsVi.contains(widget.defaultGradeLevel)
        ? widget.defaultGradeLevel
        : 'Lớp 12';
    final bool validSubj = kThptMatrixSubjects
        .any(((String, String) e) => e.$1 == widget.defaultSubjectCode);
    _subjectCode = validSubj ? widget.defaultSubjectCode : 'TOAN';
    _loadVault();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _unwrapData(Map<String, dynamic> raw) {
    final Object? d = raw['data'];
    if (d is Map<String, dynamic>) return d;
    return raw;
  }

  Future<void> _loadVault() async {
    final PersonalApiClient? client = widget.apiClient;
    if (client == null) {
      setState(() {
        _loading = false;
        _items = const <ExamMatrixItem>[];
      });
      return;
    }
    setState(() {
      _loading = true;
      _errorVi = null;
    });
    try {
      final Map<String, String> qs = <String, String>{'scope': _scope};
      if (_scope == 'group' &&
          widget.activeGroupId != null &&
          widget.activeGroupId!.isNotEmpty) {
        qs['groupId'] = widget.activeGroupId!;
      }
      final Map<String, dynamic> res =
          await client.getJson('/matrices/vault', queryParameters: qs);
      final Map<String, dynamic> data = _unwrapData(res);
      final List<dynamic> rawItems =
          data['items'] is List<dynamic> ? data['items'] as List<dynamic> : const <dynamic>[];
      final List<ExamMatrixItem> parsed = rawItems
          .whereType<Map<String, dynamic>>()
          .map(ExamMatrixItem.fromJson)
          .toList(growable: false);
      if (!mounted) return;
      setState(() => _items = parsed);
    } on PersonalApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorVi = e.messageVi);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorVi = 'Chưa tải được kho ma trận lúc này.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickFileOrImage() async {
    final MediaPickResult res = await _picker.pickScheduleFileOrImage();
    if (!mounted) return;
    if (res.cancelled) return;
    if (!res.picked || res.localPath == null) {
      setState(() => _errorVi = res.errorMessageVi ?? 'Chưa chọn được tệp.');
      return;
    }
    setState(() {
      _pickedFile = res;
      _errorVi = null;
      _noticeVi = 'Đã chọn: ${res.displayName ?? res.localPath!.split('/').last}';
    });
  }

  Future<void> _parseMatrix() async {
    final PersonalApiClient? client = widget.apiClient;
    if (client == null || _busy) return;
    final String rawText = _textController.text.trim();
    if (_pickedFile == null && rawText.isEmpty) {
      setState(() => _errorVi = 'Bạn chọn file/ảnh hoặc dán nội dung đề cương nhé.');
      return;
    }
    setState(() {
      _busy = true;
      _errorVi = null;
      _noticeVi = null;
    });
    try {
      Map<String, dynamic> res;
      if (_pickedFile != null && _pickedFile!.localPath != null) {
        final File f = File(_pickedFile!.localPath!);
        final List<int> bytes = await f.readAsBytes();
        final String fileName = _pickedFile!.displayName?.trim().isNotEmpty == true
            ? _pickedFile!.displayName!.trim()
            : f.uri.pathSegments.last;
        res = await client.postMultipartFile(
          path: '/matrices/upload',
          fields: <String, String>{
            'subjectCode': _subjectCode,
            'gradeLevel': _gradeLevel,
            'titleVi': _titleController.text.trim(),
          },
          bytes: bytes,
          fileName: fileName,
          mimeType: _guessUploadMimeType(fileName),
        );
      } else {
        res = await client.postJson(
          '/matrices/parse',
          idempotencyKey: 'mtx_parse_${DateTime.now().microsecondsSinceEpoch}',
          body: <String, dynamic>{
            'subjectCode': _subjectCode,
            'gradeLevel': _gradeLevel,
            'titleVi': _titleController.text.trim(),
            'rawText': rawText,
            'sourceKind': 'text',
          },
        );
      }
      final Map<String, dynamic> data = _unwrapData(res);
      final ExamMatrixItem draft =
          ExamMatrixItem.fromJson(data['matrix'] as Map<String, dynamic>);
      if (!mounted) return;
      setState(() {
        _draftMatrix = draft;
        _checkedCells = <String, bool>{
          for (final ExamMatrixCellItem c in draft.cells) c.id: true,
        };
        _noticeVi = 'Đã tách xong ${draft.cells.length} chủ đề. Bạn kiểm tra và xác nhận nhé.';
      });
    } on PersonalApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorVi = e.messageVi);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorVi = 'Chưa phân tích được đề cương này.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDraft() async {
    final PersonalApiClient? client = widget.apiClient;
    final ExamMatrixItem? draft = _draftMatrix;
    if (client == null || draft == null || _busy) return;
    final List<String> confirmedIds = draft.cells
        .where((ExamMatrixCellItem c) => _checkedCells[c.id] == true)
        .map((ExamMatrixCellItem c) => c.id)
        .toList(growable: false);
    if (confirmedIds.isEmpty) {
      setState(() => _errorVi = 'Bạn chọn ít nhất 1 chủ đề trước khi xác nhận nhé.');
      return;
    }
    setState(() {
      _busy = true;
      _errorVi = null;
    });
    try {
      final Map<String, dynamic> res = await client.postJson(
        '/matrices/${Uri.encodeComponent(draft.id)}/confirm',
        idempotencyKey: 'mtx_ok_${DateTime.now().microsecondsSinceEpoch}',
        body: <String, dynamic>{'confirmedCellIds': confirmedIds},
      );
      final Map<String, dynamic> data = _unwrapData(res);
      final ExamMatrixItem confirmed =
          ExamMatrixItem.fromJson(data['matrix'] as Map<String, dynamic>);
      final bool shareNow = _scope == 'group' &&
          widget.activeGroupId != null &&
          widget.activeGroupId!.isNotEmpty;
      if (shareNow) {
        await client.postJson(
          '/matrices/${Uri.encodeComponent(confirmed.id)}/share-to-group',
          idempotencyKey: 'mtx_sh_${DateTime.now().microsecondsSinceEpoch}',
          body: <String, dynamic>{'groupId': widget.activeGroupId},
        );
      }
      widget.onActiveMatrixChanged?.call(confirmed);
      if (!mounted) return;
      setState(() {
        _draftMatrix = null;
        _pickedFile = null;
        _titleController.clear();
        _textController.clear();
        _noticeVi = shareNow
            ? 'Đã xác nhận và đưa ma trận "${confirmed.titleVi}" vào kho nhóm.'
            : 'Đã bật ma trận "${confirmed.titleVi}" cho báo thức và Quán học.';
      });
      await _loadVault();
    } on PersonalApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorVi = e.messageVi);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forecastMatrix(String matrixId) async {
    final PersonalApiClient? client = widget.apiClient;
    if (client == null) return;
    try {
      final Map<String, dynamic> res = await client.getJson(
        '/matrices/${Uri.encodeComponent(matrixId)}/forecast',
      );
      final ExamMatrixForecastItem fc =
          ExamMatrixForecastItem.fromJson(_unwrapData(res));
      if (!mounted) return;
      setState(() => _forecasts[matrixId] = fc.summaryVi);
    } on PersonalApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorVi = e.messageVi);
    }
  }

  Future<void> _shareToGroup(String matrixId) async {
    final PersonalApiClient? client = widget.apiClient;
    final String? gid = widget.activeGroupId;
    if (client == null || gid == null || gid.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      await client.postJson(
        '/matrices/${Uri.encodeComponent(matrixId)}/share-to-group',
        idempotencyKey: 'mtx_share_${DateTime.now().microsecondsSinceEpoch}',
        body: <String, dynamic>{'groupId': gid},
      );
      if (!mounted) return;
      setState(() => _noticeVi = 'Đã gửi ma trận vào kho nhóm.');
    } on PersonalApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorVi = e.messageVi);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteMatrix(String matrixId) async {
    final PersonalApiClient? client = widget.apiClient;
    if (client == null || _busy) return;
    setState(() => _busy = true);
    try {
      await client.deleteJson('/matrices/${Uri.encodeComponent(matrixId)}');
      if (!mounted) return;
      setState(() {
        _confirmDeleteId = null;
        _noticeVi = 'Đã xóa ma trận khỏi kho.';
      });
      await _loadVault();
    } on PersonalApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorVi = e.messageVi);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openCheckpointQuiz(ExamMatrixItem matrix, String phase) async {
    final PersonalApiClient? client = widget.apiClient;
    if (client == null || _busy) return;
    setState(() {
      _busy = true;
      _errorVi = null;
    });
    try {
      final Map<String, dynamic> res = await client.postJson(
        '/matrices/${Uri.encodeComponent(matrix.id)}/checkpoint-question',
        idempotencyKey: 'mtx_cp_${DateTime.now().microsecondsSinceEpoch}',
        body: <String, dynamic>{'phase': phase},
      );
      final Map<String, dynamic> data = _unwrapData(res);
      final List<dynamic> rawQs =
          data['questions'] is List<dynamic> ? data['questions'] as List<dynamic> : const <dynamic>[];
      final Map<String, dynamic> cellMap =
          data['targetCell'] is Map<String, dynamic> ? data['targetCell'] as Map<String, dynamic> : const <String, dynamic>{};
      if (rawQs.isEmpty) {
        if (!mounted) return;
        setState(() => _errorVi = 'Chưa sinh được câu hỏi cho ma trận này.');
        return;
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (BuildContext ctx) => _MatrixCheckpointDialog(
          apiClient: client,
          matrix: matrix,
          cellId: (cellMap['cellId'] ?? (matrix.cells.isNotEmpty ? matrix.cells.first.id : '')).toString(),
          cellTitleVi: (cellMap['topicTitleVi'] ?? matrix.titleVi).toString(),
          phase: phase,
          questions: rawQs.whereType<Map<String, dynamic>>().toList(growable: false),
        ),
      );
      if (mounted) await _loadVault();
    } on PersonalApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorVi = e.messageVi);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = MindClockTheme.of(context);
    final List<ExamMatrixItem> filtered = _subjectFilter == 'ALL'
        ? _items
        : _items.where((ExamMatrixItem m) => m.subjectCode == _subjectFilter).toList();

    return Scaffold(
      backgroundColor: mc.paper,
      appBar: AppBar(
        title: const Text('Ma trận & Đề cương'),
        backgroundColor: mc.surface,
        foregroundColor: mc.ink,
        elevation: 0,
      ),
      body: SafeArea(
        child: widget.apiClient == null
            ? Center(
                child: Padding(
                  padding: EdgeInsets.all(mc.space24),
                  child: Text(
                    'Bạn đăng nhập để tải đề cương, đồng bộ với báo thức và nhóm học nhé.',
                    textAlign: TextAlign.center,
                    style: mc.bodyStyle,
                  ),
                ),
              )
            : ListView(
                padding: EdgeInsets.all(mc.space16),
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Cá nhân'),
                          selected: _scope == 'personal',
                          onSelected: (_) {
                            setState(() => _scope = 'personal');
                            _loadVault();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Nhóm học'),
                          selected: _scope == 'group',
                          onSelected: (_) {
                            setState(() => _scope = 'group');
                            _loadVault();
                          },
                        ),
                      ),
                    ],
                  ),
                  if (_errorVi != null) ...<Widget>[
                    SizedBox(height: mc.space12),
                    Container(
                      padding: EdgeInsets.all(mc.space12),
                      decoration: BoxDecoration(
                        color: mc.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: mc.error),
                      ),
                      child: Text(_errorVi!, style: mc.bodyStyle.copyWith(color: mc.error)),
                    ),
                  ],
                  if (_noticeVi != null) ...<Widget>[
                    SizedBox(height: mc.space12),
                    Container(
                      padding: EdgeInsets.all(mc.space12),
                      decoration: BoxDecoration(
                        color: mc.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: mc.primary),
                      ),
                      child: Text(_noticeVi!, style: mc.bodyStyle),
                    ),
                  ],
                  SizedBox(height: mc.space12),
                  Container(
                    padding: EdgeInsets.all(mc.space16),
                    decoration: BoxDecoration(
                      color: mc.surface,
                      borderRadius: BorderRadius.circular(mc.radiusPaper),
                      border: Border.all(color: mc.outline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Thêm đề cương mới', style: mc.sectionTitleStyle),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _gradeLevel,
                                decoration: const InputDecoration(
                                  labelText: 'Lớp',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                                items: kGradeLevelsVi
                                    .map((String g) => DropdownMenuItem<String>(
                                          value: g,
                                          child: Text(g),
                                        ))
                                    .toList(),
                                onChanged: (String? v) {
                                  if (v != null) setState(() => _gradeLevel = v);
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _subjectCode,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Môn',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                                items: kThptMatrixSubjects
                                    .map(((String, String) s) =>
                                        DropdownMenuItem<String>(
                                          value: s.$1,
                                          child: Text(
                                            s.$2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ))
                                    .toList(),
                                onChanged: (String? v) {
                                  if (v != null) setState(() => _subjectCode = v);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Tên đề cương (VD: Giữa kỳ II)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _textController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Dán nội dung đề cương hoặc chọn file/ảnh bên dưới',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            MindClockButton(
                              label: _pickedFile == null ? 'Chọn file/ảnh' : 'Đổi file/ảnh',
                              icon: MindClockIconKind.edit,
                              variant: MindClockButtonVariant.secondary,
                              expand: false,
                              onPressed: _busy ? null : _pickFileOrImage,
                            ),
                            MindClockButton(
                              label: _busy ? 'Đang xử lý...' : 'Phân tích',
                              icon: MindClockIconKind.check,
                              expand: false,
                              onPressed: _busy ? null : _parseMatrix,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_draftMatrix != null) ...<Widget>[
                    SizedBox(height: mc.space12),
                    Container(
                      padding: EdgeInsets.all(mc.space16),
                      decoration: BoxDecoration(
                        color: mc.primarySoft,
                        borderRadius: BorderRadius.circular(mc.radiusPaper),
                        border: Border.all(color: mc.primary, width: 1.4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Xác nhận chủ đề', style: mc.sectionTitleStyle),
                          const SizedBox(height: 6),
                          for (final ExamMatrixCellItem c in _draftMatrix!.cells)
                            CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              value: _checkedCells[c.id] ?? false,
                              title: Text(c.topicTitleVi),
                              subtitle: Text('Mức: ${c.difficultyLabelVi} · Giáp: ${c.armorHp}'),
                              onChanged: (bool? v) =>
                                  setState(() => _checkedCells[c.id] = v ?? false),
                            ),
                          const SizedBox(height: 6),
                          MindClockButton(
                            label: 'Xác nhận & bật',
                            icon: MindClockIconKind.check,
                            onPressed: _busy ? null : _confirmDraft,
                          ),
                        ],
                      ),
                    ),
                  ],
                  SizedBox(height: mc.space16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text('Kho đã lưu (${filtered.length})', style: mc.sectionTitleStyle),
                      ),
                      SizedBox(
                        width: 145,
                        child: DropdownButtonFormField<String>(
                          value: _subjectFilter,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                          items: <DropdownMenuItem<String>>[
                            const DropdownMenuItem<String>(value: 'ALL', child: Text('Tất cả môn')),
                            ...kThptMatrixSubjects.map(
                              ((String, String) s) => DropdownMenuItem<String>(
                                value: s.$1,
                                child: Text(s.$2, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          ],
                          onChanged: (String? v) {
                            if (v != null) setState(() => _subjectFilter = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: mc.space12),
                  if (_loading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (filtered.isEmpty)
                    Container(
                      padding: EdgeInsets.all(mc.space16),
                      decoration: BoxDecoration(
                        color: mc.surface,
                        borderRadius: BorderRadius.circular(mc.radiusPaper),
                        border: Border.all(color: mc.outline),
                      ),
                      child: Text(
                        'Chưa có ma trận nào ở mục này. Tải PDF, Word, ảnh chụp hoặc dán đề cương để bắt đầu nhé.',
                        style: mc.bodyStyle,
                      ),
                    )
                  else
                    for (final ExamMatrixItem m in filtered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          padding: EdgeInsets.all(mc.space16),
                          decoration: BoxDecoration(
                            color: mc.surface,
                            borderRadius: BorderRadius.circular(mc.radiusPaper),
                            border: Border.all(color: mc.outline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      m.titleVi,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: mc.bodyStrongStyle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${m.subjectLabelVi} · ${m.gradeLevel}',
                                    style: mc.chipLabelStyle.copyWith(color: mc.primary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              LinearProgressIndicator(
                                value: m.armorRatio,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Giáp còn: ${m.bossRemainingHp}/${m.bossTotalHp}',
                                style: mc.bodyStyle.copyWith(fontSize: 12, color: mc.inkMuted),
                              ),
                              if (_forecasts[m.id] != null) ...<Widget>[
                                const SizedBox(height: 6),
                                Text(_forecasts[m.id]!, style: mc.bodyStyle.copyWith(fontSize: 13)),
                              ],
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: <Widget>[
                                  if (m.status == 'active') ...<Widget>[
                                    MindClockButton(
                                      label: 'Mở khóa ca',
                                      expand: false,
                                      onPressed: _busy ? null : () => _openCheckpointQuiz(m, 'unlock'),
                                    ),
                                    MindClockButton(
                                      label: 'Phá giáp',
                                      variant: MindClockButtonVariant.secondary,
                                      expand: false,
                                      onPressed: _busy ? null : () => _openCheckpointQuiz(m, 'end_test'),
                                    ),
                                  ],
                                  MindClockButton(
                                    label: 'Xem dự đoán',
                                    variant: MindClockButtonVariant.subtle,
                                    expand: false,
                                    onPressed: () => _forecastMatrix(m.id),
                                  ),
                                  if (m.scope == 'personal' &&
                                      m.status == 'active' &&
                                      widget.activeGroupId != null &&
                                      widget.activeGroupId!.isNotEmpty)
                                    MindClockButton(
                                      label: 'Gửi nhóm',
                                      variant: MindClockButtonVariant.secondary,
                                      expand: false,
                                      onPressed: _busy ? null : () => _shareToGroup(m.id),
                                    ),
                                  if (_confirmDeleteId == m.id) ...<Widget>[
                                    MindClockButton(
                                      label: 'Xác nhận xóa',
                                      variant: MindClockButtonVariant.secondary,
                                      expand: false,
                                      onPressed: _busy ? null : () => _deleteMatrix(m.id),
                                    ),
                                    MindClockButton(
                                      label: 'Hủy',
                                      variant: MindClockButtonVariant.subtle,
                                      expand: false,
                                      onPressed: () => setState(() => _confirmDeleteId = null),
                                    ),
                                  ] else
                                    MindClockButton(
                                      label: 'Xóa',
                                      variant: MindClockButtonVariant.subtle,
                                      expand: false,
                                      onPressed: () => setState(() => _confirmDeleteId = m.id),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ),
      ),
    );
  }
}

class _MatrixCheckpointDialog extends StatefulWidget {
  const _MatrixCheckpointDialog({
    required this.apiClient,
    required this.matrix,
    required this.cellId,
    required this.cellTitleVi,
    required this.phase,
    required this.questions,
  });

  final PersonalApiClient apiClient;
  final ExamMatrixItem matrix;
  final String cellId;
  final String cellTitleVi;
  final String phase;
  final List<Map<String, dynamic>> questions;

  @override
  State<_MatrixCheckpointDialog> createState() => _MatrixCheckpointDialogState();
}

class _MatrixCheckpointDialogState extends State<_MatrixCheckpointDialog> {
  final Map<String, int> _mcqChoices = <String, int>{};
  final Map<String, String> _shortTexts = <String, String>{};
  final Map<String, List<bool?>> _tfChoices = <String, List<bool?>>{};
  final int _startedAtMs = DateTime.now().millisecondsSinceEpoch;
  bool _submitting = false;
  String? _resultVi;
  String? _errorVi;

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorVi = null;
    });
    try {
      final int elapsed =
          (DateTime.now().millisecondsSinceEpoch - _startedAtMs).clamp(1000, 600000);
      final List<Map<String, dynamic>> subs = <Map<String, dynamic>>[];
      for (final Map<String, dynamic> q in widget.questions) {
        final String qid = (q['id'] ?? q['questionId'] ?? '').toString();
        final String fmt = (q['questionFormat'] ?? '').toString().toUpperCase();
        if (fmt.contains('TRUE_FALSE')) {
          final List<bool?> raw = _tfChoices[qid] ?? <bool?>[null, null, null, null];
          subs.add(<String, dynamic>{
            'questionId': qid,
            'trueFalseChoices': raw.map((bool? b) => b ?? false).toList(),
            'elapsedMs': elapsed ~/ widget.questions.length,
          });
        } else if (fmt.contains('SHORT')) {
          subs.add(<String, dynamic>{
            'questionId': qid,
            'shortAnswerText': (_shortTexts[qid] ?? '').trim(),
            'elapsedMs': elapsed ~/ widget.questions.length,
          });
        } else {
          subs.add(<String, dynamic>{
            'questionId': qid,
            'chosenOptionIndex': _mcqChoices[qid] ?? -1,
            'elapsedMs': elapsed ~/ widget.questions.length,
          });
        }
      }
      final Map<String, dynamic> gradedRaw = await widget.apiClient.postJson(
        '/exams/grade',
        idempotencyKey: 'mtx_grade_${DateTime.now().microsecondsSinceEpoch}',
        body: <String, dynamic>{
          'submissions': subs,
          'blurCount': 0,
          'totalElapsedMs': elapsed,
        },
      );
      final Map<String, dynamic> gData =
          gradedRaw['data'] is Map<String, dynamic> ? gradedRaw['data'] as Map<String, dynamic> : gradedRaw;
      final int correct = (gData['correctCount'] as num?)?.toInt() ?? 0;
      final int total = (gData['totalQuestions'] as num?)?.toInt() ?? widget.questions.length;
      final Map<String, dynamic> armorRaw = await widget.apiClient.postJson(
        '/matrices/${Uri.encodeComponent(widget.matrix.id)}/checkpoint-submit',
        idempotencyKey: 'mtx_arm_${DateTime.now().microsecondsSinceEpoch}',
        body: <String, dynamic>{
          'cellId': widget.cellId,
          'correctCount': correct,
          'totalCount': total,
        },
      );
      final Map<String, dynamic> aData =
          armorRaw['data'] is Map<String, dynamic> ? armorRaw['data'] as Map<String, dynamic> : armorRaw;
      if (!mounted) return;
      setState(() {
        _resultVi =
            'Đúng $correct/$total câu · Trừ ${aData['damageDealt'] ?? 0} giáp (còn ${aData['armorRemaining'] ?? 0}).';
      });
    } on PersonalApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorVi = e.messageVi);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.phase == 'unlock' ? 'Ôn nhanh' : 'Phá giáp'}: ${widget.cellTitleVi}'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int i = 0; i < widget.questions.length; i++) ...<Widget>[
                Builder(builder: (_) {
                  final Map<String, dynamic> q = widget.questions[i];
                  final String qid = (q['id'] ?? q['questionId'] ?? 'q_$i').toString();
                  final String fmt = (q['questionFormat'] ?? '').toString().toUpperCase();
                  final String prompt = <String>[
                    if ((q['contextPassageVi'] ?? '').toString().trim().isNotEmpty)
                      q['contextPassageVi'].toString().trim(),
                    (q['stem'] ?? q['prompt'] ?? '').toString().trim(),
                  ].join('\n\n');
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        MathFormulaText('Câu ${i + 1}: $prompt'),
                        const SizedBox(height: 6),
                        if (fmt.contains('TRUE_FALSE'))
                          for (int si = 0;
                              si < ((q['statements'] as List<dynamic>?) ?? const <dynamic>[]).length;
                              si++)
                            Builder(builder: (_) {
                              final Map<String, dynamic> st =
                                  (q['statements'] as List<dynamic>)[si] as Map<String, dynamic>;
                              final List<bool?> cur = _tfChoices.putIfAbsent(
                                  qid, () => <bool?>[null, null, null, null]);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    MathFormulaText(
                                      '${st['key'] ?? 'abcd'[si]}) ${st['textVi'] ?? st['text'] ?? ''}',
                                    ),
                                    Row(
                                      children: <Widget>[
                                        ChoiceChip(
                                          label: const Text('Đúng'),
                                          selected: cur[si] == true,
                                          onSelected: _resultVi != null
                                              ? null
                                              : (_) => setState(() => cur[si] = true),
                                        ),
                                        const SizedBox(width: 8),
                                        ChoiceChip(
                                          label: const Text('Sai'),
                                          selected: cur[si] == false,
                                          onSelected: _resultVi != null
                                              ? null
                                              : (_) => setState(() => cur[si] = false),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            })
                        else if (fmt.contains('SHORT'))
                          TextField(
                            enabled: _resultVi == null,
                            decoration: const InputDecoration(
                              labelText: 'Đáp số ngắn',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            onChanged: (String v) => _shortTexts[qid] = v,
                          )
                        else
                          for (int oi = 0;
                              oi < ((q['options'] as List<dynamic>?) ?? const <dynamic>[]).length;
                              oi++)
                            RadioListTile<int>(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              value: oi,
                              groupValue: _mcqChoices[qid],
                              title: MathFormulaText(
                                '${'ABCD'[oi]}. ${((q['options'] as List<dynamic>)[oi]).toString()}',
                              ),
                              onChanged: _resultVi != null
                                  ? null
                                  : (int? v) => setState(() {
                                        if (v != null) _mcqChoices[qid] = v;
                                      }),
                            ),
                      ],
                    ),
                  );
                }),
              ],
              if (_errorVi != null)
                Text(_errorVi!, style: const TextStyle(color: Colors.red)),
              if (_resultVi != null)
                Text(_resultVi!, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đóng'),
        ),
        if (_resultVi == null)
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Đang chấm...' : 'Nộp đáp án'),
          ),
      ],
    );
  }
}
