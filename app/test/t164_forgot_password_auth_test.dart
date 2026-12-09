import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/data/services/personal_api_client.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/auth_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';

void main() {
  testWidgets(
      'T164: AuthScreen hien nut Quen mat khau o tab Dang nhap, mo bang gui ma 6 so Gmail va mac dinh tro https://mindclock.online',
      (WidgetTester tester) async {
    expect(PersonalApiClient.effectiveBaseUrlString, 'https://mindclock.online');

    final PersonalFlowViewModel vm = PersonalFlowViewModel(
      authGateway: DebugFixtureAuthGateway(),
      repository: DebugFixturePersonalFlowRepository(),
      cameraGateway: const MethodChannelCameraCaptureGateway(),
      draftStore: OfflineTextDraftStore(store: InMemoryKeyValueStore()),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: MindClockTheme.buildThemeData(),
        home: Scaffold(
          body: AuthScreen(
            personalViewModel: vm,
            preferLoginTab: true,
            onAuthenticated: (_) {},
            onBackToWelcome: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Finder forgotBtn =
        find.byKey(const ValueKey<String>('auth-forgot-password-btn'));
    expect(forgotBtn, findsOneWidget);
    expect(find.text('Quên mật khẩu?'), findsOneWidget);

    await tester.tap(forgotBtn);
    await tester.pumpAndSettle();

    expect(find.text('Quên mật khẩu'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('forgot-email-input')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('forgot-send-code-btn')),
      findsOneWidget,
    );
  });
}
