import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mindclock_app/data/repositories/remote_ai_quota_backup_service.dart';
import 'package:mindclock_app/data/services/personal_api_client.dart';
import 'package:mindclock_app/domain/models/auth_session.dart';
import 'package:mindclock_app/domain/models/personal_flow_models.dart';
import 'package:mindclock_app/domain/models/study_ai_models.dart';
import 'package:mindclock_app/domain/services/auth_session_gateway.dart';

class _FakeAuthGateway implements AuthSessionGateway {
  static const AuthSession _session = AuthSession(
    status: AuthStatus.authenticated,
    uid: 'u_t184',
    email: 'student@mindclock.online',
    idToken: 'dev:u_t184',
  );

  @override
  bool get isDebugFixture => true;

  @override
  Future<AuthSession> loadSavedSession() async => _session;

  @override
  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  }) async =>
      _session;

  @override
  Future<AuthSession> signUpWithEmail({
    required String email,
    required String password,
  }) async =>
      _session;

  @override
  Future<AuthSession> refreshIdToken() async => _session;

  @override
  Future<AuthSession> markSessionExpired({String? messageVi}) async =>
      const AuthSession.guest();

  @override
  Future<void> signOut() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    HttpOverrides.global = null;
  });

  test('PersonalApiClient preserves details on 429 AI_QUOTA_BACKED_UP', () async {
    final HttpServer server =
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    server.listen((HttpRequest req) async {
      if (req.uri.path == '/v1/study/help') {
        req.response.statusCode = 429;
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode(<String, dynamic>{
          'error': <String, dynamic>{
            'code': 'AI_QUOTA_BACKED_UP',
            'message':
                'Trợ lý tạm nghỉ ít phút để hồi lượt, bài của bạn đã được lưu sẵn sàng tiếp tục.',
            'retryable': true,
            'details': <String, dynamic>{
              'backup': <String, dynamic>{
                'id': 'bk_flutter_184',
                'clientBackupId': 'tutor_184',
                'taskType': 'tutor_ask',
                'subjectCode': 'CONG_NGHE_CN',
                'titleVi': 'Hỏi trợ giảng mạch 3 pha',
                'payload': <String, dynamic>{'questionText': 'Ud = 380V?'},
                'status': 'pending_resume',
                'reason': 'exhausted',
              },
              'quotaStatus': <String, dynamic>{
                'status': 'exhausted',
                'usedToday': 80,
                'dailyLimit': 80,
                'remaining': 0,
                'usageRatio': 1.0,
                'resetAtIso': '2026-12-19T12:00:00Z',
                'retryAfterSeconds': 60,
                'statusLabelVi': 'Trợ lý tạm nghỉ ít phút để hồi lượt.',
                'rolesSummaryVi': <dynamic>[],
                'activeBackups': <dynamic>[],
              },
            },
          },
        }));
      } else {
        req.response.statusCode = 404;
      }
      await req.response.close();
    });

    final PersonalApiClient client = PersonalApiClient(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      authGateway: _FakeAuthGateway(),
    );

    try {
      await client.postJson(
        '/study/help',
        idempotencyKey: 'idem_t184_help_1',
        body: <String, dynamic>{'questionText': 'Ud = 380V?'},
      );
      fail('Expected PersonalApiException');
    } on PersonalApiException catch (e) {
      expect(e.isQuotaBackedUp, isTrue);
      expect(e.httpStatus, 429);
      expect(e.details, isNotNull);
      final Map<String, dynamic> rawBk =
          Map<String, dynamic>.from(e.details!['backup'] as Map);
      final AiWorkBackupItem bk = AiWorkBackupItem.fromJson(rawBk);
      expect(bk.id, 'bk_flutter_184');
      expect(bk.isPendingResume, isTrue);
      expect(bk.subjectCode, 'CONG_NGHE_CN');
    }
  });

  test('RemoteAiQuotaBackupService strips raw image, merges server backups, and resumes',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final HttpServer server =
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    server.listen((HttpRequest req) async {
      req.response.headers.contentType = ContentType.json;
      if (req.uri.path == '/v1/ai/quota-status' && req.method == 'GET') {
        req.response.write(jsonEncode(<String, dynamic>{
          'status': 'near_limit',
          'usedToday': 68,
          'dailyLimit': 80,
          'remaining': 12,
          'usageRatio': 0.85,
          'resetAtIso': '2026-12-20T00:00:00Z',
          'retryAfterSeconds': 0,
          'statusLabelVi': 'Sắp hết lượt hôm nay (còn 12 lượt).',
          'rolesSummaryVi': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'tutor_socratic',
              'titleVi': 'Trợ giảng gợi mở',
              'ruleVi': 'Gợi ý 1 bước tiếp theo.',
            },
          ],
          'activeBackups': <dynamic>[],
        }));
      } else if (req.uri.path == '/v1/ai/backups' && req.method == 'POST') {
        final String body = await utf8.decoder.bind(req).join();
        final Map<String, dynamic> decoded =
            jsonDecode(body) as Map<String, dynamic>;
        final Map<String, dynamic> payload =
            decoded['payload'] as Map<String, dynamic>;
        expect(payload.containsKey('handwrittenImageBase64'), isFalse);
        expect(payload['handwrittenImageBase64Omitted'], isTrue);
        req.response.write(jsonEncode(<String, dynamic>{
          'backup': <String, dynamic>{
            'id': 'bk_srv_184',
            'clientBackupId': decoded['clientBackupId'],
            'taskType': decoded['taskType'],
            'subjectCode': decoded['subjectCode'],
            'titleVi': decoded['titleVi'],
            'payload': payload,
            'status': 'saved',
            'reason': decoded['reason'],
          },
        }));
      } else if (req.uri.path == '/v1/ai/backups/bk_srv_184/resume' &&
          req.method == 'POST') {
        req.response.write(jsonEncode(<String, dynamic>{
          'resumed': true,
          'status': 'resumed',
          'taskType': 'exam_draft',
          'retryAfterSeconds': 0,
          'backup': <String, dynamic>{
            'id': 'bk_srv_184',
            'clientBackupId': 'draft_184',
            'taskType': 'exam_draft',
            'subjectCode': 'CONG_NGHE_NN',
            'titleVi': 'Bài Công nghệ (Nông nghiệp)',
            'payload': <String, dynamic>{},
            'status': 'resumed',
            'reason': 'near_limit',
          },
        }));
      } else {
        req.response.statusCode = 404;
      }
      await req.response.close();
    });

    final RemoteAiQuotaBackupService service = RemoteAiQuotaBackupService(
      apiClient: PersonalApiClient(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
        authGateway: _FakeAuthGateway(),
      ),
    );

    final AiQuotaStatus quota = await service.fetchQuotaStatus();
    expect(quota.isNearLimit, isTrue);
    expect(quota.remaining, 12);
    expect(quota.rolesSummaryVi.first.titleVi, 'Trợ giảng gợi mở');

    final AiWorkBackupItem saved = await service.saveWorkBackup(
      clientBackupId: 'draft_184',
      taskType: 'exam_draft',
      subjectCode: 'CONG_NGHE_NN',
      titleVi: 'Bài Công nghệ (Nông nghiệp)',
      payload: <String, dynamic>{
        'currentIdx': 1,
        'handwrittenImageBase64': 'SHOULD_NOT_BE_SENT',
      },
    );
    expect(saved.id, 'bk_srv_184');
    expect((await service.loadLocalBackups()).length, 1);

    final AiBackupResumeResult resumed = await service.resumeBackup('bk_srv_184');
    expect(resumed.resumed, isTrue);
    expect((await service.loadLocalBackups()), isEmpty);
  });
}
