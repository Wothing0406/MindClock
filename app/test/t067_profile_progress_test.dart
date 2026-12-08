import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/remote_personal_flow_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/data/services/personal_api_client.dart';
import 'package:mindclock_app/domain/models/personal_flow_models.dart';
import 'package:mindclock_app/domain/models/xp_history.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';

class _Auth extends DebugFixtureAuthGateway {
  @override
  bool get isDebugFixture => false;
}

class _Camera implements CameraCaptureGateway {
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async =>
      const CameraCaptureOutcome(status: CameraCaptureStatus.unavailable);
}

ProgressSummary summary(int xp) => ProgressSummary.fromJson(<String, dynamic>{
      'xp': xp,
      'level': 2,
      'levelStartXp': 100,
      'nextLevelXp': 400,
      'xpToNextLevel': 400 - xp,
      'streak': 3,
      'completedSessions': 7,
    });

XpHistoryEntry entry(String id) => XpHistoryEntry(
      id: id,
      delta: 10,
      reason: 'challenge_correct',
      createdAt: DateTime.utc(2026, 11, 20),
    );

class _Repo extends DebugFixturePersonalFlowRepository {
  @override
  bool get isDebugFixture => false;
  Future<ProgressSummary> Function()? onSummary;
  Future<XpHistoryPage> Function(int)? onHistory;
  final List<int> offsets = <int>[];

  @override
  Future<ProgressSummary> fetchProgressSummary() =>
      onSummary?.call() ?? Future<ProgressSummary>.value(summary(160));

  @override
  Future<XpHistoryPage> fetchXpHistory({int limit = 20, int offset = 0}) {
    offsets.add(offset);
    return onHistory?.call(offset) ??
        Future<XpHistoryPage>.value(const XpHistoryPage(items: <XpHistoryEntry>[]));
  }
}

PersonalFlowViewModel _create(_Repo repo) => PersonalFlowViewModel(
      authGateway: _Auth(),
      repository: repo,
      cameraGateway: _Camera(),
      draftStore: OfflineTextDraftStore(store: InMemoryKeyValueStore()),
    );

Future<void> login(PersonalFlowViewModel vm, [String user = 'a']) =>
    vm.signIn(email: '$user@example.test', password: 'test-password');

