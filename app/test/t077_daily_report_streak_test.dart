import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/repositories/remote_personal_flow_repository.dart';
import 'package:mindclock_app/data/services/personal_api_client.dart';
import 'package:mindclock_app/domain/models/personal_flow_models.dart';

class _TestAuthGateway extends DebugFixtureAuthGateway {
  @override
  bool get isDebugFixture => false;
}

void main() {
  test(
    'T077 RemotePersonalFlowRepository gọi đúng POST /progress/daily-report & GET /progress/daily-reports',
    () async {
      final HttpOverrides? prev = HttpOverrides.current;
      HttpOverrides.global = null;
      final HttpServer server =
          await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async {
        HttpOverrides.global = prev;
        await server.close(force: true);
      });

      final List<String> paths = <String>[];
      server.listen((HttpRequest req) async {
        paths.add('${req.method} ${req.uri.path}');
        req.response.headers.contentType = ContentType.json;
        if (req.uri.path == '/v1/progress/daily-report') {
          req.response.write(jsonEncode(<String, dynamic>{
            'alreadyReportedToday': false,
            'xpAwarded': 5,
            'streakAwardedToday': true,
            'report': <String, dynamic>{
              'reportId': 'rep_1',
              'localDate': '2026-11-27',
              'studyMinutes': 20,
              'tasksCompleted': 2,
              'challengeCompleted': false,
              'feeling': 'steady',
              'reflectionNote': 'Ổn định',
              'xpAwarded': 5,
              'createdAt': '2026-11-27T05:00:00Z',
            },
            'summary': <String, dynamic>{
              'xp': 5,
              'streak': 1,
              'bestStreak': 1,
              'totalActiveDays': 1,
              'todayCompleted': true,
              'todayReportSubmitted': true,
              'todaySources': <String>['daily_report'],
              'recentDays': const <dynamic>[],
              'completedSessions': 0,
              'topicsToReview': const <String>[],
            },
          }));
        } else {
          req.response.write(jsonEncode(<String, dynamic>{
            'items': <Map<String, dynamic>>[
              <String, dynamic>{
                'reportId': 'rep_1',
                'localDate': '2026-11-27',
                'studyMinutes': 20,
                'tasksCompleted': 2,
                'challengeCompleted': false,
                'feeling': 'steady',
                'reflectionNote': 'Ổn định',
                'xpAwarded': 5,
                'createdAt': '2026-11-27T05:00:00Z',
              },
            ],
          }));
        }
        await req.response.close();
      });

      final _TestAuthGateway auth = _TestAuthGateway();
      await auth.signInWithEmail(
        email: 'hs@example.test',
        password: 'Password@123',
      );
      final RemotePersonalFlowRepository authedRepo =
          RemotePersonalFlowRepository(
        apiClient: PersonalApiClient(
          baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
          authGateway: auth,
        ),
      );

      final DailyReportSubmitResult res = await authedRepo.submitDailyReport(
        tasksCompleted: 2,
        feeling: 'steady',
        reflectionNote: 'Ổn định',
        idempotencyKey: 'idem-t077-http',
      );
      expect(res.summary.streak, 1);
      expect(res.streakAwardedToday, isTrue);

      final List<DailyReportRecord> items =
          await authedRepo.fetchDailyReports();
      expect(items, hasLength(1));
      expect(items.first.localDate, '2026-11-27');
      expect(paths, <String>[
        'POST /v1/progress/daily-report',
        'GET /v1/progress/daily-reports',
      ]);
    },
  );
}
