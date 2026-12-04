import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/services/firebase_auth_gateway.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/models/auth_session.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/domain/services/real_email_validator.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/auth_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';
import 'package:mindclock_app/ui/features/personal_flow/views/account_auth_card.dart';

class _DirectHttpOverrides extends HttpOverrides {}

class _NoopCameraGateway implements CameraCaptureGateway {
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async {
    return const CameraCaptureOutcome(
      status: CameraCaptureStatus.unavailable,
      messageVi: 'Chưa dùng camera',
    );
  }
}

void main() {
  test('T115 TC-01: RealEmailValidator chặn mail rác & gõ nhầm, cho phép email thật', () {
    expect(RealEmailValidator.validate('spam@mailinator.com'), isNotNull);
    expect(RealEmailValidator.validate('temp@10minutemail.com'), isNotNull);
    expect(RealEmailValidator.validate('user@yopmail.com'), isNotNull);
    expect(RealEmailValidator.validate('hocsinh@gmail.con'), contains('gmail.com'));
    expect(RealEmailValidator.validate('bad..dot@gmail.com'), isNotNull);
    expect(RealEmailValidator.validate('hocsinh@gmail.com'), isNull);
    expect(RealEmailValidator.validate('sv@hust.edu.vn'), isNull);
  });

  test('T115 TC-02: FirebaseAuthGateway.signInWithGoogleIdToken đồng bộ qua /v1/auth/google', () async {
    final HttpServer server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    server.listen((HttpRequest req) async {
      final String bodyText = await utf8.decoder.bind(req).join();
      final Map<String, dynamic> decoded = jsonDecode(bodyText) as Map<String, dynamic>;
      if (req.uri.path == '/v1/auth/google' && decoded['idToken'] == 'fake_google_rs256_token_1234567890') {
        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode(<String, dynamic>{
          'uid': 'goog_109876543',
          'email': 'minhanh@gmail.com',
          'alias': 'Minh Anh',
          'idToken': 'mc_access_jwt_12345',
          'refreshToken': 'mc_refresh_jwt_12345',
          'emailVerified': true,
          'provider': 'google',
        }));
      } else {
        req.response.statusCode = 401;
        req.response.write(jsonEncode(<String, dynamic>{
          'error': <String, dynamic>{'code': 'INVALID_GOOGLE_TOKEN', 'message': 'Invalid token'}
        }));
      }
      await req.response.close();
    });

    final FirebaseAuthGateway gateway = FirebaseAuthGateway(
      store: InMemoryKeyValueStore(),
      firebaseWebApiKey: '',
      backendBaseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      httpClientFactory: () => HttpOverrides.runWithHttpOverrides(
        HttpClient.new,
        _DirectHttpOverrides(),
      ),
    );
    final AuthSession session = await gateway.signInWithGoogleIdToken(
      idToken: 'fake_google_rs256_token_1234567890',
      alias: 'Minh Anh',
    );
    expect(session.isAuthenticated, isTrue);
    expect(session.uid, 'goog_109876543');
    expect(session.email, 'minhanh@gmail.com');
  });

  testWidgets('T115 TC-03: AuthScreen chặn mail rác trước khi gửi và có nút Tiếp tục với Google', (
    WidgetTester tester,
  ) async {
    final InMemoryKeyValueStore kv = InMemoryKeyValueStore();
    final PersonalFlowViewModel vm = PersonalFlowViewModel(
      authGateway: DebugFixtureAuthGateway(),
      repository: DebugFixturePersonalFlowRepository(),
      cameraGateway: _NoopCameraGateway(),
      draftStore: OfflineTextDraftStore(store: kv),
    );
    await vm.initialize();

    await tester.pumpWidget(
      MaterialApp(
        theme: MindClockTheme.buildThemeData(),
        home: Scaffold(
          body: AuthScreen(
            personalViewModel: vm,
            onAuthenticated: (_) {},
            onBackToWelcome: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('auth-email-input')),
      'rac@mailinator.com',
    );
    await tester.ensureVisible(find.byKey(const ValueKey<String>('auth-submit-btn')));
    await tester.tap(find.byKey(const ValueKey<String>('auth-submit-btn')));
    await tester.pumpAndSettle();

    expect(find.textContaining('email cá nhân đang hoạt động'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('auth-google-btn')), findsOneWidget);
  });

  testWidgets('T126: PersonalFlowViewModel lấy googleClientId qua /v1/auth/providers, truyền sang Android channel & AccountAuthCard có nút Google', (
    WidgetTester tester,
  ) async {
    late HttpServer server;
    await tester.runAsync(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((HttpRequest req) async {
        req.response.headers.contentType = ContentType.json;
        if (req.uri.path == '/v1/auth/providers') {
          req.response.statusCode = 200;
          req.response.write(jsonEncode(<String, dynamic>{
            'googleEnabled': true,
            'googleClientId': '123456-mockweb.apps.googleusercontent.com',
          }));
        } else if (req.uri.path == '/v1/auth/google') {
          req.response.statusCode = 200;
          req.response.write(jsonEncode(<String, dynamic>{
            'uid': 'goog_987654321',
            'email': 'hocvien.android@gmail.com',
            'alias': 'Hoc Vien',
            'idToken': 'mc_access_mock',
            'refreshToken': 'mc_refresh_mock',
            'emailVerified': true,
            'isNewUser': true,
          }));
        } else {
          req.response.statusCode = 404;
        }
        await req.response.close();
      });
    });
    addTearDown(() async {
      await tester.runAsync(() => server.close(force: true));
    });

    final List<MethodCall> capturedCalls = <MethodCall>[];
    const MethodChannel channel = MethodChannel('com.mindclock.app/google_auth');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      capturedCalls.add(call);
      return 'android_google_id_token_mock';
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final FirebaseAuthGateway gateway = FirebaseAuthGateway(
      store: InMemoryKeyValueStore(),
      firebaseWebApiKey: '',
      backendBaseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      httpClientFactory: () => HttpOverrides.runWithHttpOverrides(
        HttpClient.new,
        _DirectHttpOverrides(),
      ),
    );
    final PersonalFlowViewModel vm = PersonalFlowViewModel(
      authGateway: gateway,
      repository: DebugFixturePersonalFlowRepository(),
      cameraGateway: _NoopCameraGateway(),
      draftStore: OfflineTextDraftStore(store: InMemoryKeyValueStore()),
    );
    await tester.runAsync(() => vm.initialize());

    await tester.pumpWidget(
      MaterialApp(
        theme: MindClockTheme.buildThemeData(),
        home: Scaffold(body: AccountAuthCard(viewModel: vm)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('account-card-google-btn')), findsOneWidget);
    final bool? ok = await tester.runAsync(() => vm.signInWithGoogle());
    await tester.pump();
    expect(ok, isTrue);
    expect(capturedCalls, hasLength(1));
    expect(capturedCalls.single.method, 'signInWithGoogle');
    expect(
      (capturedCalls.single.arguments as Map<Object?, Object?>)['serverClientId'],
      '123456-mockweb.apps.googleusercontent.com',
    );
    expect(vm.authSession.isAuthenticated, isTrue);
    expect(vm.authSession.email, 'hocvien.android@gmail.com');
  });

  test('T127: FirebaseAuthGateway.signInWithGoogleIdToken gọi Firebase signInWithIdp khi có firebaseWebApiKey & fallback Web Client ID mới khi offline', () async {
    late HttpServer idpServer;
    idpServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => idpServer.close(force: true));

    String? capturedPath;
    Map<String, dynamic>? capturedBody;
    idpServer.listen((HttpRequest req) async {
      capturedPath = req.uri.path;
      final String raw = await utf8.decoder.bind(req).join();
      capturedBody = jsonDecode(raw) as Map<String, dynamic>;
      req.response.headers.contentType = ContentType.json;
      req.response.statusCode = 200;
      req.response.write(jsonEncode(<String, dynamic>{
        'localId': 'fb_uid_google_127',
        'email': 'quang.firebase@gmail.com',
        'idToken': 'firebase_rs256_jwt_mock',
        'refreshToken': 'firebase_refresh_mock',
        'emailVerified': true,
      }));
      await req.response.close();
    });

    final FirebaseAuthGateway gateway = FirebaseAuthGateway(
      store: InMemoryKeyValueStore(),
      firebaseWebApiKey: 'AIzaTestFakeKey127',
      identityBaseUri: Uri.parse('http://127.0.0.1:${idpServer.port}/v1'),
      backendBaseUri: Uri.parse('http://127.0.0.1:9'), // offline backend
      requestTimeout: const Duration(milliseconds: 250),
      httpClientFactory: () => HttpOverrides.runWithHttpOverrides(
        HttpClient.new,
        _DirectHttpOverrides(),
      ),
    );

    final String? fetchedWhenOffline = await gateway.fetchGoogleWebClientId();
    expect(fetchedWhenOffline, isNull);
    expect(
      PersonalFlowViewModel.defaultFirebaseGoogleWebClientId,
      '357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com',
    );

    final AuthSession session = await gateway.signInWithGoogleIdToken(
      idToken: 'real_google_credential_token',
    );
    expect(capturedPath, '/v1/accounts:signInWithIdp');
    expect(
      capturedBody?['postBody'],
      contains('id_token=real_google_credential_token&providerId=google.com'),
    );
    expect(session.isAuthenticated, isTrue);
    expect(session.uid, 'fb_uid_google_127');
    expect(session.email, 'quang.firebase@gmail.com');
  });
}
