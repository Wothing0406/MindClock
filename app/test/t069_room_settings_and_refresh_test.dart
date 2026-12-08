import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/repositories/remote_community_repository.dart';
import 'package:mindclock_app/data/services/personal_api_client.dart';
import 'package:mindclock_app/domain/models/community_models.dart';

void main() {
  test('remote repository gửi đúng GET/PATCH và chỉ các field thay đổi',
      () async {
    final HttpOverrides? overrides = HttpOverrides.current;
    HttpOverrides.global = null;
    final HttpServer server =
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() async {
      await server.close(force: true);
      HttpOverrides.global = overrides;
    });
    final List<String> calls = <String>[];
    final List<Map<String, dynamic>> bodies = <Map<String, dynamic>>[];
    server.listen((HttpRequest request) async {
      calls.add('${request.method} ${request.uri.path}');
      if (request.method == 'PATCH') {
        bodies.add(jsonDecode(await utf8.decodeStream(request))
            as Map<String, dynamic>);
      }
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(<String, dynamic>{
        'roomId': 'r1',
        'title': 'Tên mới',
        'maxMembers': 3,
        'members': const <dynamic>[],
      }));
      await request.response.close();
    });
    final DebugFixtureAuthGateway auth = DebugFixtureAuthGateway();
    await auth.signInWithEmail(email: 'a@example.test', password: 'test');
    final RemoteCommunityRepository repo = RemoteCommunityRepository(
      apiClient: PersonalApiClient(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
        authGateway: auth,
      ),
    );
    await repo.fetchRoom('r1');
    final StudyRoomDetail updated =
        await repo.updateRoomSettings('r1', maxMembers: 3);
    expect(calls, <String>[
      'GET /v1/study-rooms/r1',
      'PATCH /v1/study-rooms/r1/settings',
    ]);
    expect(bodies.single, <String, dynamic>{'maxMembers': 3});
    expect(updated.summary.maxMembers, 3);
  });
}
