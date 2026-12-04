import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/services/firebase_auth_gateway.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';

class _NoopCamera implements CameraCaptureGateway {
  const _NoopCamera();
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async =>
      const CameraCaptureOutcome(status: CameraCaptureStatus.unavailable);
}

class _FakeIdpHttpClient implements HttpClient {
  @override
  Duration? connectionTimeout;

  @override
  void close({bool force = false}) {}

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    return _FakeHttpRequest(
      statusCode: 200,
      responseBody: jsonEncode(<String, Object?>{
        'googleClientId':
            '357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com',
      }),
    );
  }

  @override
  Future<HttpClientRequest> postUrl(Uri url) async {
    if (url.path.contains('accounts:signInWithIdp')) {
      return _FakeHttpRequest(
        statusCode: 200,
        responseBody: jsonEncode(<String, Object?>{
          'localId': 'fb_uid_quang_01',
          'email': 'quang@mindclock.vn',
          'idToken': 'firebase_jwt_token_v1',
          'refreshToken': 'firebase_refresh_token_v1',
          'emailVerified': true,
        }),
      );
    }
    return _FakeHttpRequest(statusCode: 404, responseBody: '{}');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpRequest implements HttpClientRequest {
  _FakeHttpRequest({required this.statusCode, required this.responseBody});

  final int statusCode;
  final String responseBody;
  final _FakeHttpHeaders _headers = _FakeHttpHeaders();

  @override
  HttpHeaders get headers => _headers;

  @override
  int contentLength = 0;

  @override
  void add(List<int> data) {}

  @override
  Future<HttpClientResponse> close() async =>
      _FakeHttpResponse(statusCode: statusCode, bodyText: responseBody);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpResponse extends Stream<List<int>> implements HttpClientResponse {
  _FakeHttpResponse({required this.statusCode, required this.bodyText});

  @override
  final int statusCode;
  final String bodyText;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(
      Uint8List.fromList(utf8.encode(bodyText)),
    ).listen(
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
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'T134: Đăng nhập Google qua Credential Manager + Firebase Auth truyền đúng Web Client ID và xóa trạng thái native khi signOut',
    () async {
      final List<MethodCall> recordedCalls = <MethodCall>[];
      const MethodChannel googleChannel =
          MethodChannel('com.mindclock.app/google_auth');

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(googleChannel, (MethodCall call) async {
        recordedCalls.add(call);
        if (call.method == 'signInWithGoogle') {
          return 'mock_google_id_token_from_credential_manager';
        }
        if (call.method == 'signOut') {
          return true;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(googleChannel, null);
      });

      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final FirebaseAuthGateway gateway = FirebaseAuthGateway(
        store: store,
        firebaseWebApiKey: 'AIzaSyTestKey123',
        backendBaseUri: Uri.parse('https://api.ieltsoasis.site'),
        httpClientFactory: _FakeIdpHttpClient.new,
      );
      final PersonalFlowViewModel vm = PersonalFlowViewModel(
        authGateway: gateway,
        repository: DebugFixturePersonalFlowRepository(),
        cameraGateway: const _NoopCamera(),
        draftStore: OfflineTextDraftStore(store: store),
      );
      await vm.initialize();

      final bool signedIn = await vm.signInWithGoogle();
      expect(signedIn, isTrue);
      expect(vm.authSession.isAuthenticated, isTrue);
      expect(vm.authSession.uid, 'fb_uid_quang_01');
      expect(vm.authSession.email, 'quang@mindclock.vn');

      expect(recordedCalls.length, 1);
      expect(recordedCalls.first.method, 'signInWithGoogle');
      final Map<Object?, Object?> args =
          recordedCalls.first.arguments as Map<Object?, Object?>;
      expect(
        args['serverClientId'],
        '357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com',
      );

      await vm.signOut();
      expect(vm.authSession.isAuthenticated, isFalse);
      expect(recordedCalls.map((MethodCall c) => c.method), contains('signOut'));
    },
  );
}
