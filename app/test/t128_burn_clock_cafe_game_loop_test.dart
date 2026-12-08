import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/repositories/local_study_focus_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/domain/services/diagnostic_question_bank.dart';
import 'package:mindclock_app/domain/services/study_focus_bridge.dart';
import 'package:mindclock_app/ui/core/strings/app_strings.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/mindclock_shell_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';
import 'package:mindclock_app/ui/features/study_focus/view_models/study_focus_view_model.dart';

class _NoopCamera implements CameraCaptureGateway {
  const _NoopCamera();

  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async {
    return const CameraCaptureOutcome(status: CameraCaptureStatus.cancelled);
  }
}

void main() {
  testWidgets(
    'T128 E2E: 3 tab tách bạch (Báo thức · Game Cafe · Hồ sơ), Đồng hồ Đốt giờ thật thưởng Xu thật, Order Nước & Sân Boss không rác UI',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      DateTime now = DateTime(2026, 12, 4, 8, 0);
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceRepository repo =
          GuestWorkspaceRepository(store: store);
      final GuestWorkspaceViewModel guestVm = GuestWorkspaceViewModel(
        repository: repo,
        alarmScheduler: const UnboundAlarmSchedulerService(),
        nowProvider: () => now,
      );
      await guestVm.initialize();
      await guestVm.saveStudyProfile(
        const StudyProfile(
          alias: 'Quang Duy',
          gradeLevel: 'Lớp 12',
          selectedSubjectCodes: <String>['math', 'physics'],
          goalLabel: 'ĐGNL & Bách Khoa',
        ),
      );
      await guestVm.saveAlarm(
        const AlarmConfig(
          id: 'alarm-main',
          hour: 6,
          minute: 15,
          mode: AlarmMode.challenge,
          subjectRule: AlarmSubjectRule.fixedSubject,
          subjectCode: 'math',
        ),
      );
      await guestVm.completeOnboardingAsLater(alarmOnly: false);

      final PersonalFlowViewModel personalVm = PersonalFlowViewModel(
        authGateway: DebugFixtureAuthGateway(),
        repository: DebugFixturePersonalFlowRepository(),
        cameraGateway: const _NoopCamera(),
        draftStore: OfflineTextDraftStore(store: store),
      );
      await personalVm.initialize();

      final StudyFocusViewModel studyVm = StudyFocusViewModel(
        repository: LocalStudyFocusRepository(store: store),
        bridge: const UnboundStudyFocusBridge(),
        enablePeriodicTicker: false,
        nowProvider: () => now,
      );
      await studyVm.initialize(
        ownerScopeKey: personalVm.authSession.ownerScopeKey,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: MindClockShellScreen(
            viewModel: guestVm,
            personalViewModel: personalVm,
            studyViewModel: studyVm,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tab 0 (Báo thức): Đúng nhãn 3 tab, báo thức hiện ngay đầu màn, không có 4 thẻ rác cũ
      expect(find.text(AppStrings.navToday), findsWidgets);
      expect(find.text(AppStrings.navCafe), findsOneWidget);
      expect(find.text(AppStrings.navMe), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('today-feature-directory')),
        findsNothing,
      );
      expect(find.text('06:15'), findsWidgets);

      // 2. Sang Tab 1 (Game Cafe): Sạch thanh 14 chip NPC dưới map, hiện Bảng Đồng Hồ Đốt Giờ
      final int initialCoins = guestVm.cafeEconomy.cafeCoins;
      await tester.tap(find.byKey(const ValueKey<String>('nav-cafe')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('cafe-burn-clock-dock')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('cafe-npc-quick-anh-khoa-it')),
        findsNothing,
      );

      // 3. Chọn 25 phút -> Bấm NGỒI BÀN ĐỐT GIỜ -> StudyFocusViewModel chạy thật!
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('cafe-burn-dur-25')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('cafe-burn-dur-25')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('cafe-burn-start-btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-burn-start-btn')),
      );
      await tester.pumpAndSettle();

      expect(studyVm.hasOngoingSession, isTrue);
      expect(
        find.byKey(const ValueKey<String>('cafe-inroom-clock-bar')),
        findsOneWidget,
      );

      // 4. Chuyển qua Tab Báo thức -> thấy đồng hồ đang đốt giờ trực tiếp trên banner -> quay lại Game Cafe vẫn giữ nguyên phiên!
      await tester.tap(find.byKey(const ValueKey<String>('nav-today')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Đang đốt giờ'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('nav-cafe')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('cafe-inroom-clock-bar')),
        findsOneWidget,
      );

      // 5. Tua đủ 25 phút -> Bấm Chốt ca 3 câu -> trả lời đúng 3/3 câu trong 90s -> Xu thật tăng đúng +25!
      now = now.add(const Duration(minutes: 25));
      studyVm.checkClockTick();
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('cafe-burn-finish-btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-burn-finish-btn')),
      );
      await tester.pump();

      final List<DiagnosticQuestion> checkoutQs = DiagnosticQuestionBank.catalog
          .where(
            (DiagnosticQuestion q) =>
                q.subjectCode == 'TOAN' &&
                q.questionFormat == 'mcq' &&
                q.options.length >= 4,
          )
          .take(3)
          .toList(growable: false);
      for (int qi = 0; qi < checkoutQs.length; qi++) {
        final Finder optFinder = find.byKey(
          ValueKey<String>('cafe-checkout-q$qi-opt-${checkoutQs[qi].correctIndex}'),
        );
        await tester.ensureVisible(optFinder);
        await tester.tap(optFinder);
        await tester.pump();
      }
      final Finder submitFinder = find.byKey(
        const ValueKey<String>('cafe-checkout-submit-btn'),
      );
      await tester.ensureVisible(submitFinder);
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();

      expect(studyVm.hasOngoingSession, isFalse);
      expect(guestVm.cafeEconomy.cafeCoins, greaterThanOrEqualTo(initialCoins + 25));

      // 6. Dùng Xu vừa đốt giờ Order Cà Phê Sữa Đá tại Quầy Barista -> trừ Xu thật!
      final int coinsAfterBurn = guestVm.cafeEconomy.cafeCoins;
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('cafe-open-barista-btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('cafe-open-barista-btn')),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('barista-buy-ca-phe-sua-da')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('barista-buy-ca-phe-sua-da')),
      );
      await tester.pumpAndSettle();
      expect(guestVm.cafeEconomy.cafeCoins, lessThan(coinsAfterBurn));

      // 7. Tab 2 (Hồ sơ) tách riêng Menu & Cài đặt
      await tester.tap(find.byKey(const ValueKey<String>('nav-me')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('me-open-settings-btn')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
