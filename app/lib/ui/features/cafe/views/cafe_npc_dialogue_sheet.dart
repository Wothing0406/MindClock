import 'package:flutter/material.dart';

import '../../../../domain/models/cafe_npc_models.dart';
import '../../../../domain/services/cafe_npc_gateway.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';

/// Mở hộp thoại hỏi đáp Gemini AI + Vietsub 2 dòng chuẩn pixel cho 1 NPC Quán Cafe.
Future<void> showCafeNpcDialogueDialog({
  required BuildContext context,
  required CafeNpcProfile npc,
  required CafeNpcGateway gateway,
  String? gradeLevel,
  bool isAuthenticated = false,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) {
      return CafeNpcDialogueDialog(
        npc: npc,
        gateway: gateway,
        gradeLevel: gradeLevel,
        isAuthenticated: isAuthenticated,
      );
    },
  );
}

class CafeNpcDialogueDialog extends StatefulWidget {
  const CafeNpcDialogueDialog({
    super.key,
    required this.npc,
    required this.gateway,
    this.gradeLevel,
    this.isAuthenticated = false,
  });

  final CafeNpcProfile npc;
  final CafeNpcGateway gateway;
  final String? gradeLevel;
  final bool isAuthenticated;

  @override
  State<CafeNpcDialogueDialog> createState() => _CafeNpcDialogueDialogState();
}

class _CafeNpcDialogueDialogState extends State<CafeNpcDialogueDialog> {
  final TextEditingController _questionController = TextEditingController();
  final List<_NpcMessageEntry> _messages = <_NpcMessageEntry>[];
  CafeNpcAskResult? _latestResult;
  bool _sending = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final String intro = widget.npc.subjectCode != null
        ? 'Chào bạn! Mình là ${widget.npc.name} (${widget.npc.subjectCode}). Bạn đang vướng bước nào cứ hỏi nhé.'
        : 'Chào bạn! Mình là ${widget.npc.name}. Bạn muốn chọn bàn học hay cần gợi ý nhịp học?';
    _latestResult = CafeNpcAskResult(
      npcId: widget.npc.npcId,
      npcName: widget.npc.name,
      subjectCode: widget.npc.subjectCode,
      replyTextVi: intro,
      vietsubLines: wrapPixelVietsubLines(intro),
      followUpHintVi: widget.npc.speechRegister,
      expression: widget.npc.defaultExpression,
      gesture: widget.npc.defaultGesture,
      voiceProfile: widget.npc.voiceProfile,
      signatureChime: widget.npc.signatureChime,
      modelVersion: 'greeting',
      isFallback: true,
    );
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _sendQuestion([String? preset]) async {
    final String q = (preset ?? _questionController.text).trim();
    if (q.isEmpty || _sending) return;

    final List<CafeNpcTurn> history = _messages
        .map((_NpcMessageEntry m) => CafeNpcTurn(role: m.role, contentVi: m.text))
        .toList();

    setState(() {
      _sending = true;
      _errorText = null;
      _messages.add(_NpcMessageEntry(role: 'user', text: q));
      if (preset == null) {
        _questionController.clear();
      }
    });

    try {
      final CafeNpcAskResult res = await widget.gateway.askNpc(
        npcId: widget.npc.npcId,
        questionText: q,
        gradeLevel: widget.gradeLevel,
        recentTurns: history,
      );
      if (!mounted) return;
      setState(() {
        _sending = false;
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
    if (npc.category == 'service') {
      return const <String>[
        'Gợi ý chọn bàn Ngắt quãng 25p hay Chuyên sâu?',
        'Vào Cổng Song Song đấu Boss cần chuẩn bị gì?',
      ];
    }
    return <String>[
      'Gợi ý 1 bước giải dạng hay sai môn ${npc.subjectCode ?? "này"}?',
      'Mẹo nhớ nhanh kiến thức cốt lõi hôm nay?',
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
                                  ? 'Bản nháp offline'
                                  : 'Gemini AI',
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
              SizedBox(height: mc.space12),
              // Hộp thoại Vietsub pixel 2 dòng theo đặc tả thoại ngắn 2D
              Container(
                key: const ValueKey<String>('cafe-npc-vietsub-box'),
                width: double.infinity,
                padding: EdgeInsets.all(mc.space12),
                decoration: BoxDecoration(
                  color: mc.night,
                  borderRadius: BorderRadius.circular(mc.radiusControl),
                  border: Border.all(color: mc.sunrise, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: mc.space4,
                      children: <Widget>[
                        Text(
                          'Biểu cảm: ${active.expression} · Cử chỉ: ${active.gesture}',
                          style: mc.captionStyle.copyWith(
                            color: mc.sunrise,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (active.signatureChime.isNotEmpty)
                          Text(
                            'Chime: ${widget.npc.signatureMotif}',
                            style: mc.captionStyle.copyWith(
                              color: mc.nightText.withValues(alpha: 0.72),
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: mc.space8),
                    for (final String line in active.vietsubLines.take(2))
                      Text(
                        line,
                        style: mc.bodyStrongStyle.copyWith(
                          color: mc.nightText,
                          fontSize: 15,
                          height: 1.35,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: mc.space8),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (!widget.isAuthenticated)
                        Padding(
                          padding: EdgeInsets.only(bottom: mc.space8),
                          child: const MindClockNoticeBanner(
                            message:
                                'Đang ở chế độ khách/offline: NPC dùng lời khuyên theo vai mẫu. Đăng nhập để gọi Gemini AI trực tiếp từ máy chủ.',
                            isWarm: true,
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
                    ],
                  ),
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
