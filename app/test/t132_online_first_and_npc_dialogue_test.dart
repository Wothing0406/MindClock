import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/data/services/personal_api_client.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/domain/models/personal_flow_models.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_hub_screen.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/welcome_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';

class _NoopCamera implements CameraCaptureGateway {
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async =>
      const CameraCaptureOutcome(status: CameraCaptureStatus.unavailable);
}

class _ProdOnlineAuthGateway extends DebugFixtureAuthGateway {
  @override
  bool get isDebugFixture => false;
}

/// Repository giả lập môi trường Production Online (`isDebugFixture == false`)
/// đang mất mạng để kiểm chứng: CHỈ Báo thức Sáng có câu hỏi dự phòng ngoại tuyến!
class _OfflineNetworkProdRepository extends DebugFixturePersonalFlowRepository {
  @override
  bool get isDebugFixture => false;

  @override
  Future<ChallengeQuestion> fetchNextChallenge({
    required String localDate,
    String? subjectCode,
    String mode = 'bank',
    String? difficulty,
    String? gradeLevel,
    List<String> excludeQuestionIds = const <String>[],
  }) async {
    throw const PersonalApiException(
      code: 'NETWORK_UNREACHABLE',
      messageVi: 'Mất kết nối Internet',
      isNetworkError: true,
    );
  }
}

void main() {
  testWidgets(
    'T132 Online-First: Màn chào ưu tiên Đăng nhập Online, Game Cafe chặn khách chưa đăng nhập bằng cổng Online, và chỉ Báo thức Sáng có backup khi mất mạng',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 1. Kiểm tra endpoint mặc định luôn trỏ máy chủ Online thực
      expect(
        PersonalApiClient.effectiveBaseUrlString,
        startsWith('https://'),
      );

      // 2. WelcomeScreen hiển thị rõ nút Đăng nhập Online chính và nút Báo thức dự phòng phụ
      bool authTapped = false;
      bool alarmBackupTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: WelcomeScreen(
            onStartAuth: () => authTapped = true,
            onAlarmOnly: () => alarmBackupTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('welcome-auth-start')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('welcome-quick-enter-btn')), findsOneWidget);
      expect(find.textContaining('Trực tuyến'), findsWidgets);
      expect(find.textContaining('Chỉ đặt Báo thức trên máy'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('welcome-auth-start')));
      expect(authTapped, isTrue);
      await tester.tap(find.byKey(const ValueKey<String>('welcome-quick-enter-btn')));
      expect(alarmBackupTapped, isTrue);

      // 3. CafeHubScreen trong môi trường Production (isDebugFixture == false) yêu cầu đăng nhập Online
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceViewModel gvm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await gvm.initialize();

      final PersonalFlowViewModel prodPvm = PersonalFlowViewModel(
        authGateway: _ProdOnlineAuthGateway(),
        repository: _OfflineNetworkProdRepository(),
        cameraGateway: _NoopCamera(),
        draftStore: OfflineTextDraftStore(store: store),
      );
      await prodPvm.initialize();
      expect(prodPvm.authSession.isAuthenticated, isFalse);

      bool loginGateTriggered = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: CafeHubScreen(
              cafeSettings: const CafeGraphicsSettings(),
              workspaceViewModel: gvm,
              personalViewModel: prodPvm,
              isAuthenticated: false,
              onRequireOnlineAuth: () => loginGateTriggered = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('cafe-online-auth-gate')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('cafe-gate-login-btn')));
      expect(loginGateTriggered, isTrue);

      // 4. Đăng nhập Online xong -> Luyện đề thủ công (practice_manual) khi rớt mạng phải báo lỗi Online (KHÔNG giả vờ offline)
      await prodPvm.signIn(email: 'online12@mindclock.vn', password: 'Password@123');
      expect(prodPvm.authSession.isAuthenticated, isTrue);

      await prodPvm.startSession(
        alarmId: 'practice_manual',
        subjectCode: 'TOAN',
        gradeLevel: 'Lớp 12',
        challengeMode: false,
      );
      expect(prodPvm.currentQuestion, isNull);
      expect(prodPvm.errorMessageVi, contains('Báo thức Sáng vẫn hoạt động bình thường'));

      // 5. Ngược lại, Báo thức Sáng thực (`alarmId: 'primary_morning'`) khi rớt mạng BẮT BUỘC có câu hỏi dự phòng đúng Lớp 12 để tắt chuông!
      await prodPvm.startSession(
        alarmId: 'primary_morning',
        subjectCode: 'TOAN',
        gradeLevel: 'Lớp 12',
        challengeMode: true,
      );
      expect(prodPvm.currentQuestion, isNotNull);
      expect(prodPvm.currentQuestion!.gradeBand, equals('Lớp 12'));
      expect(prodPvm.activeSession?.isOfflineLocal, isTrue);
    },
  );
}
