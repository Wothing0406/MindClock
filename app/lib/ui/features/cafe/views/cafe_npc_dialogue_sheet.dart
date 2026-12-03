import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../domain/models/cafe_npc_models.dart';
import '../../../../domain/services/cafe_npc_gateway.dart';
import '../../../../domain/services/cafe_realtime_dialogue_service.dart';
import '../../../../domain/services/media_picker_gateway.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import 'retro_typewriter_vietsub_box.dart';

/// Mở hộp thoại hỏi đáp Gemini AI + Vietsub 2 dòng chuẩn pixel cho 1 NPC Quán Cafe.
Future<void> showCafeNpcDialogueDialog({
  required BuildContext context,
  required CafeNpcProfile npc,
  required CafeNpcGateway gateway,
  MediaPickerGateway? mediaPickerGateway,
  String? gradeLevel,
  bool isAuthenticated = false,
  bool reduceMotion = false,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) {
      return CafeNpcDialogueDialog(
        npc: npc,
        gateway: gateway,
        mediaPickerGateway: mediaPickerGateway,
        gradeLevel: gradeLevel,
        isAuthenticated: isAuthenticated,
        reduceMotion: reduceMotion,
      );
    },
  );
}

class CafeNpcDialogueDialog extends StatefulWidget {
  const CafeNpcDialogueDialog({
    super.key,
    required this.npc,
    required this.gateway,
    this.mediaPickerGateway,
    this.gradeLevel,
    this.isAuthenticated = false,
    this.reduceMotion = false,
  });

  final CafeNpcProfile npc;
  final CafeNpcGateway gateway;
  final MediaPickerGateway? mediaPickerGateway;
  final String? gradeLevel;
  final bool isAuthenticated;
  final bool reduceMotion;

  @override
  State<CafeNpcDialogueDialog> createState() => _CafeNpcDialogueDialogState();
}

class _CafeNpcDialogueDialogState extends State<CafeNpcDialogueDialog> {
  final TextEditingController _questionController = TextEditingController();
  final List<_NpcMessageEntry> _messages = <_NpcMessageEntry>[];
  CafeNpcAskResult? _latestResult;
  bool _sending = false;
  bool _pickingPhoto = false;
  String? _attachedPhotoName;
  String? _attachedImageBase64;
  String? _errorText;
  late String? _selectedSubjectCode;

  static const List<({String code, String label})> _subjectChoices =
      <({String code, String label})>[
    (code: 'TOAN', label: 'Toán'),
    (code: 'NGU_VAN', label: 'Ngữ Văn'),
    (code: 'TIENG_ANH', label: 'Tiếng Anh'),
    (code: 'VAT_LY', label: 'Vật Lý'),
    (code: 'HOA_HOC', label: 'Hóa Học'),
    (code: 'SINH_HOC', label: 'Sinh Học'),
    (code: 'LICH_SU', label: 'Lịch Sử'),
    (code: 'DIA_LY', label: 'Địa Lý'),
    (code: 'TIN_HOC', label: 'Tin Học'),
    (code: 'GDCD', label: 'GDCD'),
  ];

