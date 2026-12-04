import '../cafe/cafe_playable_roster.dart';
import 'alarm_config.dart';
import 'alarm_occurrence.dart';
import 'cafe_pact_quest_models.dart';
import 'daily_todo_task.dart';
import 'learning_progress_models.dart';
import 'study_profile.dart';
import 'timetable.dart';
import 'wake_suggestion.dart';

/// Cài đặt đồ họa 2D, âm lượng 3 bus game & nhân vật Quán Cafe lưu cục bộ (`V2-01` + `T099`).
class CafeGraphicsSettings {
  const CafeGraphicsSettings({
    this.graphicsQuality = 'medium',
    this.targetFps = 60,
    this.reduceMotion = false,
    this.cafeCharacterId = 'an-nhien',
    this.bgmVolume = 0.65,
    this.sfxVolume = 0.80,
    this.voiceVolume = 0.85,
    this.audioMuted = false,
    this.darkThemeEnabled = false,
  });

  /// Mức đồ họa: `low`, `medium`, `high`.
  final String graphicsQuality;

  /// Mục tiêu khung hình: `30` hoặc `60`.
  final int targetFps;

  /// Giảm chuyển động (Accessibility).
  final bool reduceMotion;

  /// Nhân vật đại diện trong Quán Cafe: `an-nhien` (Nữ) hoặc `gia-huy` (Nam).
  final String cafeCharacterId;

  /// Âm lượng thanh kéo nhạc nền Lo-fi (`0.0..1.0`).
  final double bgmVolume;

  /// Âm lượng thanh kéo hiệu ứng (`0.0..1.0`).
  final double sfxVolume;

  /// Âm lượng thanh kéo thoại & nhạc hiệu NPC (`0.0..1.0`).
  final double voiceVolume;

  /// Tắt toàn bộ âm thanh Quán Cafe (không ảnh hưởng báo thức Android).
  final bool audioMuted;

  /// Bật giao diện tối (mặc định `false` = giao diện Sáng ấm đặc trưng của MindClock).
  final bool darkThemeEnabled;

  /// Trả về biên độ gain thực theo đường cong `slider^2` (khớp tai người) của bus `'bgm' | 'sfx' | 'voice'`.
  double effectiveGainFor(String bus) {
    if (audioMuted) return 0.0;
    final double slider = switch (bus) {
      'bgm' => bgmVolume,
      'sfx' => sfxVolume,
      'voice' => voiceVolume,
      _ => 1.0,
    }.clamp(0.0, 1.0);
    return slider * slider;
  }

