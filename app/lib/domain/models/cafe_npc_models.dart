/// Models giao tiếp NPC Quán Cafe 2D + Gemini AI (`/v1/cafe/npcs`, `/v1/cafe/npc/ask`).
library;

class CafeNpcVoiceProfile {
  const CafeNpcVoiceProfile({
    this.provider = 'gemini_voice',
    this.timbre = 'warm',
    this.pitch = 0.0,
    this.rate = 1.0,
  });

  final String provider;
  final String timbre;
  final double pitch;
  final double rate;

  factory CafeNpcVoiceProfile.fromJson(Map<String, dynamic> json) {
    return CafeNpcVoiceProfile(
      provider: (json['provider'] as String?) ?? 'gemini_voice',
      timbre: (json['timbre'] as String?) ?? 'warm',
      pitch: (json['pitch'] as num?)?.toDouble() ?? 0.0,
      rate: (json['rate'] as num?)?.toDouble() ?? 1.0,
    );
  }
}

class CafePlayerPersonaContext {
  const CafePlayerPersonaContext({
    this.winStreak = 0,
    this.studyStreakDays = 0,
    this.consecutiveWrong = 0,
    this.daysInactive = 0,
    this.justDefeatedBossId,
    this.justDefeatedBossLevel = 0,
    this.activePartySize = 1,
    this.lastBattleResult,
  });

  final int winStreak;
  final int studyStreakDays;
  final int consecutiveWrong;
  final int daysInactive;
  final String? justDefeatedBossId;
  final int justDefeatedBossLevel;
  final int activePartySize;
  final String? lastBattleResult;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'winStreak': winStreak,
        'studyStreakDays': studyStreakDays,
        'consecutiveWrong': consecutiveWrong,
        'daysInactive': daysInactive,
        if (justDefeatedBossId != null)
          'justDefeatedBossId': justDefeatedBossId,
        'justDefeatedBossLevel': justDefeatedBossLevel,
        'activePartySize': activePartySize,
        if (lastBattleResult != null) 'lastBattleResult': lastBattleResult,
      };
}

class CafeNpcProfile {
  const CafeNpcProfile({
    required this.npcId,
    required this.name,
    required this.category,
    this.subjectCode,
    required this.zone,
    required this.speechRegister,
    this.personaArchetype = 'CHEERFUL_ENTHUSIAST',
    this.personaArchetypeLabelVi = 'Vui vẻ nhiệt huyết',
    this.voiceProfile = const CafeNpcVoiceProfile(),
    this.signatureChime = '',
    this.signatureMotif = '',
    this.defaultExpression = 'happy',
    this.defaultGesture = 'nod',
  });

  final String npcId;
  final String name;
  final String category;
  final String? subjectCode;
  final String zone;
  final String speechRegister;
  final String personaArchetype;
  final String personaArchetypeLabelVi;
  final CafeNpcVoiceProfile voiceProfile;
  final String signatureChime;
  final String signatureMotif;
  final String defaultExpression;
  final String defaultGesture;

