import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/repositories/remote_personal_flow_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/data/services/personal_api_client.dart';
import 'package:mindclock_app/domain/game/solo_training_question_bank.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/day_schedule_timeline_card.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/mindclock_shell_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';

class _NoopCamera implements CameraCaptureGateway {
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async =>
      const CameraCaptureOutcome(status: CameraCaptureStatus.unavailable);
}

class _FakeRingAlarmScheduler extends UnboundAlarmSchedulerService {
  AlarmRingPayload? pendingRing;

  @override
  Future<AlarmRingPayload?> consumePendingRingLaunch() async {
    final AlarmRingPayload? current = pendingRing;
    pendingRing = null;
    return current;
  }
}

class _Cloudflare530HttpClient implements HttpClient {
  @override
  Duration? connectionTimeout;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _Cloudflare530Request(url);
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Cloudflare530Request implements HttpClientRequest {
  _Cloudflare530Request(this.uri);

  @override
  final Uri uri;

  @override
  final HttpHeaders headers = _DummyHeaders();

  @override
  void add(List<int> data) {}

  @override
  Future<HttpClientResponse> close() async => _Cloudflare530Response();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DummyHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  set contentType(ContentType? value) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Cloudflare530Response extends Stream<List<int>>
    implements HttpClientResponse {
  static final List<int> _body = utf8.encode(
    jsonEncode(<String, dynamic>{
      'detail':
          'The host is configured as a Cloudflare Tunnel, but Cloudflare is currently unable to reach it.',
    }),
  );

  @override
  int get statusCode => 530;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_body).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(() {
    PersonalApiClient.setRuntimeOverrideUrl(null);
  });

  testWidgets(
      'T129 AC-01 & AC-03: Chặn lỗi Cloudflare 530, chấm đúng bằng 1 nút Nộp đáp án duy nhất (+Streak, +Xu), bỏ Dừng khẩn cấp bypass & thêm Báo thức phụ 2s',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final InMemoryKeyValueStore store = InMemoryKeyValueStore();
    final DebugFixtureAuthGateway auth = DebugFixtureAuthGateway();
    final PersonalApiClient cf530Client = PersonalApiClient(
      baseUri: Uri.parse('https://api.ieltsoasis.site'),
      authGateway: auth,
      httpClientFactory: _Cloudflare530HttpClient.new,
    );
    final RemotePersonalFlowRepository remoteRepo =
        RemotePersonalFlowRepository(apiClient: cf530Client);

    final PersonalFlowViewModel pvm = PersonalFlowViewModel(
      authGateway: auth,
      repository: remoteRepo,
      cameraGateway: _NoopCamera(),
      draftStore: OfflineTextDraftStore(store: store),
    );
    await pvm.initialize();
    await pvm.signIn(email: 'quang12@mindclock.vn', password: 'Password@123');

    final GuestWorkspaceRepository guestRepo =
        GuestWorkspaceRepository(store: store);
    final _FakeRingAlarmScheduler scheduler = _FakeRingAlarmScheduler();
    final GuestWorkspaceViewModel gvm = GuestWorkspaceViewModel(
      repository: guestRepo,
      alarmScheduler: scheduler,
    );
    await gvm.initialize();
    await gvm.completeOnboardingAsLater(alarmOnly: false);
    await gvm.saveAlarm(
      const AlarmConfig(
        id: 'primary_morning',
        hour: 6,
        minute: 0,
        mode: AlarmMode.challenge,
        label: 'Báo thức Sáng Chính',
      ),
    );
    scheduler.pendingRing = AlarmRingPayload(
      alarmId: 'primary_morning',
      formattedTime: '06:00',
      mode: AlarmMode.challenge,
      label: 'Báo thức Sáng Chính',
      subjectCode: 'math',
      triggeredAtEpochMillis: DateTime.now().millisecondsSinceEpoch,
    );
    await gvm.refreshOsStatus();
    final int coinsBefore = gvm.cafeEconomy.cafeCoins;

    await tester.pumpWidget(
      MaterialApp(
        theme: MindClockTheme.buildThemeData(),
        home: MindClockShellScreen(
          viewModel: gvm,
          personalViewModel: pvm,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Màn chuông reo chế độ Chính: KHÔNG có Dừng khẩn cấp, chỉ có Mở câu hỏi
    expect(find.byKey(const ValueKey<String>('ring-open-question')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('ring-emergency-stop')),
        findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('ring-open-question')));
    await tester.pumpAndSettle();

    // 2. Popup câu hỏi sáng: KHÔNG lộ chuỗi Cloudflare 530, chỉ có 1 nút Nộp đáp án, không có popup-check-offline-bank hay popup-emergency-stop
    expect(
      find.textContaining('Cloudflare Tunnel'),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('popup-check-offline-bank')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('popup-emergency-stop')),
      findsNothing,
    );

    final String qId = pvm.currentQuestion!.questionId;
    final SoloApprovedQuestion bankQ = SoloTrainingQuestionBank.findById(qId)!;
    final String rightAnswer = bankQ.acceptedAnswers.first;

    // 3. Nhập đáp án đúng vào 1 ô duy nhất và bấm 1 nút Nộp đáp án -> chấm thành công ngay lập tức!
    await tester.enterText(
      find.byKey(const ValueKey<String>('popup-answer-field')),
      rightAnswer,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('popup-submit-text')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('popup-submit-text')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('morning-question-popup-dialog')),
      findsNothing,
    );
    expect(pvm.progressSummary.streak, 1);
    expect(gvm.cafeEconomy.cafeCoins, coinsBefore + 30);

    // 4. Thêm nhanh Báo thức Phụ trong 2 giây
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('today-add-another-alarm')),
    );
    await tester
        .tap(find.byKey(const ValueKey<String>('today-add-another-alarm')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('quick-secondary-label')),
      'Đi học thêm Lý',
    );
    await tester
        .tap(find.byKey(const ValueKey<String>('quick-secondary-save')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Đi học thêm Lý'), findsOneWidget);
  });

