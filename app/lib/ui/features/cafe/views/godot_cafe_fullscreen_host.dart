import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/personal_api_client.dart';
import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/exam_matrix_models.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/models/study_focus_models.dart';
import '../../guest_shell/view_models/guest_workspace_view_model.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../../study_focus/view_models/study_focus_view_model.dart';
import '../cafe_palette.dart';

class GodotCafeFullscreenHost extends StatefulWidget {
  const GodotCafeFullscreenHost({
    super.key,
    required this.cafeSettings,
    this.workspaceViewModel,
    this.personalViewModel,
    this.studyViewModel,
    this.gradeLevel,
    this.initialSubjectCode,
    this.onUpdateCafeSettings,
    this.onToggleLandscape,
    this.isLandscapeFullscreen = false,
  });

  final CafeGraphicsSettings cafeSettings;
  final GuestWorkspaceViewModel? workspaceViewModel;
  final PersonalFlowViewModel? personalViewModel;
  final StudyFocusViewModel? studyViewModel;
  final String? gradeLevel;
  final String? initialSubjectCode;
  final ValueChanged<CafeGraphicsSettings>? onUpdateCafeSettings;
  final VoidCallback? onToggleLandscape;
  final bool isLandscapeFullscreen;

  static bool get shouldUseNativeGodotView =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      !Platform.environment.containsKey('FLUTTER_TEST');

  @override
  State<GodotCafeFullscreenHost> createState() =>
      _GodotCafeFullscreenHostState();
}

class _GodotCafeFullscreenHostState extends State<GodotCafeFullscreenHost> {
  static const MethodChannel _micPermChannel =
      MethodChannel('com.mindclock.app/mic_permission');
  static const MethodChannel _speechChannel =
      MethodChannel('mindclock/study_speech');
  static const int maxBinderWavBytes = 850 * 1024;

  MethodChannel? _bridgeChannel;
  bool _micPermissionGranted = false;
  bool _micActive = false;
  String _selectedChannelId = 'channel_01';
  String _recognizedSpeechVi = '';
  ExamMatrixItem? _activeMatrix;
  bool _fetchedMatrixOnce = false;

  @override
  void initState() {
    super.initState();
    widget.workspaceViewModel?.addListener(_pushLatestStateToGodot);
    widget.personalViewModel?.addListener(_pushLatestStateToGodot);
    widget.studyViewModel?.addListener(_pushLatestStateToGodot);
    unawaited(_loadActiveMatrixForGodot());
  }

  Future<void> _loadActiveMatrixForGodot() async {
    if (_fetchedMatrixOnce) return;
    final PersonalApiClient? client = widget.personalViewModel?.apiClient;
    final String token = widget.personalViewModel?.authSession.idToken ?? '';
    if (client == null || token.isEmpty) return;
    _fetchedMatrixOnce = true;
    ExamMatrixItem? pickFrom(Map<String, dynamic> res) {
      final Map<String, dynamic> data =
          res['data'] is Map<String, dynamic> ? res['data'] as Map<String, dynamic> : res;
      final List<dynamic> rawItems =
          data['items'] is List<dynamic> ? data['items'] as List<dynamic> : const <dynamic>[];
      final List<ExamMatrixItem> actives = rawItems
          .whereType<Map<String, dynamic>>()
          .map(ExamMatrixItem.fromJson)
          .where((ExamMatrixItem m) => m.status == 'active' && m.cells.isNotEmpty)
          .toList(growable: false);
      if (actives.isEmpty) return null;
      final String targetSubj = (widget.initialSubjectCode ?? '').trim().toUpperCase();
      if (targetSubj.isNotEmpty) {
        for (final ExamMatrixItem item in actives) {
          if (item.subjectCode.trim().toUpperCase() == targetSubj) {
            return item;
          }
        }
      }
      return actives.first;
    }

    try {
      final ExamMatrixItem? p = pickFrom(
        await client.getJson('/matrices/vault', queryParameters: const <String, String>{'scope': 'personal'}),
      );
      if (p != null) {
        if (mounted) _activeMatrix = p;
        _pushLatestStateToGodot();
        return;
      }
      final ExamMatrixItem? g = pickFrom(
        await client.getJson('/matrices/vault', queryParameters: const <String, String>{'scope': 'group'}),
      );
      if (mounted && g != null) {
        _activeMatrix = g;
        _pushLatestStateToGodot();
      }
    } catch (_) {
      // Offline-safe: ignore silently so Godot Cafe still works normally.
    }
  }