  factory CafeNpcProfile.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> voiceMap =
        (json['voiceProfile'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
    return CafeNpcProfile(
      npcId: (json['npcId'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'subject_expert',
      subjectCode: json['subjectCode'] as String?,
      zone: (json['zone'] as String?) ?? '',
      speechRegister: (json['speechRegister'] as String?) ?? '',
      personaArchetype:
          (json['personaArchetype'] as String?) ?? 'CHEERFUL_ENTHUSIAST',
      personaArchetypeLabelVi:
          (json['personaArchetypeLabelVi'] as String?) ?? 'Vui vẻ nhiệt huyết',
      voiceProfile: CafeNpcVoiceProfile.fromJson(voiceMap),
      signatureChime: (json['signatureChime'] as String?) ?? '',
      signatureMotif: (json['signatureMotif'] as String?) ?? '',
      defaultExpression: (json['defaultExpression'] as String?) ?? 'happy',
      defaultGesture: (json['defaultGesture'] as String?) ?? 'nod',
    );
  }
}

class CafeNpcTurn {
  const CafeNpcTurn({
    required this.role,
    required this.contentVi,
  });

  /// 'user' | 'assistant' | 'npc'
  final String role;
  final String contentVi;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'role': role,
        'contentVi': contentVi,
      };
}

class VietsubSegment {
  const VietsubSegment({
    required this.index,
    required this.textVi,
    required this.startMs,
    required this.endMs,
  });

  final int index;
  final String textVi;
  final int startMs;
  final int endMs;

  factory VietsubSegment.fromJson(Map<String, dynamic> json) {
    return VietsubSegment(
      index: (json['index'] as num?)?.toInt() ?? 0,
      textVi: (json['textVi'] as String?) ?? '',
      startMs: (json['startMs'] as num?)?.toInt() ?? 0,
      endMs: (json['endMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class CafeNpcAskResult {
  const CafeNpcAskResult({
    required this.npcId,
    required this.npcName,
    this.subjectCode,
    required this.replyTextVi,
    required this.vietsubLines,
    required this.followUpHintVi,
    required this.expression,
    required this.gesture,
    this.personaArchetype = 'CHEERFUL_ENTHUSIAST',
    this.personaArchetypeLabelVi = 'Vui vẻ nhiệt huyết',
    this.contextState = 'default',
    this.voiceProfile = const CafeNpcVoiceProfile(),
    this.signatureChime = '',
    this.audioWavBase64,
    this.ttsModel,
    this.ttsVoice,
    this.ttsStatus = 'fallback_text_only',
    this.vietsubSegments = const <VietsubSegment>[],
    this.modelVersion = 'gemini-fallback',
    this.isFallback = false,
  });

  final String npcId;
  final String npcName;
  final String? subjectCode;
  final String replyTextVi;
  final List<String> vietsubLines;
  final String followUpHintVi;
  final String expression;
  final String gesture;
  final String personaArchetype;
  final String personaArchetypeLabelVi;
  final String contextState;
  final CafeNpcVoiceProfile voiceProfile;
  final String signatureChime;
  final String? audioWavBase64;
  final String? ttsModel;
  final String? ttsVoice;
  final String ttsStatus;
  final List<VietsubSegment> vietsubSegments;
  final String modelVersion;
  final bool isFallback;

  factory CafeNpcAskResult.fromJson(Map<String, dynamic> json) {
    final List<String> rawLines = ((json['vietsubLines'] as List<dynamic>?) ??
            const <dynamic>[])
        .map((dynamic e) => e.toString())
        .where((String s) => s.trim().isNotEmpty)
        .toList();
    final String reply = (json['replyTextVi'] as String?) ?? '';
    final Map<String, dynamic> voiceMap =
        (json['voiceProfile'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
    final List<VietsubSegment> parsedSegments =
        ((json['vietsubSegments'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map((Map<dynamic, dynamic> item) =>
                VietsubSegment.fromJson(item.cast<String, dynamic>()))
            .where((VietsubSegment s) => s.textVi.trim().isNotEmpty)
            .toList(growable: false);
    final String? rawWav = (json['audioWavBase64'] as String?)?.trim();

    return CafeNpcAskResult(
      npcId: (json['npcId'] as String?) ?? '',
      npcName: (json['npcName'] as String?) ?? '',
      subjectCode: json['subjectCode'] as String?,
      replyTextVi: reply,
      vietsubLines:
          rawLines.isNotEmpty ? rawLines : wrapPixelVietsubLines(reply),
      followUpHintVi: (json['followUpHintVi'] as String?) ?? '',
      expression: (json['expression'] as String?) ?? 'happy',
      gesture: (json['gesture'] as String?) ?? 'nod',
      personaArchetype:
          (json['personaArchetype'] as String?) ?? 'CHEERFUL_ENTHUSIAST',
      personaArchetypeLabelVi:
          (json['personaArchetypeLabelVi'] as String?) ?? 'Vui vẻ nhiệt huyết',
      contextState: (json['contextState'] as String?) ?? 'default',
      voiceProfile: CafeNpcVoiceProfile.fromJson(voiceMap),
      signatureChime: (json['signatureChime'] as String?) ?? '',
      audioWavBase64: (rawWav != null && rawWav.isNotEmpty) ? rawWav : null,
      ttsModel: (json['ttsModel'] as String?)?.trim(),
      ttsVoice: (json['ttsVoice'] as String?)?.trim(),
      ttsStatus: (json['ttsStatus'] as String?)?.trim().isNotEmpty == true
          ? (json['ttsStatus'] as String).trim()
          : 'fallback_text_only',
      vietsubSegments: parsedSegments,
      modelVersion: (json['modelVersion'] as String?) ?? 'gemini',
      isFallback: (json['isFallback'] as bool?) ?? false,
    );
  }
}

/// Ngắt câu trả lời thành tối đa 2 dòng ngắn <= 44 ký tự cho hộp thoại pixel 2D.
List<String> wrapPixelVietsubLines(
  String text, {
  int maxCharsPerLine = 44,
  int maxLines = 2,
}) {
  final String clean = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (clean.isEmpty) {
    return const <String>['Mình đang lắng nghe bạn đây.'];
  }
  final List<String> words = clean.split(' ');
  final List<String> lines = <String>[];
  String cur = '';
  for (final String word in words) {
    final String candidate = cur.isEmpty ? word : '$cur $word';
    if (candidate.length <= maxCharsPerLine) {
      cur = candidate;
    } else {
      if (cur.isNotEmpty) {
        lines.add(cur);
        if (lines.length >= maxLines) break;
      }
      cur = word.length <= maxCharsPerLine
          ? word
          : word.substring(0, maxCharsPerLine);
    }
  }
  if (lines.length < maxLines && cur.isNotEmpty) {
    lines.add(cur);
  }
  if (lines.length == maxLines &&
      words.join(' ').length > lines.join(' ').length &&
      lines.last.length >= 4) {
    final String tail = lines.last;
    lines[lines.length - 1] =
        '${tail.substring(0, (maxCharsPerLine - 3).clamp(1, tail.length))}...';
  }
  return lines;
}
