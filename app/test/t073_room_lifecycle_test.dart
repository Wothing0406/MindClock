import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/repositories/remote_community_repository.dart';
import 'package:mindclock_app/data/services/personal_api_client.dart';
import 'package:mindclock_app/domain/models/community_models.dart';

void main() {
  test('remote repository gửi DELETE member và DELETE room đúng contract',
      () async {
    final HttpOverrides? originalOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    final HttpServer server =
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() async {
      await server.close(force: true);
      HttpOverrides.global = originalOverrides;
    });
    final List<String> calls = <String>[];
    server.listen((HttpRequest request) async {
      calls.add('${request.method} ${request.uri.path}');
      if (request.uri.path.endsWith('/members/peer')) {
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(<String, dynamic>{
          'roomId': 'room-t073',
          'title': 'Phòng ôn chung',
          'members': <Map<String, dynamic>>[
            <String, dynamic>{
              'userId': 'self',
              'alias': 'Bạn',
              'isSelf': true,
              'role': 'host',
            },
          ],
        }));
      } else {
        request.response.statusCode = HttpStatus.noContent;
      }
      await request.response.close();
    });
    final DebugFixtureAuthGateway auth = DebugFixtureAuthGateway();
    await auth.signInWithEmail(email: 'host@example.test', password: 'test');
    final RemoteCommunityRepository repository = RemoteCommunityRepository(
      apiClient: PersonalApiClient(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
        authGateway: auth,
      ),
    );
    final StudyRoomDetail detail =
        await repository.removeRoomMember('room-t073', 'peer');
    expect(detail.members.map((StudyRoomMemberTile m) => m.userId), <String>['self']);
    await repository.deleteRoom('room-t073');
    expect(calls, <String>[
      'DELETE /v1/study-rooms/room-t073/members/peer',
      'DELETE /v1/study-rooms/room-t073',
    ]);
  });
}