  @override
  void didUpdateWidget(covariant GodotCafeFullscreenHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workspaceViewModel != widget.workspaceViewModel) {
      oldWidget.workspaceViewModel?.removeListener(_pushLatestStateToGodot);
      widget.workspaceViewModel?.addListener(_pushLatestStateToGodot);
    }
    if (oldWidget.personalViewModel != widget.personalViewModel) {
      oldWidget.personalViewModel?.removeListener(_pushLatestStateToGodot);
      widget.personalViewModel?.addListener(_pushLatestStateToGodot);
    }
    if (oldWidget.studyViewModel != widget.studyViewModel) {
      oldWidget.studyViewModel?.removeListener(_pushLatestStateToGodot);
      widget.studyViewModel?.addListener(_pushLatestStateToGodot);
    }
    _pushLatestStateToGodot();
  }

  @override
  void dispose() {
    widget.workspaceViewModel?.removeListener(_pushLatestStateToGodot);
    widget.personalViewModel?.removeListener(_pushLatestStateToGodot);
    widget.studyViewModel?.removeListener(_pushLatestStateToGodot);
    _bridgeChannel?.setMethodCallHandler(null);
    super.dispose();
  }

  Map<String, dynamic> _buildHostStatePayload() {
    final GuestWorkspaceViewModel? wvm = widget.workspaceViewModel;
    final PersonalFlowViewModel? pvm = widget.personalViewModel;
    final StudyFocusViewModel? svm = widget.studyViewModel;
    final StudyFocusSessionSnapshot? activeSnap = svm?.activeSnapshot;
    final int liveStreak = (pvm != null && pvm.progressSummary.streak > 0)
        ? pvm.progressSummary.streak
        : (wvm?.hasCompletedAlarmToday == true ? 1 : 0);
    final String resolvedSubject = (() {
      final String hint = (widget.initialSubjectCode ?? '').trim().toUpperCase();
      if (hint.isNotEmpty && hint != 'AUTO') return hint;
      final List<String> selected =
          wvm?.profile.selectedSubjectCodes ?? const <String>[];
      if (selected.isNotEmpty) return selected.first.trim().toUpperCase();
      return 'TOAN';
    })();
    return <String, dynamic>{
      'heroId': widget.cafeSettings.cafeCharacterId,
      'userId': pvm?.authSession.uid ?? '',
      'alias': (wvm?.profile.alias.isNotEmpty ?? false)
          ? wvm!.profile.alias
          : 'Học sinh',
      'gradeLevel': widget.gradeLevel ?? wvm?.profile.gradeLevel ?? 'Lớp 12',
      'subjectCode': resolvedSubject,
      'initialZone': 'solo-study-room',
      'autoEnterCafe': true,
      'coins': wvm?.cafeEconomy.cafeCoins ?? 30,
      'stars': wvm?.cafeEconomy.stars ?? 0,
      'breakTickets': wvm?.cafeEconomy.breakTickets ?? 0,
      'streakShields': wvm?.cafeEconomy.streakShields ?? 0,
      'ownedDecorIds': wvm?.cafeEconomy.ownedDecorIds ?? const <String>[],
      'equippedDecorIds':
          wvm?.cafeEconomy.equippedDecorIds ?? const <String>[],
      'streak': liveStreak,
      'todayFocusMinutes': wvm?.learningLedger.focusMinutes ?? 0,
      'totalPracticedCount': wvm?.learningLedger.totalPracticed ?? 0,
      'audioMuted': widget.cafeSettings.audioMuted,
      'bgmVolume': widget.cafeSettings.bgmVolume,
      'sfxVolume': widget.cafeSettings.sfxVolume,
      'voiceVolume': widget.cafeSettings.voiceVolume,
      'reduceMotion': widget.cafeSettings.reduceMotion,
      'channelId': _selectedChannelId,
      'micPermissionGranted': _micPermissionGranted,
      'micActive': _micActive,
      if (_recognizedSpeechVi.isNotEmpty)
        'recognizedQuestionVi': _recognizedSpeechVi,
      'apiBaseUrl': PersonalApiClient.effectiveBaseUrlString,
      'authToken': pvm?.authSession.idToken ?? '',
      'activeBurnSeconds': activeSnap != null ? svm!.displayClockSeconds : 0,
      'activeBurnRunning': activeSnap?.status.isOngoing ?? false,
      'activeBurnCompleted':
          activeSnap?.status == StudyFocusStatus.completed,
      if (_activeMatrix != null) ..._activeMatrix!.toGodotHostFragment(),
    };
  }

  void _pushLatestStateToGodot() {
    final MethodChannel? ch = _bridgeChannel;
    if (ch == null) return;
    unawaited(ch.invokeMethod<void>('syncState', _buildHostStatePayload()));
  }

  void _onPlatformViewCreated(int viewId) {
    final MethodChannel ch = MethodChannel(
      'com.mindclock.app/godot_cafe_bridge_$viewId',
    );
    _bridgeChannel = ch;
    ch.setMethodCallHandler(_handleGodotCall);
    _pushLatestStateToGodot();
  }

  Future<dynamic> _handleGodotCall(MethodCall call) async {
    if (call.method != 'onGodotEvent') return null;
    final String rawJson = (call.arguments ?? '').toString();
    if (rawJson.isEmpty) return null;
    Map<String, dynamic> decoded;
    try {
      final Object? obj = jsonDecode(rawJson);
      if (obj is! Map<String, dynamic>) return null;
      decoded = obj;
    } catch (_) {
      return null;
    }
    final String event = (decoded['event'] ?? '').toString();
    final Map<String, dynamic> data = decoded['data'] is Map<String, dynamic>
        ? decoded['data'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final GuestWorkspaceViewModel? wvm = widget.workspaceViewModel;
    final StudyFocusViewModel? svm = widget.studyViewModel;

    switch (event) {
      case 'godotReady':
        _pushLatestStateToGodot();
      case 'heroSelected':
        final String hid = (data['heroId'] ?? '').toString().trim();
        if (hid.isNotEmpty && widget.onUpdateCafeSettings != null) {
          widget.onUpdateCafeSettings!(
            widget.cafeSettings.copyWith(cafeCharacterId: hid),
          );
        }
      case 'cafeAudioToggled':
        if (widget.onUpdateCafeSettings != null) {
          final bool muted = data['audioMuted'] == true;
          widget.onUpdateCafeSettings!(
            widget.cafeSettings.copyWith(audioMuted: muted),
          );
        }
      case 'burnClockStart':
        if (svm != null) {
          final int mins = ((data['durationMinutes'] as num?)?.toInt() ?? 25)
              .clamp(5, 120);
          final String subj = (data['subjectCode'] ?? 'TOAN').toString();
          final String goal =
              (data['taskTitle'] ?? 'Tập trung tại Game Cafe').toString();
          svm.setDurationMinutes(mins);
          svm.setDraftSubjectCode(subj);
          svm.setCustomTaskTitle(goal);
          await svm.startSession();
        }
      case 'burnClockToggle':
        if (svm != null) {
          final StudyFocusSessionSnapshot? snap = svm.activeSnapshot;
          if (snap != null) {
            if (snap.status == StudyFocusStatus.running) {
              await svm.pauseSession();
            } else if (snap.status == StudyFocusStatus.paused) {
              await svm.resumeSession();
            }
          }
        }
      case 'burnClockClaim':
        final int mins = (data.containsKey('awardedMinutes')
                ? (data['awardedMinutes'] as num?)?.toInt() ?? 0
                : ((data['durationMinutes'] as num?)?.toInt() ?? 25))
            .clamp(0, 120);
        final int rewardCoins =
            ((data['rewardCoins'] as num?)?.toInt() ?? mins).clamp(0, 200);
        if (mins > 0) {
          await wvm?.addMindClockFocusMinutes(mins);
        }
        if (rewardCoins > 0) {
          await wvm?.recordPactOutcome(
            mode: CafePactMode.deep60,
            rewardCoins: rewardCoins,
            reasonVi: 'Chốt ca ${mins}p tại Quán Cafe',
            nextEmotion: CafeCharacterEmotion.proud,
          );
        }
        if (svm != null) {
          final StudyFocusSessionSnapshot? snap = svm.activeSnapshot;
          final String sid = snap?.sessionId ??
              'godot_${DateTime.now().millisecondsSinceEpoch}';
          if (snap != null && snap.status.isOngoing) {
            await svm.finishSession(early: mins == 0);
          }
          if (mins > 0) {
            await wvm?.recordStudyRoomCheckin(
              sessionId: sid,
              durationMinutes: mins,
            );
          }
          await svm.discardActiveSession();
        }
      case 'learningAttempt':
        if (wvm != null) {
          await wvm.recordLearningQuestionOutcome(
            questionId: (data['questionId'] ?? 'godot_q').toString(),
            subjectCode: (data['subjectCode'] ?? 'TOAN').toString(),
            gradeBand: (data['gradeBand'] ?? 'Lớp 12').toString(),
            topicId: (data['topicId'] ?? 'cafe_topic').toString(),
            topicTitleVi:
                (data['topicTitleVi'] ?? 'Chuyên đề rèn luyện').toString(),
            prompt: (data['prompt'] ?? '').toString(),
            isCorrect: data['isCorrect'] == true,
            studentAnswerText: (data['studentAnswerText'] ?? '').toString(),
            correctAnswerText: (data['correctAnswerText'] ?? '').toString(),
            detectedMisconceptionVi:
                (data['detectedMisconceptionVi'] ?? '').toString(),
            stepByStepFixVi: (data['stepByStepFixVi'] ?? '').toString(),
          );
        }
      case 'orderDrink':
        final int cost = (data['cost'] as num?)?.toInt() ?? 0;
        final String itemName =
            (data['itemName'] ?? 'Món Quán Cafe').toString();
        if (cost > 0 && wvm != null) {
          await wvm.spendCafeCoins(
            cost: cost,
            reasonVi: 'Gọi món Quán Cafe: $itemName',
            category: 'cafe_menu_order',
          );
          await widget.personalViewModel?.buyRemoteCafeItemIfSignedIn(
            itemNameVi: itemName,
            cost: cost,
          );
          _pushLatestStateToGodot();
        }
      case 'spendCafeCoins':
        final int cost = (data['cost'] as num?)?.toInt() ?? 0;
        final String reason =
            (data['reasonVi'] ?? 'Phí nhắc nghỉ giải lao').toString();
        if (cost > 0 && wvm != null) {
          await wvm.spendCafeCoins(
            cost: cost,
            reasonVi: reason,
            category: 'bribe',
          );
        }
      case 'buyStreakShield':
        if (wvm != null) {
          final String? err = await wvm.buyStreakShieldWithCoins();
          if (err == null) {
            final Map<String, dynamic>? rw = await widget
                .personalViewModel
                ?.buyRemoteStreakShieldIfSignedIn();
            if (rw != null && mounted) {
              await wvm.applyRemoteWalletSnapshot(rw);
            }
          }
          _pushLatestStateToGodot();
        }
      case 'buyOrToggleDecor':
        final String did = (data['decorId'] ?? '').toString().trim();
        final String dname = (data['itemName'] ?? 'Decor Phòng Solo').toString();
        final int dcost = (data['cost'] as num?)?.toInt() ?? 20;
        if (did.isNotEmpty && wvm != null) {
          final bool wasOwned =
              wvm.cafeEconomy.ownedDecorIds.contains(did);
          final String? err = await wvm.buyOrToggleDecorWithCoins(
            decorId: did,
            itemNameVi: dname,
            cost: dcost,
          );
          if (err == null && !wasOwned) {
            await widget.personalViewModel?.buyRemoteCafeItemIfSignedIn(
              itemNameVi: 'Decor: $dname',
              cost: dcost,
            );
          }
          _pushLatestStateToGodot();
        }
      case 'bossVictory':
        final int stage = (data['stageCleared'] as num?)?.toInt() ?? 1;
        await wvm?.recordStudyRoomCheckin(
          sessionId:
              'godot_boss_${stage}_${DateTime.now().millisecondsSinceEpoch}',
          durationMinutes: 15,
        );
      case 'channelSelected':
        final String cid = (data['channelId'] ?? '').toString().trim();
        if (cid.isNotEmpty) {
          _selectedChannelId = cid;
          _pushLatestStateToGodot();
        }
      case 'copyRoomCode':
        final String roomCode = (data['roomCode'] ?? '').toString().trim();
        if (roomCode.isNotEmpty) {
          await Clipboard.setData(ClipboardData(text: roomCode));
        }
      case 'clearCafeRoomCache':
        try {
          await _bridgeChannel?.invokeMethod<void>('clearRoomCache');
        } catch (_) {}
        final String cid =
            (data['channelId'] ?? _selectedChannelId).toString().trim();
        final String token = widget.personalViewModel?.authSession.idToken ?? '';
        if (cid.isNotEmpty && token.isNotEmpty) {
          final HttpClient client = HttpClient()
            ..connectionTimeout = const Duration(seconds: 4);
          try {
            final Uri uri = Uri.parse(
              '${PersonalApiClient.effectiveBaseUrlString}/v1/cafe/rooms/${Uri.encodeComponent(cid)}/clear-cache',
            );
            final HttpClientRequest req = await client.postUrl(uri);
            req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
            final HttpClientResponse res = await req.close();
            await res.drain<void>();
          } catch (_) {
          } finally {
            client.close(force: true);
          }
        }
        _pushLatestStateToGodot();
      case 'requestMicPermission':
        try {
          final bool granted =
              (await _micPermChannel.invokeMethod<bool>('requestRecordAudio')) ??
                  false;
          _micPermissionGranted = granted;
          _micActive = granted;
        } catch (_) {
          _micPermissionGranted = false;
          _micActive = false;
        }
        _pushLatestStateToGodot();
      case 'toggleMicState':
        final bool wantActive = data['active'] == true;
        if (!wantActive) {
          _micActive = false;
          _pushLatestStateToGodot();
        } else if (_micPermissionGranted) {
          _micActive = true;
          _pushLatestStateToGodot();
        } else {
          try {
            final bool granted = (await _micPermChannel
                    .invokeMethod<bool>('requestRecordAudio')) ??
                false;
            _micPermissionGranted = granted;
            _micActive = granted;
          } catch (_) {
            _micPermissionGranted = false;
            _micActive = false;
          }
          _pushLatestStateToGodot();
        }
      case 'npcSpeakVi':
        final String textVi = (data['textVi'] ?? '').toString().trim();
        final String wavB64 = (data['audioWavBase64'] ?? '').toString().trim();
        final String uttId = 'npc_${DateTime.now().millisecondsSinceEpoch}';
        Uint8List? wavBytes;
        if (wavB64.isNotEmpty) {
          try {
            final Uint8List decodedBytes = base64Decode(wavB64);
            if (decodedBytes.isNotEmpty &&
                decodedBytes.lengthInBytes <= maxBinderWavBytes) {
              wavBytes = decodedBytes;
            }
          } catch (_) {
            wavBytes = null;
          }
        }
        if (wavBytes != null) {
          try {
            await _speechChannel.invokeMethod<void>('playWav', <String, dynamic>{
              'bridgeVersion': 1,
              'id': uttId,
              'wav': wavBytes,
            });
            break;
          } catch (_) {}
        }
        if (textVi.isNotEmpty) {
          try {
            await _speechChannel.invokeMethod<void>('speak', <String, dynamic>{
              'bridgeVersion': 1,
              'id': uttId,
              'text': textVi,
            });
          } catch (_) {}
        }
      case 'npcStopSpeak':
      case 'stopNpcVoice':
        try {
          await _speechChannel.invokeMethod<void>('stop', <String, dynamic>{
            'bridgeVersion': 1,
          });
        } catch (_) {}
      case 'npcVoiceRecognize':
        try {
          final String? spoken = await _speechChannel
              .invokeMethod<String>('recognizeQuestion', <String, dynamic>{
            'bridgeVersion': 1,
          });
          if (spoken != null && spoken.trim().isNotEmpty) {
            _recognizedSpeechVi = spoken.trim();
            _pushLatestStateToGodot();
            _recognizedSpeechVi = '';
          }
        } catch (_) {}
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: const ValueKey<String>('godot-cafe-fullscreen-host'),
      fit: StackFit.expand,
      children: <Widget>[
        AndroidView(
          viewType: 'com.mindclock.app/godot_cafe_view',
          creationParams: _buildHostStatePayload(),
          creationParamsCodec: const StandardMessageCodec(),
          gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{
            Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
          },
          onPlatformViewCreated: _onPlatformViewCreated,
        ),
        if (widget.onToggleLandscape != null)
          Positioned(
            top: 8,
            right: 10,
            child: Material(
              color: CafeStudyPalette.hudSurfaceTranslucent,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                key: const ValueKey<String>('godot-toggle-landscape-btn'),
                borderRadius: BorderRadius.circular(20),
                onTap: widget.onToggleLandscape,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.screen_rotation_rounded,
                        size: 16,
                        color: CafeStudyPalette.sunriseGold,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.isLandscapeFullscreen ? 'Thu gọn' : 'Xoay ngang',
                        style: const TextStyle(
                          color: CafeStudyPalette.hudText,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