  CafeGraphicsSettings copyWith({
    String? graphicsQuality,
    int? targetFps,
    bool? reduceMotion,
    String? cafeCharacterId,
    double? bgmVolume,
    double? sfxVolume,
    double? voiceVolume,
    bool? audioMuted,
    bool? darkThemeEnabled,
  }) {
    return CafeGraphicsSettings(
      graphicsQuality: graphicsQuality ?? this.graphicsQuality,
      targetFps: targetFps ?? this.targetFps,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      cafeCharacterId: cafeCharacterId ?? this.cafeCharacterId,
      bgmVolume: (bgmVolume ?? this.bgmVolume).clamp(0.0, 1.0),
      sfxVolume: (sfxVolume ?? this.sfxVolume).clamp(0.0, 1.0),
      voiceVolume: (voiceVolume ?? this.voiceVolume).clamp(0.0, 1.0),
      audioMuted: audioMuted ?? this.audioMuted,
      darkThemeEnabled: darkThemeEnabled ?? this.darkThemeEnabled,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'graphicsQuality': graphicsQuality,
        'targetFps': targetFps,
        'reduceMotion': reduceMotion,
        'cafeCharacterId': cafeCharacterId,
        'bgmVolume': bgmVolume,
        'sfxVolume': sfxVolume,
        'voiceVolume': voiceVolume,
        'audioMuted': audioMuted,
        'darkThemeEnabled': darkThemeEnabled,
      };

  factory CafeGraphicsSettings.fromJson(Map<String, dynamic> json) {
    final String q = (json['graphicsQuality'] as String? ?? 'medium').trim();
    final int fps = json['targetFps'] as int? ?? 60;
    final String ch = (json['cafeCharacterId'] as String? ?? 'an-nhien').trim();
    return CafeGraphicsSettings(
      graphicsQuality: <String>{'low', 'medium', 'high'}.contains(q)
          ? q
          : 'medium',
      targetFps: fps == 30 ? 30 : 60,
      reduceMotion: json['reduceMotion'] as bool? ?? false,
      cafeCharacterId: CafePlayableRoster.normalizeCharacterId(ch),
      bgmVolume: ((json['bgmVolume'] as num?)?.toDouble() ?? 0.65).clamp(0.0, 1.0),
      sfxVolume: ((json['sfxVolume'] as num?)?.toDouble() ?? 0.80).clamp(0.0, 1.0),
      voiceVolume: ((json['voiceVolume'] as num?)?.toDouble() ?? 0.85).clamp(0.0, 1.0),
      audioMuted: json['audioMuted'] as bool? ?? false,
      darkThemeEnabled: json['darkThemeEnabled'] as bool? ?? false,
    );
  }
}

/// Toàn bộ trạng thái cục bộ của người dùng khách.
class GuestWorkspace {
  const GuestWorkspace({
    this.onboardingCompleted = false,
    this.profile = const StudyProfile(),
    required this.timetable,
    this.alarms = const <AlarmConfig>[],
    this.alarmOccurrences = const <AlarmOccurrenceRecord>[],
    this.wakePreferences = const WakeSuggestionInput(
      classStartMinutes: 420,
      commuteMinutes: 25,
      prepMinutes: 30,
      bufferMinutes: 10,
    ),
    this.dailyTasks = const <DailyTodoTask>[],
    this.doneScheduleKeys = const <String>[],
    this.cafeSettings = const CafeGraphicsSettings(),
    this.cafeEconomy = const CafeEconomyState(),
    this.learningLedger = const LearningProgressLedger(),
    this.lastSavedIso,
  });

  factory GuestWorkspace.initial() => GuestWorkspace(
        onboardingCompleted: false,
        profile: const StudyProfile(),
        timetable: WeeklyTimetable(),
        alarms: const <AlarmConfig>[],
        alarmOccurrences: const <AlarmOccurrenceRecord>[],
        dailyTasks: const <DailyTodoTask>[],
        doneScheduleKeys: const <String>[],
        cafeSettings: const CafeGraphicsSettings(),
        cafeEconomy: const CafeEconomyState(),
        learningLedger: const LearningProgressLedger(),
      );

  final bool onboardingCompleted;
  final StudyProfile profile;
  final WeeklyTimetable timetable;
  final List<AlarmConfig> alarms;
  final List<AlarmOccurrenceRecord> alarmOccurrences;
  final WakeSuggestionInput wakePreferences;
  final List<DailyTodoTask> dailyTasks;
  final List<String> doneScheduleKeys;
  final CafeGraphicsSettings cafeSettings;
  final CafeEconomyState cafeEconomy;
  final LearningProgressLedger learningLedger;
  final String? lastSavedIso;

  AlarmConfig? get primaryAlarm => alarms.isEmpty ? null : alarms.first;