  @override
  void initState() {
    super.initState();
    _selectedSubjectCode = widget.npc.subjectCode;
    final List<String> dynamicIntro =
        CafeRealtimeDialogueService.instance.nextDynamicLines(
      npcId: widget.npc.npcId,
      scenario: 'cafe_greeting',
      subjectCode: _selectedSubjectCode,
      gradeLevel: widget.gradeLevel,
      subjectNameVi: _selectedSubjectCode,
    );
    final String intro = widget.npc.subjectCode != null
        ? 'Chào bạn! Mình là ${widget.npc.name} (${widget.npc.subjectCode}). Bạn đang vướng bước nào cứ hỏi nhé.'
        : 'Chào bạn! Mình là ${widget.npc.name}. Bạn muốn chọn bàn học hay cần gợi ý nhịp học?';
    final List<String> initialLines =
        widget.gateway is CafeDynamicLineGateway && dynamicIntro.isNotEmpty
            ? dynamicIntro
            : wrapPixelVietsubLines(intro);
    _latestResult = CafeNpcAskResult(
      npcId: widget.npc.npcId,
      npcName: widget.npc.name,
      subjectCode: widget.npc.subjectCode,
      replyTextVi: intro,
      vietsubLines: initialLines,
      followUpHintVi: widget.npc.speechRegister,
      expression: widget.npc.defaultExpression,
      gesture: widget.npc.defaultGesture,
      voiceProfile: widget.npc.voiceProfile,
      signatureChime: widget.npc.signatureChime,
      modelVersion: 'greeting',
      isFallback: true,
    );
    if (widget.gateway is CafeDynamicLineGateway) {
      CafeRealtimeDialogueService.instance.prewarmScenarios(
        gateway: widget.gateway,
        npcId: widget.npc.npcId,
        gradeLevel: widget.gradeLevel,
        subjectCode: widget.npc.subjectCode,
        scenarios: const <String>['cafe_greeting'],
      );
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _pickQuestionPhoto() async {
    if (_pickingPhoto || _sending) return;
    final MediaPickerGateway picker =
        widget.mediaPickerGateway ?? const UnboundMediaPickerGateway();
    setState(() {
      _pickingPhoto = true;
      _errorText = null;
    });
    final MediaPickResult res = await picker.pickAvatarImage();
    if (!mounted) return;
    if (!res.picked || res.localPath == null) {
      setState(() {
        _pickingPhoto = false;
        if (!res.cancelled && res.errorMessageVi != null) {
          _errorText = res.errorMessageVi;
        }
      });
      return;
    }

    String? b64;
    try {
      final File file = File(res.localPath!);
      if (file.existsSync() && file.lengthSync() <= 2 * 1024 * 1024) {
        final List<int> bytes = file.readAsBytesSync();
        if (bytes.isNotEmpty) {
          b64 = base64Encode(bytes);
        }
      }
    } catch (_) {
      b64 = null;
    }
    if (!mounted) return;
    setState(() {
      _pickingPhoto = false;
      _attachedPhotoName = res.displayName ?? 'anh_de_bai.jpg';
      _attachedImageBase64 = b64;
    });
  }

  Future<void> _sendQuestion([String? preset]) async {
    final String rawQ = (preset ?? _questionController.text).trim();
    final String q = (rawQ.isEmpty && _attachedPhotoName != null)
        ? 'Nhờ gợi mở 1 bước bài trong ảnh $_attachedPhotoName.'
        : rawQ;
    if (q.isEmpty || _sending) return;

    final String displayUserMsg = _attachedPhotoName != null
        ? '[Ảnh: $_attachedPhotoName] $q'
        : q;
    final String? b64ToSend = _attachedImageBase64;
    final List<CafeNpcTurn> history = _messages
        .map((_NpcMessageEntry m) => CafeNpcTurn(role: m.role, contentVi: m.text))
        .toList();

    final List<String> instantThinkingLines =
        CafeRealtimeDialogueService.instance.buildInstantPendingLine(
      npc: widget.npc,
      subjectCode: widget.npc.subjectCode,
      hasImage: b64ToSend != null,
    );
    setState(() {
      _sending = true;
      _errorText = null;
      _messages.add(_NpcMessageEntry(role: 'user', text: displayUserMsg));
      if (preset == null) {
        _questionController.clear();
      }
      _latestResult = CafeNpcAskResult(
        npcId: widget.npc.npcId,
        npcName: widget.npc.name,
        subjectCode: widget.npc.subjectCode,
        replyTextVi: instantThinkingLines.join(' '),
        vietsubLines: instantThinkingLines,
        followUpHintVi: 'Đang lấy phản hồi realtime từ ${widget.npc.name}...',
        expression: 'thinking',
        gesture: 'talk',
        voiceProfile: widget.npc.voiceProfile,
        signatureChime: widget.npc.signatureChime,
        modelVersion: 'instant-pending',
        isFallback: false,
      );
    });

    try {
      final CafeNpcGateway gw = widget.gateway;
      final CafeNpcAskResult res = gw is CafeSubjectAskGateway
          ? await gw.askNpcWithSubject(
              npcId: widget.npc.npcId,
              questionText: q,
              gradeLevel: widget.gradeLevel,
              subjectCode: _selectedSubjectCode,
              recentTurns: history,
              imageBase64: b64ToSend,
            )
          : await gw.askNpc(
              npcId: widget.npc.npcId,
              questionText: q,
              gradeLevel: widget.gradeLevel,
              recentTurns: history,
              imageBase64: b64ToSend,
            );
      if (!mounted) return;
      setState(() {
        _sending = false;
        _attachedPhotoName = null;
        _attachedImageBase64 = null;
        _latestResult = res;
        _messages.add(_NpcMessageEntry(
          role: 'npc',
          text: res.replyTextVi,
          isFallback: res.isFallback,
        ));
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _errorText = 'Không gọi được phản hồi lúc này, thử lại sau nhé.';
      });
    }
  }

  List<String> _quickPromptsFor(CafeNpcProfile npc) {
    final String grade = (widget.gradeLevel ?? '').trim().isNotEmpty
        ? widget.gradeLevel!.trim()
        : 'THPT';
    if (npc.category == 'service') {
      return const <String>[
        'Gợi ý chọn bàn Ngắt quãng 25p hay Chuyên sâu?',
        'Kiểm tra quy tắc Quỹ Trà Sữa & Gánh bạn?',
      ];
    }
    return <String>[
      'Gợi ý bước 1 dạng bài ${npc.subjectCode ?? "này"} ($grade)?',
      'Mẹo nhớ công thức & tránh bẫy hay sai?',
      'Kiểm tra giúp đáp án vừa làm sai chỗ nào?',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final CafeNpcAskResult active = _latestResult!;
    final List<String> quickPrompts = _quickPromptsFor(widget.npc);

    return Dialog(
      insetPadding: EdgeInsets.symmetric(horizontal: mc.space12, vertical: mc.space16),
      backgroundColor: mc.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(mc.radiusCard),
        side: BorderSide(color: mc.outline, width: 1.5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 580),
        child: Padding(
          padding: EdgeInsets.all(mc.space16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: mc.primarySoft,
                      borderRadius: BorderRadius.circular(mc.radiusControl),
                      border: Border.all(color: mc.primary),
                    ),
                    alignment: Alignment.center,
                    child: MindClockIcon(
                      widget.npc.category == 'service'
                          ? MindClockIconKind.arena
                          : MindClockIconKind.book,
                      color: mc.primary,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: mc.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(widget.npc.name, style: mc.sectionTitleStyle),
                        Wrap(
                          spacing: mc.space4,
                          runSpacing: mc.space4,
                          children: <Widget>[
                            if (widget.npc.subjectCode != null)
                              MindClockStatusPill(
                                label: widget.npc.subjectCode!,
                                accentWarm: false,
                              ),
                            MindClockStatusPill(
                              label: active.isFallback
                                  ? 'Gợi ý nhanh'
                                  : 'Cố vấn AI',
                              accentWarm: active.isFallback,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey<String>('cafe-npc-close'),
                    tooltip: 'Đóng thoại NPC',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: MindClockIcon(
                      MindClockIconKind.stop,
                      color: mc.inkMuted,
                      size: 18,
                    ),
                  ),
                ],
              ),
              SizedBox(height: mc.space8),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // Hộp thoại Vietsub pixel 2 dòng chạy chữ game cổ (SNES/GBA typewriter)
                      RetroTypewriterVietsubBox(
                        boxKey: const ValueKey<String>('cafe-npc-vietsub-box'),
                        speakerLabel:
                            'Biểu cảm: ${active.expression} · Cử chỉ: ${active.gesture}',
                        badgeText: active.signatureChime.isNotEmpty
                            ? 'Chime: ${widget.npc.signatureMotif}'
                            : null,
                        lines: active.vietsubLines.take(2).toList(),
                        reduceMotion: widget.reduceMotion,
                        borderColor: mc.sunrise,
                        speakerColor: mc.sunrise,
                      ),
                      SizedBox(height: mc.space8),
                      if (widget.npc.speechRegister.isNotEmpty) ...<Widget>[
                        Container(
                          key: const ValueKey<String>('cafe-npc-persona-card'),
                          width: double.infinity,
                          padding: EdgeInsets.all(mc.space8),
                          decoration: BoxDecoration(
                            color: mc.paper,
                            borderRadius: BorderRadius.circular(mc.radiusChip),
                            border: Border.all(color: mc.outline),
                          ),
                          child: Text(
                            'Tính cách & Cách hỏi: ${widget.npc.speechRegister}',
                            style: mc.captionStyle,
                          ),
                        ),
                        SizedBox(height: mc.space8),
                      ],
                      if (!widget.isAuthenticated)
                        Padding(
                          padding: EdgeInsets.only(bottom: mc.space8),
                          child: const MindClockNoticeBanner(
                            message:
                                'Bạn đang dùng chế độ khách. Đăng nhập để cố vấn AI gợi ý chi tiết theo đúng lớp & môn của bạn.',
                            isWarm: true,
                          ),
                        ),
                      Padding(
                        padding: EdgeInsets.only(bottom: mc.space8),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: <Widget>[
                              for (final ({String code, String label}) item
                                  in _subjectChoices)
                                Padding(
                                  padding: EdgeInsets.only(right: mc.space4),
                                  child: ChoiceChip(
                                    key: ValueKey<String>(
                                      'cafe-npc-subject-${item.code}',
                                    ),
                                    label: Text(item.label),
                                    selected: _selectedSubjectCode == item.code,
                                    onSelected: (_) => setState(
                                      () => _selectedSubjectCode = item.code,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (_messages.isEmpty)
                        Text(
                          active.replyTextVi,
                          style: mc.bodyStyle,
                        )
                      else
                        for (final _NpcMessageEntry msg in _messages)
                          Container(
                            width: double.infinity,
                            margin: EdgeInsets.only(bottom: mc.space8),
                            padding: EdgeInsets.all(mc.space12),
                            decoration: BoxDecoration(
                              color: msg.role == 'user'
                                  ? mc.primarySoft
                                  : mc.paper,
                              borderRadius:
                                  BorderRadius.circular(mc.radiusControl),
                              border: Border.all(
                                color: msg.role == 'user'
                                    ? mc.primary
                                    : mc.outline,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  msg.role == 'user'
                                      ? 'Bạn'
                                      : '${widget.npc.name}${msg.isFallback ? " (offline)" : ""}',
                                  style: mc.chipLabelStyle.copyWith(
                                    color: msg.role == 'user'
                                        ? mc.primary
                                        : mc.ink,
                                  ),
                                ),
                                SizedBox(height: mc.space4),
                                Text(msg.text, style: mc.bodyStyle),
                              ],
                            ),
                          ),
                      if (active.followUpHintVi.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(top: mc.space4),
                          child: Text(
                            'Gợi ý tiếp: ${active.followUpHintVi}',
                            style: mc.captionStyle,
                          ),
                        ),
                      if (_errorText != null) ...<Widget>[
                        SizedBox(height: mc.space8),
                        Text(
                          _errorText!,
                          style: mc.captionStyle.copyWith(color: mc.error),
                        ),
                      ],
                      SizedBox(height: mc.space8),
                      Wrap(
                        spacing: mc.space8,
                        runSpacing: mc.space8,
                        children: <Widget>[
                          ActionChip(
                            key: const ValueKey<String>('cafe-npc-attach-photo'),
                            backgroundColor: _attachedPhotoName != null
                                ? mc.sunriseSoft
                                : mc.paper,
                            side: BorderSide(
                              color: _attachedPhotoName != null
                                  ? mc.sunrise
                                  : mc.outline,
                            ),
                            label: Text(
                              _pickingPhoto
                                  ? 'Đang mở ảnh...'
                                  : (_attachedPhotoName != null
                                      ? 'Ảnh: $_attachedPhotoName (chạm đổi)'
                                      : 'Đính kèm ảnh đề'),
                              style: mc.captionStyle.copyWith(color: mc.ink),
                            ),
                            onPressed: (_sending || _pickingPhoto)
                                ? null
                                : _pickQuestionPhoto,
                          ),
                          for (final String prompt in quickPrompts)
                            ActionChip(
                              backgroundColor: mc.paper,
                              side: BorderSide(color: mc.outline),
                              label: Text(
                                prompt,
                                style: mc.captionStyle.copyWith(color: mc.ink),
                              ),
                              onPressed:
                                  _sending ? null : () => _sendQuestion(prompt),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: mc.space8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      key: const ValueKey<String>('cafe-npc-question-input'),
                      controller: _questionController,
                      enabled: !_sending,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendQuestion(),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Nhập câu hỏi cho ${widget.npc.name}...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: mc.space12,
                          vertical: mc.space12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(mc.radiusControl),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: mc.space8),
                  SizedBox(
                    width: 88,
                    child: MindClockButton(
                      key: const ValueKey<String>('cafe-npc-send-button'),
                      label: _sending ? '...' : 'Hỏi',
                      onPressed: _sending ? null : () => _sendQuestion(),
                      expand: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NpcMessageEntry {
  const _NpcMessageEntry({
    required this.role,
    required this.text,
    this.isFallback = false,
  });

  final String role;
  final String text;
  final bool isFallback;
}