void main() {
  test('repo gửi offset/limit đúng và đọc payload XP history qua HTTP', () async {
    final HttpOverrides? overrides = HttpOverrides.current;
    HttpOverrides.global = null;
    final HttpServer server =
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() async {
      await server.close(force: true);
      HttpOverrides.global = overrides;
    });
    final Completer<Uri> requestSeen = Completer<Uri>();
    server.listen((HttpRequest request) async {
      requestSeen.complete(request.uri);
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(<String, dynamic>{
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'server-event',
            'delta': 12,
            'reason': 'study_time_v0_1',
            'createdAt': '2026-11-20T10:00:00+00:00',
          },
        ],
        'nextOffset': null,
      }));
      await request.response.close();
    });
    final _Auth auth = _Auth();
    await auth.signInWithEmail(email: 'a@example.test', password: 'test');
    final RemotePersonalFlowRepository repo = RemotePersonalFlowRepository(
      apiClient: PersonalApiClient(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
        authGateway: auth,
      ),
    );
    final XpHistoryPage page = await repo.fetchXpHistory(limit: 7, offset: 20);
    final Uri uri = await requestSeen.future;
    expect(uri.path, '/v1/progress/xp-history');
    expect(uri.queryParameters, <String, String>{'limit': '7', 'offset': '20'});
    expect(page.items.single.delta, 12);
    expect(page.items.single.id, 'server-event');
  });

  test('auth hết hạn ẩn EXP và lịch sử cũ', () async {
    final _Repo repo = _Repo();
    final PersonalFlowViewModel vm = _create(repo);
    addTearDown(vm.dispose);
    await login(vm);
    repo.onHistory = (_) async => XpHistoryPage(items: <XpHistoryEntry>[entry('private')]);
    await vm.loadXpHistory();
    repo.onHistory = (_) async => throw const PersonalApiException(
          code: 'AUTH_EXPIRED',
          messageVi: 'Cần đăng nhập lại',
          httpStatus: 401,
        );
    await vm.loadXpHistory(refresh: true);
    expect(vm.authSession.isAuthenticated, isFalse);
    expect(vm.progressSummary.isServerAuthoritative, isFalse);
    expect(vm.xpHistory, isEmpty);
  });

  test('server mốc level, timestamp UTC và dữ liệu cũ không tự suy level', () {
    expect(summary(160).levelFraction, 0.2);
    expect(ProgressSummary.fromJson(const <String, dynamic>{'xp': 900}).level, isNull);
    final XpHistoryPage page = XpHistoryPage.fromJson(const <String, dynamic>{
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'x',
          'delta': 10,
          'reason': 'challenge_correct',
          'createdAt': '2026-11-20T10:00:00',
        },
      ],
      'nextOffset': 20,
    });
    expect(page.items.single.createdAt, DateTime.utc(2026, 11, 20, 10));
    expect(page.nextOffset, 20);
  });

  test('phân trang bỏ ID trùng, lỗi retry cùng offset, refresh về đầu', () async {
    final _Repo repo = _Repo();
    final PersonalFlowViewModel vm = _create(repo);
    addTearDown(vm.dispose);
    await login(vm);
    repo.onHistory = (int offset) async => offset == 0
        ? XpHistoryPage(items: <XpHistoryEntry>[entry('a')], nextOffset: 20)
        : throw const PersonalApiException(
            code: 'NETWORK',
            messageVi: 'Mất kết nối',
          );
    await vm.loadXpHistory();
    await vm.loadXpHistory();
    expect(vm.xpHistoryError, 'Mất kết nối');
    expect(vm.xpHistory.single.id, 'a');
    repo.onHistory =
        (_) async => XpHistoryPage(items: <XpHistoryEntry>[entry('a'), entry('b')]);
    await vm.loadXpHistory();
    expect(vm.xpHistory.map((XpHistoryEntry e) => e.id), <String>['a', 'b']);
    expect(repo.offsets, <int>[0, 20, 20]);
    repo.onHistory = (_) async => XpHistoryPage(items: <XpHistoryEntry>[entry('c')]);
    await vm.loadXpHistory(refresh: true);
    expect(repo.offsets.last, 0);
    expect(vm.xpHistory.single.id, 'c');
  });

  test('response A về muộn sau logout và login B không ghi lại tiến độ/lịch sử',
      () async {
    final _Repo repo = _Repo();
    final PersonalFlowViewModel vm = _create(repo);
    addTearDown(vm.dispose);
    await login(vm);
    final Completer<ProgressSummary> oldSummary = Completer<ProgressSummary>();
    final Completer<XpHistoryPage> oldHistory = Completer<XpHistoryPage>();
    repo.onSummary = () => oldSummary.future;
    repo.onHistory = (_) => oldHistory.future;
    final Future<void> loading = vm.refreshProgressAndHistory();
    final Future<void> historyLoading = vm.loadXpHistory();
    await vm.signOut();
    repo.onSummary = () async => summary(230);
    repo.onHistory = (_) async => XpHistoryPage(items: <XpHistoryEntry>[entry('b')]);
    await login(vm, 'b');
    await vm.loadXpHistory();
    oldSummary.complete(summary(999));
    oldHistory.complete(XpHistoryPage(items: <XpHistoryEntry>[entry('private-a')]));
    await Future.wait(<Future<void>>[loading, historyLoading]);
    expect(vm.progressSummary.xp, 230);
    expect(vm.xpHistory.single.id, 'b');
  });

  test('refresh mới thắng response phân trang cũ', () async {
    final _Repo repo = _Repo();
    final PersonalFlowViewModel vm = _create(repo);
    addTearDown(vm.dispose);
    await login(vm);
    final Completer<XpHistoryPage> pending = Completer<XpHistoryPage>();
    repo.onHistory = (_) => pending.future;
    final Future<void> old = vm.loadXpHistory();
    repo.onHistory = (_) async => XpHistoryPage(items: <XpHistoryEntry>[entry('new')]);
    await vm.loadXpHistory(refresh: true);
    pending.complete(XpHistoryPage(items: <XpHistoryEntry>[entry('old')]));
    await old;
    expect(vm.xpHistory.single.id, 'new');
  });
}
