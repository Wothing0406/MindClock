import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/repositories/remote_cafe_npc_gateway.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/data/services/personal_api_client.dart';
import 'package:mindclock_app/domain/models/cafe_npc_models.dart';
import 'package:mindclock_app/domain/models/learning_progress_models.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/cafe_npc_gateway.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/domain/services/study_speech_gateway.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_npc_dialogue_sheet.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/diagnostic_practice_sheet.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';

class _NoopCamera implements CameraCaptureGateway {
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async =>
      const CameraCaptureOutcome(status: CameraCaptureStatus.unavailable);
}

class _RecordingPersonalApiClient extends PersonalApiClient {
  _RecordingPersonalApiClient({
    required this.cannedPostResponse,
  }) : super(
          baseUri: Uri.parse('https://example.invalid'),
          authGateway: DebugFixtureAuthGateway(),
        );

  final Map<String, dynamic> cannedPostResponse;
  String? lastPostPath;
  Map<String, dynamic>? lastPostBody;
  String? lastIdempotencyKey;

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> body,
    required String idempotencyKey,
    Duration? timeout,
  }) async {
    lastPostPath = path;
    lastPostBody = Map<String, dynamic>.from(body);
    lastIdempotencyKey = idempotencyKey;
    return cannedPostResponse;
  }
}

class _FakeCafeWavSpeechGateway implements CafeWavSpeechGateway {
  final StreamController<StudySpeechEvent> _ctrl =
      StreamController<StudySpeechEvent>.broadcast();

  final List<({String id, Uint8List wavBytes})> playWavCalls =
      <({String id, Uint8List wavBytes})>[];
  final List<({String id, String text})> speakCalls =
      <({String id, String text})>[];
  int stopCalls = 0;

  @override
  Stream<StudySpeechEvent> get events => _ctrl.stream;

  @override
  Future<void> playWav({required String id, required Uint8List wavBytes}) async {
    playWavCalls.add((id: id, wavBytes: wavBytes));
  }

  @override
  Future<void> speak({required String id, required String text}) async {
    speakCalls.add((id: id, text: text));
  }

  @override
  Future<void> stop() async {
    stopCalls += 1;
  }

  @override
  void dispose() {
    _ctrl.close();
  }
}

class _StubCafeNpcGateway implements CafeSubjectAskGateway {
  _StubCafeNpcGateway(this.nextResult);

  CafeNpcAskResult nextResult;

  @override
  Future<List<CafeNpcProfile>> listNpcs() async => const <CafeNpcProfile>[];

  @override
  Future<CafeNpcAskResult> askNpc({
    required String npcId,
    required String questionText,
    String? gradeLevel,
    List<CafeNpcTurn> recentTurns = const <CafeNpcTurn>[],
    String? imageBase64,
  }) async =>
      nextResult;

  @override
  Future<CafeNpcAskResult> askNpcWithSubject({
    required String npcId,
    required String questionText,
    String? gradeLevel,
    String? subjectCode,
    List<CafeNpcTurn> recentTurns = const <CafeNpcTurn>[],
    String? imageBase64,
    CafePlayerPersonaContext? playerContext,
  }) async =>
      nextResult;
}

Uint8List _sampleRiffWavBytes() {
  // Minimal valid 44-byte RIFF/WAVE header + 4 bytes PCM16 sample
  final BytesBuilder bb = BytesBuilder()
    ..add(ascii.encode('RIFF'))
    ..add(const <int>[40, 0, 0, 0])
    ..add(ascii.encode('WAVE'))
    ..add(ascii.encode('fmt '))
    ..add(const <int>[16, 0, 0, 0, 1, 0, 1, 0, 0xC0, 0x5D, 0, 0, 0x80, 0xBB, 0, 0, 2, 0, 16, 0])
    ..add(ascii.encode('data'))
    ..add(const <int>[4, 0, 0, 0, 1, 0, 2, 0]);
  return bb.toBytes();
}

const CafeNpcProfile _msVyProfile = CafeNpcProfile(
  npcId: 'ms-vy-anh',
  name: 'Ms. Vy',
  category: 'subject_expert',
  subjectCode: 'TIENG_ANH',
  zone: 'subject_teacher_corner',
  speechRegister: 'Song ngữ Anh–Việt trẻ trung (chị – em)',
  voiceProfile: CafeNpcVoiceProfile(
    provider: 'gemini_voice',
    timbre: 'bilingual_bright_female',
    pitch: 0.1,
    rate: 1.0,
  ),
  signatureChime: 'audio/npc_chimes/chime_ms_vy.wav',
  signatureMotif: 'Light airy wind-chime',
);

Future<({GuestWorkspaceViewModel gvm, PersonalFlowViewModel pvm})>
    _buildViewModels() async {
  final InMemoryKeyValueStore store = InMemoryKeyValueStore();
  final GuestWorkspaceViewModel gvm = GuestWorkspaceViewModel(
    repository: GuestWorkspaceRepository(store: store),
    alarmScheduler: const UnboundAlarmSchedulerService(),
  );
  await gvm.initialize();
  await gvm.saveStudyProfile(
    const StudyProfile(
      alias: 'Minh Anh 12A1',
      gradeLevel: 'Lớp 12',
      selectedSubjectCodes: <String>['TOAN'],
    ),
  );
  final PersonalFlowViewModel pvm = PersonalFlowViewModel(
    authGateway: DebugFixtureAuthGateway(),
    repository: DebugFixturePersonalFlowRepository(),
    cameraGateway: _NoopCamera(),
    draftStore: OfflineTextDraftStore(store: store),
  );
  await pvm.initialize();
  return (gvm: gvm, pvm: pvm);
}