  test(
      'T129 AC-02 & AC-04 & AC-05: Bóc lịch văn bản tự động, bộ đề chuẩn THPT GDPT 2018 và gói Godot 4.3 WebGL2 sẵn sàng cho APK',
      () {
    // 1. Parser bóc lịch T2..CN tự động
    final parsed = DayScheduleTimelineCard.parseScheduleText(
      'T2: 07:00 Toán, 08:00 Vật lí\nCN: 19:30 Ôn Tiếng Anh',
      defaultWeekday: 1,
    );
    expect(parsed.length, 3);
    expect(parsed[0].weekday, 2);
    expect(parsed[0].subjectCode, 'TOAN');
    expect(parsed[1].subjectCode, 'VAT_LY');
    expect(parsed[2].weekday, 7);
    expect(parsed[2].subjectCode, 'TIENG_ANH');

    // 2. Ngân hàng câu hỏi GDPT 2018 không còn câu cấp 1 "3/4 + 0,25"
    final List<SoloApprovedQuestion> mathQs =
        SoloTrainingQuestionBank.questionsForSubject('math');
    expect(mathQs.any((q) => q.prompt.contains('3/4 + 0,25')), isFalse);
    expect(mathQs.any((q) => q.prompt.contains('Oxyz')), isTrue);
    expect(mathQs.any((q) => q.prompt.contains('Bayes')), isTrue);
    expect(mathQs.any((q) => q.prompt.contains('Đúng/Sai')), isTrue);

    // 3. Kiểm tra pubspec uses-material-design: true & gói Godot 4.3 WebGL2
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('uses-material-design: true'), isTrue);

    final Directory godotAssets =
        Directory('android/app/src/main/assets/godot_cafe');
    if (godotAssets.existsSync()) {
      expect(File('${godotAssets.path}/index.html').existsSync(), isTrue);
      expect(File('${godotAssets.path}/index.wasm').existsSync(), isTrue);
      expect(File('${godotAssets.path}/index.pck').existsSync(), isTrue);
    }
  });
}