  GuestWorkspace copyWith({
    bool? onboardingCompleted,
    StudyProfile? profile,
    WeeklyTimetable? timetable,
    List<AlarmConfig>? alarms,
    List<AlarmOccurrenceRecord>? alarmOccurrences,
    WakeSuggestionInput? wakePreferences,
    List<DailyTodoTask>? dailyTasks,
    List<String>? doneScheduleKeys,
    CafeGraphicsSettings? cafeSettings,
    CafeEconomyState? cafeEconomy,
    LearningProgressLedger? learningLedger,
    String? lastSavedIso,
  }) {
    return GuestWorkspace(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      profile: profile ?? this.profile,
      timetable: timetable ?? this.timetable,
      alarms: alarms ?? this.alarms,
      alarmOccurrences: alarmOccurrences ?? this.alarmOccurrences,
      wakePreferences: wakePreferences ?? this.wakePreferences,
      dailyTasks: dailyTasks ?? this.dailyTasks,
      doneScheduleKeys: doneScheduleKeys ?? this.doneScheduleKeys,
      cafeSettings: cafeSettings ?? this.cafeSettings,
      cafeEconomy: cafeEconomy ?? this.cafeEconomy,
      learningLedger: learningLedger ?? this.learningLedger,
      lastSavedIso: lastSavedIso ?? this.lastSavedIso,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'schemaVersion': 3,
        'onboardingCompleted': onboardingCompleted,
        'profile': profile.toJson(),
        'timetable': timetable.toJson(),
        'alarms': alarms.map((AlarmConfig a) => a.toJson()).toList(),
        'alarmOccurrences':
            alarmOccurrences.map((AlarmOccurrenceRecord o) => o.toJson()).toList(),
        'wakePreferences': wakePreferences.toJson(),
        'dailyTasks': dailyTasks.map((DailyTodoTask t) => t.toJson()).toList(),
        'doneScheduleKeys': doneScheduleKeys,
        'cafeSettings': cafeSettings.toJson(),
        'cafeEconomy': cafeEconomy.toJson(),
        'learningLedger': learningLedger.toJson(),
        'lastSavedIso': lastSavedIso,
      };

  factory GuestWorkspace.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawAlarms =
        json['alarms'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> rawOccurrences =
        json['alarmOccurrences'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> rawTasks =
        json['dailyTasks'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> rawDoneKeys =
        json['doneScheduleKeys'] as List<dynamic>? ?? <dynamic>[];
    final Map<String, dynamic>? rawProfile =
        json['profile'] as Map<String, dynamic>?;
    final Map<String, dynamic>? rawTimetable =
        json['timetable'] as Map<String, dynamic>?;
    final Map<String, dynamic>? rawWakePrefs =
        json['wakePreferences'] as Map<String, dynamic>?;
    final Map<String, dynamic>? rawCafeSettings =
        json['cafeSettings'] as Map<String, dynamic>?;
    final Map<String, dynamic>? rawCafeEconomy =
        json['cafeEconomy'] as Map<String, dynamic>?;
    final Map<String, dynamic>? rawLearningLedger =
        json['learningLedger'] as Map<String, dynamic>?;

    return GuestWorkspace(
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
      profile: rawProfile != null
          ? StudyProfile.fromJson(rawProfile)
          : const StudyProfile(),
      timetable: rawTimetable != null
          ? WeeklyTimetable.fromJson(rawTimetable)
          : WeeklyTimetable(),
      alarms: rawAlarms
          .whereType<Map<String, dynamic>>()
          .map(AlarmConfig.fromJson)
          .toList(growable: false),
      alarmOccurrences: rawOccurrences
          .whereType<Map<String, dynamic>>()
          .map(AlarmOccurrenceRecord.fromJson)
          .toList(growable: false),
      wakePreferences: rawWakePrefs != null
          ? WakeSuggestionInput.fromJson(rawWakePrefs)
          : const WakeSuggestionInput(
              classStartMinutes: 420,
              commuteMinutes: 25,
              prepMinutes: 30,
              bufferMinutes: 10,
            ),
      dailyTasks: rawTasks
          .whereType<Map<String, dynamic>>()
          .map(DailyTodoTask.fromJson)
          .toList(growable: false),
      doneScheduleKeys: rawDoneKeys
          .whereType<String>()
          .toList(growable: false),
      cafeSettings: rawCafeSettings != null
          ? CafeGraphicsSettings.fromJson(rawCafeSettings)
          : const CafeGraphicsSettings(),
      cafeEconomy: rawCafeEconomy != null
          ? CafeEconomyState.fromJson(rawCafeEconomy)
          : const CafeEconomyState(),
      learningLedger: rawLearningLedger != null
          ? LearningProgressLedger.fromJson(rawLearningLedger)
          : const LearningProgressLedger(),
      lastSavedIso: json['lastSavedIso'] as String?,
    );
  }
}