void main() {
  test(
    'T149 M4.1: RemoteCafeNpcGateway sends includeAudio=true and parses audio/vietsubSegments with safe defaults',
    () async {
      final String sampleWavB64 = base64Encode(_sampleRiffWavBytes());
      final _RecordingPersonalApiClient apiClient = _RecordingPersonalApiClient(
        cannedPostResponse: <String, dynamic>{
          'npcId': 'ms-vy-anh',
          'npcName': 'Ms. Vy',
          'subjectCode': 'TIENG_ANH',
          'replyTextVi': 'Gạch chân time marker trước rồi chọn thì quá khứ hoàn thành.',
          'vietsubLines': <String>[
            'Gạch chân time marker trước.',
            'Chọn thì quá khứ hoàn thành.',
          ],
          'followUpHintVi': 'Em xác định vế sau when dùng thì gì?',
          'expression': 'happy',
          'gesture': 'wave_hi',
          'audioWavBase64': sampleWavB64,
          'ttsModel': 'gemini-2.5-flash-preview-tts',
          'ttsVoice': 'Leda',
          'ttsStatus': 'ok',
          'vietsubSegments': <Map<String, dynamic>>[
            <String, dynamic>{
              'index': 0,
              'textVi': 'Gạch chân time marker trước.',
              'startMs': 0,
              'endMs': 1700,
            },
            <String, dynamic>{
              'index': 1,
              'textVi': 'Chọn thì quá khứ hoàn thành.',
              'startMs': 1700,
              'endMs': 3500,
            },
          ],
        },
      );
      final RemoteCafeNpcGateway gateway =
          RemoteCafeNpcGateway(apiClient: apiClient);

      final CafeNpcAskResult parsed = await gateway.askNpcWithSubject(
        npcId: 'ms-vy-anh',
        questionText: 'Khi nào dùng Hardly...when?',
        gradeLevel: 'Lớp 12',
        subjectCode: 'TIENG_ANH',
      );

      expect(apiClient.lastPostPath, '/cafe/npc/ask');
      expect(apiClient.lastPostBody?['includeAudio'], isTrue);
      expect(apiClient.lastPostBody?['npcId'], 'ms-vy-anh');
      expect(apiClient.lastPostBody?['subjectCode'], 'TIENG_ANH');

      expect(parsed.audioWavBase64, sampleWavB64);
      expect(parsed.ttsModel, 'gemini-2.5-flash-preview-tts');
      expect(parsed.ttsVoice, 'Leda');
      expect(parsed.ttsStatus, 'ok');
      expect(parsed.vietsubSegments.length, 2);
      expect(parsed.vietsubSegments[0].startMs, 0);
      expect(parsed.vietsubSegments[1].textVi, 'Chọn thì quá khứ hoàn thành.');

      // Defaults when optional TTS/Vietsub fields are omitted
      final CafeNpcAskResult defaults = CafeNpcAskResult.fromJson(
        const <String, dynamic>{
          'npcId': 'thay-kien-toan',
          'npcName': 'Thầy Kiên',
          'replyTextVi': 'Đặt điều kiện xác định trước.',
        },
      );
      expect(defaults.audioWavBase64, isNull);
      expect(defaults.ttsModel, isNull);
      expect(defaults.ttsVoice, isNull);
      expect(defaults.ttsStatus, 'fallback_text_only');
      expect(defaults.vietsubSegments, isEmpty);
      expect(defaults.vietsubLines, isNotEmpty);
    },
  );

  testWidgets(
    'T149 M4.2: CafeNpcDialogueDialog plays WAV via CafeWavSpeechGateway, shows TTS badge + Vietsub segments, and calls stop() on dispose',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(520, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final Uint8List wavBytes = _sampleRiffWavBytes();
      final _FakeCafeWavSpeechGateway speechGw = _FakeCafeWavSpeechGateway();
      addTearDown(speechGw.dispose);

      final _StubCafeNpcGateway npcGw = _StubCafeNpcGateway(
        CafeNpcAskResult(
          npcId: 'ms-vy-anh',
          npcName: 'Ms. Vy',
          subjectCode: 'TIENG_ANH',
          replyTextVi: 'Em soi time marker trước rồi chốt Hardly had S+V3 when S+V2 nhé.',
          vietsubLines: const <String>[
            'Em soi time marker trước nha.',
            'Chốt Hardly had S+V3 when S+V2.',
          ],
          followUpHintVi: 'Thử chọn mệnh đề sau when xem nào!',
          expression: 'happy',
          gesture: 'wave_hi',
          audioWavBase64: base64Encode(wavBytes),
          ttsModel: 'gemini-2.5-flash-preview-tts',
          ttsVoice: 'Leda',
          ttsStatus: 'ok',
          vietsubSegments: const <VietsubSegment>[
            VietsubSegment(
              index: 0,
              textVi: 'Em soi time marker trước nha.',
              startMs: 0,
              endMs: 1800,
            ),
            VietsubSegment(
              index: 1,
              textVi: 'Chốt Hardly had S+V3 when S+V2.',
              startMs: 1800,
              endMs: 3800,
            ),
          ],
          isFallback: false,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: CafeNpcDialogueDialog(
              npc: _msVyProfile,
              gateway: npcGw,
              speechGateway: speechGw,
              gradeLevel: 'Lớp 12',
              isAuthenticated: true,
              reduceMotion: false,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      await tester.enterText(
        find.byKey(const ValueKey<String>('cafe-npc-question-input')),
        'Dùng Hardly...when như thế nào ạ?',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-npc-send-button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(speechGw.playWavCalls.length, 1);
      expect(speechGw.playWavCalls.first.wavBytes, wavBytes);
      expect(speechGw.speakCalls, isEmpty);

      expect(
        find.byKey(const ValueKey<String>('cafe-npc-tts-badge')),
        findsOneWidget,
      );
      expect(find.textContaining('Đang đọc giọng nói'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('cafe-npc-vietsub-segment-active')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Vietsub 1/2: Em soi time marker trước nha.'),
        findsOneWidget,
      );

      // Advance past second segment startMs (1800ms) -> segment 2/2 becomes active
      await tester.pump(const Duration(milliseconds: 1900));
      expect(
        find.textContaining('Vietsub 2/2: Chốt Hardly had S+V3 when S+V2.'),
        findsOneWidget,
      );

      // Unmount dialog -> dispose() cancels timers and invokes speechGw.stop()
      await tester.pumpWidget(const SizedBox.shrink());
      expect(speechGw.stopCalls, greaterThanOrEqualTo(1));
    },
  );

  testWidgets(
    'T149 M4.2b: CafeNpcDialogueDialog falls back to speak(textVi) when audioWavBase64 is null or exceeds 850KB Binder IPC guard',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(520, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final _FakeCafeWavSpeechGateway speechGw = _FakeCafeWavSpeechGateway();
      addTearDown(speechGw.dispose);

      // Case A: null audioWavBase64 (fallback_text_only)
      final _StubCafeNpcGateway npcGw = _StubCafeNpcGateway(
        const CafeNpcAskResult(
          npcId: 'ms-vy-anh',
          npcName: 'Ms. Vy',
          subjectCode: 'TIENG_ANH',
          replyTextVi: 'Chữ fallback vẫn đọc qua TTS thiết bị bình thường.',
          vietsubLines: <String>['Chữ fallback vẫn đọc qua TTS thiết bị.'],
          followUpHintVi: 'Thử lại nhé.',
          expression: 'happy',
          gesture: 'nod',
          audioWavBase64: null,
          ttsVoice: 'Leda',
          ttsStatus: 'fallback_text_only',
          isFallback: false,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: CafeNpcDialogueDialog(
              npc: _msVyProfile,
              gateway: npcGw,
              speechGateway: speechGw,
              gradeLevel: 'Lớp 12',
              isAuthenticated: true,
              reduceMotion: true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      await tester.enterText(
        find.byKey(const ValueKey<String>('cafe-npc-question-input')),
        'Câu 1 fallback null audio',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-npc-send-button')),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(speechGw.playWavCalls, isEmpty);
      expect(speechGw.speakCalls.length, 1);
      expect(
        speechGw.speakCalls.first.text,
        'Chữ fallback vẫn đọc qua TTS thiết bị bình thường.',
      );

      // Case B: oversized WAV (> 850 * 1024 bytes Binder IPC threshold)
      final Uint8List oversizedBytes = Uint8List(850 * 1024 + 64);
      npcGw.nextResult = CafeNpcAskResult(
        npcId: 'ms-vy-anh',
        npcName: 'Ms. Vy',
        subjectCode: 'TIENG_ANH',
        replyTextVi: 'File âm thanh quá lớn nên tự hạ về đọc chữ an toàn.',
        vietsubLines: const <String>['File âm thanh quá lớn nên đọc chữ.'],
        followUpHintVi: 'Gửi câu ngắn hơn nhé.',
        expression: 'happy',
        gesture: 'nod',
        audioWavBase64: base64Encode(oversizedBytes),
        ttsVoice: 'Leda',
        ttsStatus: 'ok',
        isFallback: false,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('cafe-npc-question-input')),
        'Câu 2 oversized WAV',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-npc-send-button')),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(speechGw.playWavCalls, isEmpty);
      expect(speechGw.speakCalls.length, 2);
      expect(
        speechGw.speakCalls.last.text,
        'File âm thanh quá lớn nên tự hạ về đọc chữ an toàn.',
      );

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'T149 M4.3a: DiagnosticPracticeSheet renders SubjectProfile banner and preserves non-blocking 1st fast tap in default mode',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(460, 980);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ({GuestWorkspaceViewModel gvm, PersonalFlowViewModel pvm}) vms =
          await _buildViewModels();

      DateTime fakeNow = DateTime(2026, 12, 8, 20, 0, 0);
      const SubjectLearningProfile seededProfile = SubjectLearningProfile(
        subjectCode: 'TOAN',
        gradeLevel: 'Lớp 12',
        masteryScore: 62,
        scoreBandEstimate: '7,6-8,4',
        errors: <SubjectErrorEntry>[
          SubjectErrorEntry(
            topicId: 'nguyen_ham_tich_phan',
            topicTitleVi: 'Nguyên hàm & Tích phân',
            misconceptionVi: 'Nhầm dấu khi đổi biến từng phần.',
          ),
          SubjectErrorEntry(
            topicId: 'xac_suat_co_dieu_kien',
            topicTitleVi: 'Xác suất Bayes',
            misconceptionVi: 'Thiếu trường hợp mẫu số toàn phần.',
          ),
        ],
        strengths: <SubjectStrengthEntry>[
          SubjectStrengthEntry(
            topicId: 'khao_sat_ham_so',
            topicTitleVi: 'Khảo sát hàm số',
            accuracyPercent: 90,
            creditedCorrect: 9,
            attempts: 10,
          ),
        ],
        weakTopics: <String>['nguyen_ham_tich_phan', 'xac_suat_co_dieu_kien'],
        strongTopics: <String>['khao_sat_ham_so'],
        recommendedTransitionFocus:
            'Ưu tiên vá Nguyên hàm & Tích phân và giữ vững Khảo sát hàm số.',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: DiagnosticPracticeSheet(
              workspaceViewModel: vms.gvm,
              personalViewModel: vms.pvm,
              initialSubjectCode: 'TOAN',
              initialTimedTransition: false,
              nowProvider: () => fakeNow,
              initialSubjectProfile: seededProfile,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.byKey(const ValueKey<String>('diagnostic-subject-profile-banner')),
        findsOneWidget,
      );
      expect(find.textContaining('Ưu điểm: 1'), findsOneWidget);
      expect(find.textContaining('Lỗi cần vá: 2'), findsOneWidget);

      // Simulate 1st fast tap (< 2500ms) in default mode: MUST NOT block with checkpoint
      fakeNow = fakeNow.add(const Duration(milliseconds: 800));
      final Finder opt0 = find.byKey(const ValueKey<String>('diagnostic-option-0'));
      await tester.ensureVisible(opt0);
      await tester.tap(opt0);
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.byKey(const ValueKey<String>('diagnostic-anti-guessing-checkpoint')),
        findsNothing,
      );
      final bool revealedCard = find
              .byKey(const ValueKey<String>('diagnostic-correct-card'))
              .evaluate()
              .isNotEmpty ||
          find
              .byKey(const ValueKey<String>('diagnostic-error-card'))
              .evaluate()
              .isNotEmpty;
      expect(revealedCard, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'T149 M4.3b: timed_transition mode shows QĐ 764 timer pill, triggers anti-guessing checkpoint (<2500ms), and renders EffectivenessDelta card on completion',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(480, 1020);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ({GuestWorkspaceViewModel gvm, PersonalFlowViewModel pvm}) vms =
          await _buildViewModels();

      DateTime fakeNow = DateTime(2026, 12, 8, 20, 15, 0);

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: DiagnosticPracticeSheet(
              workspaceViewModel: vms.gvm,
              personalViewModel: vms.pvm,
              initialSubjectCode: 'TOAN',
              initialTimedTransition: true,
              nowProvider: () => fakeNow,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      // QĐ 764 timer pill visible (3 questions scaled from TOAN 90p / 22 -> 12p => 12:00)
      expect(
        find.byKey(const ValueKey<String>('practice-exam-timer-pill')),
        findsOneWidget,
      );
      expect(find.textContaining('Còn 12:00'), findsOneWidget);

      // Fast tap (< 2500ms) in timed_transition mode triggers anti-guessing checkpoint
      fakeNow = fakeNow.add(const Duration(milliseconds: 900));
      final Finder opt0 = find.byKey(const ValueKey<String>('diagnostic-option-0'));
      await tester.ensureVisible(opt0);
      await tester.tap(opt0);
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.byKey(const ValueKey<String>('diagnostic-anti-guessing-checkpoint')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('diagnostic-correct-card')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('diagnostic-error-card')),
        findsNothing,
      );

      // Confirm reasoning via quick chip + confirm button
      final Finder chip0 = find.byKey(const ValueKey<String>('anti-guessing-chip-0'));
      await tester.ensureVisible(chip0);
      await tester.tap(chip0);
      await tester.pump(const Duration(milliseconds: 50));

      final Finder confirmBtn =
          find.byKey(const ValueKey<String>('anti-guessing-confirm-btn'));
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.byKey(const ValueKey<String>('diagnostic-anti-guessing-checkpoint')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('diagnostic-next-btn')),
        findsOneWidget,
      );

      // Advance through remaining questions until post-exam review screen appears
      for (int guard = 0; guard < 6; guard++) {
        if (find
            .byKey(const ValueKey<String>('diagnostic-post-exam-review-screen'))
            .evaluate()
            .isNotEmpty) {
          break;
        }
        final Finder nextBtn =
            find.byKey(const ValueKey<String>('diagnostic-next-btn'));
        if (nextBtn.evaluate().isNotEmpty) {
          await tester.ensureVisible(nextBtn);
          await tester.tap(nextBtn);
          await tester.pump(const Duration(milliseconds: 80));
          continue;
        }

        // Answer active question cleanly (> 3000ms elapsed)
        fakeNow = fakeNow.add(const Duration(seconds: 5));
        if (find
            .byKey(const ValueKey<String>('diagnostic-tf-true-0'))
            .evaluate()
            .isNotEmpty) {
          for (int k = 0; k < 4; k++) {
            final Finder tfTrue =
                find.byKey(ValueKey<String>('diagnostic-tf-true-$k'));
            if (tfTrue.evaluate().isNotEmpty) {
              await tester.ensureVisible(tfTrue);
              await tester.tap(tfTrue);
              await tester.pump(const Duration(milliseconds: 30));
            }
          }
          final Finder submitTf =
              find.byKey(const ValueKey<String>('diagnostic-submit-tf-btn'));
          await tester.ensureVisible(submitTf);
          await tester.tap(submitTf);
          await tester.pump(const Duration(milliseconds: 80));
        } else if (find
            .byKey(const ValueKey<String>('diagnostic-short-input'))
            .evaluate()
            .isNotEmpty) {
          final Finder shortInput =
              find.byKey(const ValueKey<String>('diagnostic-short-input'));
          await tester.ensureVisible(shortInput);
          await tester.enterText(shortInput, '12');
          await tester.pump(const Duration(milliseconds: 30));
          final Finder submitShort =
              find.byKey(const ValueKey<String>('diagnostic-submit-short-btn'));
          await tester.ensureVisible(submitShort);
          await tester.tap(submitShort);
          await tester.pump(const Duration(milliseconds: 80));
        } else if (find
            .byKey(const ValueKey<String>('diagnostic-option-0'))
            .evaluate()
            .isNotEmpty) {
          final Finder opt =
              find.byKey(const ValueKey<String>('diagnostic-option-0'));
          await tester.ensureVisible(opt);
          await tester.tap(opt);
          await tester.pump(const Duration(milliseconds: 80));
        }
      }

      expect(
        find.byKey(const ValueKey<String>('diagnostic-post-exam-review-screen')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('diagnostic-effectiveness-delta-card')),
        findsOneWidget,
      );
      expect(
        find.textContaining('MỨC TIẾN BỘ SAU BÀI LÀM'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'T149 M4.4: Online timedExam with stripped solutions records MCQ/TF4/SA raw submissions and hydrates server grade + EffectivenessDelta',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(480, 1020);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ({GuestWorkspaceViewModel gvm, PersonalFlowViewModel pvm}) vms =
          await _buildViewModels();

      DateTime fakeNow = DateTime(2026, 12, 8, 21, 0, 0);
      List<Map<String, dynamic>>? capturedSubmissions;
      int? capturedBlurCount;
      int? capturedTotalElapsedMs;

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: DiagnosticPracticeSheet(
              workspaceViewModel: vms.gvm,
              personalViewModel: vms.pvm,
              initialSubjectCode: 'TOAN',
              initialTimedTransition: true,
              nowProvider: () => fakeNow,
              onlineExamFetcher: ({
                required String subjectCode,
                required String gradeLevel,
                required int playerLevel,
                required List<String> weakTopics,
                required bool timedExam,
              }) async {
                expect(timedExam, isTrue);
                return <String, dynamic>{
                  'examDurationMinutes': 12,
                  'fullExamDurationMinutes': 90,
                  'transitionExamMeta': <String, dynamic>{
                    'adaptiveMode': 'transition',
                    'timedExam': true,
                    'examDurationMinutes': 12,
                    'fullExamDurationMinutes': 90,
                    'questionCount': 3,
                    'targetDifficultyBoost': '+0.5..+1.0',
                    'targetTopicsMix': <String, dynamic>{
                      'weakOrNpcCount': 2,
                      'strongOrCurrentCount': 1,
                    },
                  },
                  'questions': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'questionId': 'gq_2027_toan_mc_1',
                      'subject': 'TOAN',
                      'grade': '12',
                      'topic': 'khao_sat_ham_so',
                      'topicTitleVi': 'Khảo sát hàm số',
                      'examPart': 1,
                      'examPartLabelVi': 'PHẦN I — TRẮC NGHIỆM 4 ĐÁP ÁN',
                      'questionFormat': 'MULTIPLE_CHOICE',
                      'stem': 'Cho hàm số y = x^3 - 3x. Giá trị cực tiểu bằng bao nhiêu?',
                      'options': <String>['2', '-2', '0', '4'],
                    },
                    <String, dynamic>{
                      'questionId': 'gq_2027_toan_tf_2',
                      'subject': 'TOAN',
                      'grade': '12',
                      'topic': 'nguyen_ham_tich_phan',
                      'topicTitleVi': 'Nguyên hàm & Tích phân',
                      'examPart': 2,
                      'examPartLabelVi': 'PHẦN II — ĐÚNG / SAI (4 Ý)',
                      'questionFormat': 'TRUE_FALSE',
                      'stem': 'Xét tính đúng sai của các mệnh đề về tích phân sau:',
                      'statements': <Map<String, dynamic>>[
                        <String, dynamic>{'key': 'a', 'textVi': 'Mệnh đề a'},
                        <String, dynamic>{'key': 'b', 'textVi': 'Mệnh đề b'},
                        <String, dynamic>{'key': 'c', 'textVi': 'Mệnh đề c'},
                        <String, dynamic>{'key': 'd', 'textVi': 'Mệnh đề d'},
                      ],
                    },
                    <String, dynamic>{
                      'questionId': 'gq_2027_toan_sa_3',
                      'subject': 'TOAN',
                      'grade': '12',
                      'topic': 'vecto_khong_gian_oxyz',
                      'topicTitleVi': 'Vectơ & Oxyz',
                      'examPart': 3,
                      'examPartLabelVi': 'PHẦN III — TRẢ LỜI NGẮN',
                      'questionFormat': 'SHORT_ANSWER',
                      'stem': 'Tính khoảng cách từ điểm M(3;4;5) đến mặt phẳng Oxy.',
                      'shortAnswerRule': <String, dynamic>{
                        'maxChars': 4,
                        'roundingRuleVi': 'Điền số nguyên dương.',
                      },
                    },
                  ],
                };
              },
              onlineExamGrader: ({
                required List<Map<String, dynamic>> submissions,
                required int blurCount,
                required int totalElapsedMs,
              }) async {
                capturedSubmissions = submissions;
                capturedBlurCount = blurCount;
                capturedTotalElapsedMs = totalElapsedMs;
                return <String, dynamic>{
                  'totalQuestions': 3,
                  'correctCount': 3,
                  'wrongCount': 0,
                  'totalEarnedPoints': 1.75,
                  'totalMaxPoints': 1.75,
                  'scaledTenPointScore': 10.0,
                  'antiGuessingAudit': <String, dynamic>{
                    'flaggedCount': 0,
                    'flaggedQuestionIds': <String>[],
                    'fastTapRate': 0.0,
                    'blurCount': blurCount,
                    'totalElapsedMs': totalElapsedMs,
                    'trustStatus': 'verified',
                    'noteVi': 'Nhịp làm bài tự nhiên, đủ thời gian đọc và suy luận.',
                  },
                  'effectivenessDelta': <String, dynamic>{
                    'subjectCode': 'TOAN',
                    'preMastery': 50,
                    'postMastery': 68,
                    'masteryDelta': 18,
                    'estimatedScoreBefore': 7.38,
                    'estimatedScoreAfter': 8.23,
                    'scoreBandDelta': 0.85,
                    'resolvedErrors': <String>['Nguyên hàm & Tích phân'],
                    'reinforcedStrengths': <String>['Khảo sát hàm số', 'Vectơ & Oxyz'],
                    'newErrors': <String>[],
                    'nextTransitionFocus': 'Nâng mức vận dụng cao Oxyz.',
                  },
                  'reviews': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'questionId': 'gq_2027_toan_mc_1',
                      'isCorrect': true,
                      'earnedPoints': 0.25,
                      'maxPoints': 0.25,
                      'studentAnswerVi': 'B. -2',
                      'correctAnswerVi': 'B. -2',
                      'whereWentWrongVi': 'Đạt cực tiểu tại x = 1, y_CT = -2.',
                      'stepByStepSolutionVi': <String>['y\' = 3x^2 - 3', 'y\' = 0 => x = ±1'],
                      'keyFormulaVi': 'y\'(x_0) = 0, y\'\'(1) > 0',
                      'howToFixApproachVi': 'Kiểm tra dấu đạo hàm cấp 2.',
                    },
                    <String, dynamic>{
                      'questionId': 'gq_2027_toan_tf_2',
                      'isCorrect': true,
                      'earnedPoints': 1.0,
                      'maxPoints': 1.0,
                      'studentAnswerVi': 'a) Đúng · b) Sai · c) Đúng · d) Sai',
                      'correctAnswerVi': 'a) Đúng · b) Sai · c) Đúng · d) Sai',
                      'whereWentWrongVi': 'Chính xác cả 4/4 mệnh đề.',
                      'stepByStepSolutionVi': <String>['Tính từng mệnh đề theo định nghĩa'],
                      'keyFormulaVi': '∫ f(x)dx = F(b) - F(a)',
                      'howToFixApproachVi': 'Kiểm tra cận tích phân.',
                    },
                    <String, dynamic>{
                      'questionId': 'gq_2027_toan_sa_3',
                      'isCorrect': true,
                      'earnedPoints': 0.5,
                      'maxPoints': 0.5,
                      'studentAnswerVi': '5',
                      'correctAnswerVi': '5',
                      'whereWentWrongVi': 'Chính xác!',
                      'stepByStepSolutionVi': <String>['d(M, Oxy) = |z_M| = 5'],
                      'keyFormulaVi': 'd(M, Oxy) = |z_M|',
                      'howToFixApproachVi': 'Nhớ giá trị tuyệt đối cao độ.',
                    },
                  ],
                };
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      // Verify stripped MCQ question was loaded and no mid-exam grading happens
      expect(find.textContaining('Giá trị cực tiểu'), findsOneWidget);
      fakeNow = fakeNow.add(const Duration(seconds: 4));
      final Finder opt1 = find.byKey(const ValueKey<String>('diagnostic-option-1'));
      await tester.ensureVisible(opt1);
      await tester.tap(opt1);
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(const ValueKey<String>('diagnostic-correct-card')), findsNothing);
      expect(find.byKey(const ValueKey<String>('diagnostic-error-card')), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('diagnostic-awaiting-server-grade-card')),
        findsOneWidget,
      );

      final Finder next1 = find.byKey(const ValueKey<String>('diagnostic-next-btn'));
      await tester.ensureVisible(next1);
      await tester.tap(next1);
      await tester.pump(const Duration(milliseconds: 50));

      // Q2: TRUE_FALSE (Đ - S - Đ - S)
      fakeNow = fakeNow.add(const Duration(seconds: 4));
      for (int i = 0; i < 4; i++) {
        final String keyName =
            (i % 2 == 0) ? 'diagnostic-tf-true-$i' : 'diagnostic-tf-false-$i';
        final Finder chip = find.byKey(ValueKey<String>(keyName));
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pump(const Duration(milliseconds: 20));
      }
      final Finder submitTf =
          find.byKey(const ValueKey<String>('diagnostic-submit-tf-btn'));
      await tester.ensureVisible(submitTf);
      await tester.tap(submitTf);
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.byKey(const ValueKey<String>('diagnostic-awaiting-server-grade-card')),
        findsOneWidget,
      );
      final Finder next2 = find.byKey(const ValueKey<String>('diagnostic-next-btn'));
      await tester.ensureVisible(next2);
      await tester.tap(next2);
      await tester.pump(const Duration(milliseconds: 50));

      // Q3: SHORT_ANSWER ('5')
      fakeNow = fakeNow.add(const Duration(seconds: 4));
      final Finder saInput =
          find.byKey(const ValueKey<String>('diagnostic-short-input'));
      await tester.ensureVisible(saInput);
      await tester.enterText(saInput, '5');
      await tester.pump(const Duration(milliseconds: 20));
      final Finder submitSa =
          find.byKey(const ValueKey<String>('diagnostic-submit-short-btn'));
      await tester.ensureVisible(submitSa);
      await tester.tap(submitSa);
      await tester.pump(const Duration(milliseconds: 50));

      final Finder submitExamBtn =
          find.byKey(const ValueKey<String>('diagnostic-next-btn'));
      await tester.ensureVisible(submitExamBtn);
      await tester.tap(submitExamBtn);
      await tester.pump(const Duration(milliseconds: 100));

      expect(capturedSubmissions, isNotNull);
      expect(capturedSubmissions!.length, 3);
      expect(capturedSubmissions![0]['questionId'], 'gq_2027_toan_mc_1');
      expect(capturedSubmissions![0]['chosenOptionIndex'], 1);
      expect(capturedSubmissions![1]['questionId'], 'gq_2027_toan_tf_2');
      expect(
        capturedSubmissions![1]['trueFalseChoices'],
        <bool>[true, false, true, false],
      );
      expect(capturedSubmissions![2]['questionId'], 'gq_2027_toan_sa_3');
      expect(capturedSubmissions![2]['shortAnswerText'], '5');
      expect(capturedBlurCount, 0);
      expect(capturedTotalElapsedMs, greaterThanOrEqualTo(12000));

      expect(
        find.byKey(const ValueKey<String>('diagnostic-post-exam-review-screen')),
        findsOneWidget,
      );
      expect(find.textContaining('10,0 / 10 điểm quy đổi'), findsOneWidget);
      expect(find.textContaining('Đúng trọn vẹn 3/3 câu'), findsOneWidget);
      expect(
        find.textContaining('Độ vững kiến thức: 50% → 68% (+18%)'),
        findsOneWidget,
      );
      expect(vms.gvm.learningLedger.totalPracticed, 3);
      expect(vms.gvm.learningLedger.totalCorrect, 3);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'T149 M4.5: _pendingFastOptionIndex resets cleanly when waiting >= 2500ms and picking another MCQ option',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(480, 1020);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ({GuestWorkspaceViewModel gvm, PersonalFlowViewModel pvm}) vms =
          await _buildViewModels();

      DateTime fakeNow = DateTime(2026, 12, 8, 21, 30, 0);

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: DiagnosticPracticeSheet(
              workspaceViewModel: vms.gvm,
              personalViewModel: vms.pvm,
              initialSubjectCode: 'TOAN',
              initialTimedTransition: true,
              nowProvider: () => fakeNow,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      // Fast tap (< 2500ms) opens anti-guessing checkpoint
      fakeNow = fakeNow.add(const Duration(milliseconds: 900));
      final Finder opt0 = find.byKey(const ValueKey<String>('diagnostic-option-0'));
      await tester.ensureVisible(opt0);
      await tester.tap(opt0);
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        find.byKey(const ValueKey<String>('diagnostic-anti-guessing-checkpoint')),
        findsOneWidget,
      );

      // Wait >= 2500ms from question shown, then tap a different option without confirming checkpoint
      fakeNow = fakeNow.add(const Duration(milliseconds: 3000));
      final Finder opt1 = find.byKey(const ValueKey<String>('diagnostic-option-1'));
      await tester.ensureVisible(opt1);
      await tester.tap(opt1);
      await tester.pump(const Duration(milliseconds: 80));

      expect(
        find.byKey(const ValueKey<String>('diagnostic-anti-guessing-checkpoint')),
        findsNothing,
      );
      final bool revealedCard = find
              .byKey(const ValueKey<String>('diagnostic-correct-card'))
              .evaluate()
              .isNotEmpty ||
          find
              .byKey(const ValueKey<String>('diagnostic-error-card'))
              .evaluate()
              .isNotEmpty;
      expect(revealedCard, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'T149 M4.6: timed_transition countdown expiry triggers online grade-and-review without extra timedOut key and hydrates reviews + EffectivenessDelta',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(480, 1020);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Verify HTTP payload builder omits forbidden 'timedOut' key (ExamGradeSheetRequest uses extra='forbid')
      final String sheetSource = File(
        'lib/ui/features/guest_shell/views/diagnostic_practice_sheet.dart',
      ).readAsStringSync();
      final RegExp gradeBlock = RegExp(
        r'_submitOnlineGradeAndReviewIfApplicable[\s\S]*?/v1/exams/grade-and-review[\s\S]{0,600}jsonEncode\(<String,\s*dynamic>\{([\s\S]*?)\}\)',
      );
      final Match? match = gradeBlock.firstMatch(sheetSource);
      expect(match, isNotNull);
      final String payloadSnippet = match!.group(1) ?? '';
      expect(payloadSnippet, contains("'submissions': subs"));
      expect(payloadSnippet, contains("'blurCount': _blurCount"));
      expect(payloadSnippet, contains("'totalElapsedMs': totalElapsedMs"));
      expect(payloadSnippet.contains('timedOut'), isFalse);

      final ({GuestWorkspaceViewModel gvm, PersonalFlowViewModel pvm}) vms =
          await _buildViewModels();

      DateTime fakeNow = DateTime(2026, 12, 8, 22, 0, 0);
      int graderCalls = 0;
      List<Map<String, dynamic>>? capturedSubs;
      int? capturedBlur;
      int? capturedElapsed;

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: DiagnosticPracticeSheet(
              workspaceViewModel: vms.gvm,
              personalViewModel: vms.pvm,
              initialSubjectCode: 'TOAN',
              initialTimedTransition: true,
              nowProvider: () => fakeNow,
              onlineExamFetcher: ({
                required String subjectCode,
                required String gradeLevel,
                required int playerLevel,
                required List<String> weakTopics,
                required bool timedExam,
              }) async {
                return <String, dynamic>{
                  'examDurationMinutes': 1,
                  'fullExamDurationMinutes': 90,
                  'transitionExamMeta': <String, dynamic>{
                    'adaptiveMode': 'transition',
                    'timedExam': true,
                    'examDurationMinutes': 1,
                    'fullExamDurationMinutes': 90,
                    'questionCount': 2,
                  },
                  'questions': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'questionId': 'gq_timeout_mc_1',
                      'subject': 'TOAN',
                      'grade': '12',
                      'topic': 'khao_sat_ham_so',
                      'topicTitleVi': 'Khảo sát hàm số',
                      'examPart': 1,
                      'questionFormat': 'MULTIPLE_CHOICE',
                      'stem': 'Tìm cực đại của hàm số y = -x^3 + 3x.',
                      'options': <String>['0', '2', '-2', '4'],
                    },
                    <String, dynamic>{
                      'questionId': 'gq_timeout_tf_2',
                      'subject': 'TOAN',
                      'grade': '12',
                      'topic': 'nguyen_ham_tich_phan',
                      'topicTitleVi': 'Nguyên hàm & Tích phân',
                      'examPart': 2,
                      'questionFormat': 'TRUE_FALSE',
                      'stem': 'Xét tính đúng sai các mệnh đề:',
                      'statements': <Map<String, dynamic>>[
                        <String, dynamic>{'key': 'a', 'textVi': 'Mệnh đề a'},
                        <String, dynamic>{'key': 'b', 'textVi': 'Mệnh đề b'},
                        <String, dynamic>{'key': 'c', 'textVi': 'Mệnh đề c'},
                        <String, dynamic>{'key': 'd', 'textVi': 'Mệnh đề d'},
                      ],
                    },
                  ],
                };
              },
              onlineExamGrader: ({
                required List<Map<String, dynamic>> submissions,
                required int blurCount,
                required int totalElapsedMs,
              }) async {
                graderCalls += 1;
                capturedSubs = submissions;
                capturedBlur = blurCount;
                capturedElapsed = totalElapsedMs;
                return <String, dynamic>{
                  'totalQuestions': 2,
                  'correctCount': 1,
                  'wrongCount': 1,
                  'totalEarnedPoints': 0.25,
                  'totalMaxPoints': 1.25,
                  'scaledTenPointScore': 2.0,
                  'antiGuessingAudit': <String, dynamic>{
                    'flaggedCount': 0,
                    'flaggedQuestionIds': <String>[],
                    'fastTapRate': 0.0,
                    'blurCount': blurCount,
                    'totalElapsedMs': totalElapsedMs,
                    'trustStatus': 'verified',
                    'noteVi': 'Nhịp làm bài tự nhiên trước khi hết giờ.',
                  },
                  'effectivenessDelta': <String, dynamic>{
                    'subjectCode': 'TOAN',
                    'preMastery': 50,
                    'postMastery': 56,
                    'masteryDelta': 6,
                    'estimatedScoreBefore': 7.38,
                    'estimatedScoreAfter': 7.66,
                    'scoreBandDelta': 0.28,
                    'resolvedErrors': <String>[],
                    'reinforcedStrengths': <String>['Khảo sát hàm số'],
                    'newErrors': <String>['Nguyên hàm & Tích phân'],
                    'nextTransitionFocus': 'Tiếp tục ôn Nguyên hàm & Tích phân.',
                  },
                  'reviews': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'questionId': 'gq_timeout_mc_1',
                      'isCorrect': true,
                      'earnedPoints': 0.25,
                      'maxPoints': 0.25,
                      'studentAnswerVi': 'B. 2',
                      'correctAnswerVi': 'B. 2',
                      'whereWentWrongVi': 'Chính xác tại x = 1, y_CĐ = 2.',
                      'stepByStepSolutionVi': <String>['y\' = -3x^2 + 3 = 0 => x = 1'],
                      'keyFormulaVi': 'y\'(1) = 0, y\'\'(1) < 0',
                      'howToFixApproachVi': 'Kiểm tra dấu đạo hàm.',
                    },
                    <String, dynamic>{
                      'questionId': 'gq_timeout_tf_2',
                      'isCorrect': false,
                      'earnedPoints': 0.0,
                      'maxPoints': 1.0,
                      'studentAnswerVi': '(Chưa trả lời)',
                      'correctAnswerVi': 'a) Đúng · b) Sai · c) Đúng · d) Sai',
                      'whereWentWrongVi': 'Hết giờ trước khi hoàn thành Phần II.',
                      'stepByStepSolutionVi': <String>['Kiểm tra từng mệnh đề a-d'],
                      'keyFormulaVi': '∫ f(x)dx = F(b) - F(a)',
                      'howToFixApproachVi': 'Phân bổ lại tốc độ làm Phần I.',
                    },
                  ],
                };
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      // Answer Q1 cleanly, then let the 1-minute countdown expire
      fakeNow = fakeNow.add(const Duration(seconds: 4));
      final Finder opt1 = find.byKey(const ValueKey<String>('diagnostic-option-1'));
      await tester.ensureVisible(opt1);
      await tester.tap(opt1);
      await tester.pump(const Duration(milliseconds: 50));

      fakeNow = fakeNow.add(const Duration(seconds: 60));
      await tester.pump(const Duration(seconds: 60));
      await tester.pump(const Duration(milliseconds: 80));

      expect(graderCalls, 1);
      expect(capturedSubs, isNotNull);
      expect(capturedSubs!.length, 2);
      expect(capturedSubs![0]['questionId'], 'gq_timeout_mc_1');
      expect(capturedSubs![0]['chosenOptionIndex'], 1);
      expect(capturedSubs![1]['questionId'], 'gq_timeout_tf_2');
      expect(capturedBlur, 0);
      expect(capturedElapsed, greaterThanOrEqualTo(60000));

      expect(
        find.byKey(const ValueKey<String>('diagnostic-post-exam-review-screen')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('diagnostic-effectiveness-delta-card')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Độ vững kiến thức: 50% → 56% (+6%)'),
        findsOneWidget,
      );
      expect(find.textContaining('2,0 / 10 điểm quy đổi'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
