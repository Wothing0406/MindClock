import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/app.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_cafe_npc_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_community_repository.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/debug/debug_fixture_pvp_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_study_ai_gateway.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/repositories/local_study_focus_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/cafe/cafe_asset_cache_service.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/models/cafe_npc_models.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/cafe_realtime_dialogue_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/domain/services/study_focus_bridge.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/arena/view_models/solo_arena_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/mindclock_shell_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';
import 'package:mindclock_app/ui/features/study_focus/view_models/study_focus_view_model.dart';
import 'package:mindclock_app/ui/features/study_focus/views/study_space_screen.dart';

class _T108NoopCamera implements CameraCaptureGateway {
  const _T108NoopCamera();

  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async {
    return const CameraCaptureOutcome(
      status: CameraCaptureStatus.unavailable,
      messageVi: 'Không dùng camera trong test T108.',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('T108 — Quán Cafe vào Phòng Bạn bè, Tìm phòng & Asset ID Cache Cleanup',
      () {
    testWidgets(
      'TC-01: Quán Cafe mở thẳng Sảnh phòng bạn bè, tìm phòng theo mã/tên, vào học và quay lại Quán Cafe',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final GuestWorkspaceRepository repo =
            GuestWorkspaceRepository(store: store);
        final GuestWorkspaceViewModel guestVm = GuestWorkspaceViewModel(
          repository: repo,
          alarmScheduler: const UnboundAlarmSchedulerService(),
          nowProvider: () => DateTime(2026, 12, 4, 8, 30),
        );
        await guestVm.initialize();
        await guestVm.saveStudyProfile(
          const StudyProfile(
            alias: 'An Nhiên',
            gradeLevel: 'Lớp 11',
            selectedSubjectCodes: <String>['math', 'physics'],
            goalLabel: 'Ôn thi THPT',
          ),
        );
        await guestVm.saveAlarm(
          const AlarmConfig(
            id: 'alarm-t108',
            hour: 6,
            minute: 30,
            mode: AlarmMode.normal,
            subjectRule: AlarmSubjectRule.fixedSubject,
            subjectCode: 'math',
          ),
        );
        await guestVm.completeOnboardingAsLater(alarmOnly: false);

        final PersonalFlowViewModel personalVm = PersonalFlowViewModel(
          authGateway: DebugFixtureAuthGateway(),
          repository: DebugFixturePersonalFlowRepository(),
          cameraGateway: const _T108NoopCamera(),
          draftStore: OfflineTextDraftStore(store: store),
        );
        await personalVm.initialize();
        final StudyFocusViewModel studyVm = StudyFocusViewModel(
          repository: LocalStudyFocusRepository(store: store),
          bridge: const UnboundStudyFocusBridge(),
          enablePeriodicTicker: false,
          nowProvider: () => DateTime(2026, 12, 4, 8, 30),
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
              communityRepository: DebugFixtureCommunityRepository(),
              arenaViewModel: SoloArenaViewModel(enableRoundTimer: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Sang tab Quán Cafe -> chạm thẳng nút Tìm & Vào phòng học bạn bè
        await tester.tap(find.byKey(const ValueKey<String>('nav-cafe')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-open-friend-rooms')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-open-friend-rooms')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('study-community-hub-sheet')),
          findsOneWidget,
        );

        // Tìm theo tên/mã phòng PHY11A trong ô search công khai
        await tester.enterText(
          find.byKey(const ValueKey<String>('community-room-search-input')),
          'PHY11A',
        );
        await tester.pumpAndSettle();
        expect(find.text('Ôn Dao động cơ nâng cao'), findsOneWidget);
        expect(find.text('Cày đề Đạo hàm & Hàm số 11'), findsNothing);

        // Join phòng tìm được -> tự nhảy thẳng vào StudySpace nhánh Học cùng bạn
        final Finder joinBtn =
            find.byKey(const ValueKey<String>('community-join-room_vat_ly_11'));
        await tester.ensureVisible(joinBtn);
        await tester.tap(joinBtn);
        await tester.pumpAndSettle();

        expect(find.textContaining('Học cùng bạn'), findsWidgets);
        expect(find.text('Về Quán Cafe'), findsOneWidget);

        // Bấm quay lại -> trả về đúng tab Quán Cafe (không văng về Hôm nay)
        await tester.tap(find.byKey(const ValueKey<String>('study-space-back')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('cafe-hub-screen')), findsOneWidget);
      },
    );

    testWidgets(
      'TC-02: MindClockApp mặc định cấp SoloArenaViewModel để mở Đấu trường từ Quán Cafe',
      (WidgetTester tester) async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final GuestWorkspaceRepository repo =
            GuestWorkspaceRepository(store: store);
        await repo.save(
          (await repo.load()).copyWith(
            onboardingCompleted: true,
            profile: const StudyProfile(
              alias: 'Gia Huy',
              gradeLevel: 'Lớp 12',
              selectedSubjectCodes: <String>['math'],
              goalLabel: 'ĐGNL',
            ),
          ),
        );

        await tester.pumpWidget(
          MindClockApp(
            repository: repo,
            alarmScheduler: const UnboundAlarmSchedulerService(),
            authGateway: DebugFixtureAuthGateway(),
            personalRepository: DebugFixturePersonalFlowRepository(),
            communityRepository: DebugFixtureCommunityRepository(),
            pvpGateway: DebugFixturePvpGateway(),
            studyAiGateway: const DebugFixtureStudyAiGateway(),
            cafeNpcGateway: const DebugFixtureCafeNpcGateway(),
            cameraGateway: const _T108NoopCamera(),
            draftStore: OfflineTextDraftStore(store: store),
            studyFocusBridge: const UnboundStudyFocusBridge(),
            enableStudyTicker: false,
            studyNowProvider: () => DateTime(2026, 12, 4, 9, 0),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('nav-cafe')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-open-arena-from-cafe')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-open-arena-from-cafe')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('arena-hub-scroll')),
          findsOneWidget,
        );
      },
    );

    test('TC-03: CafeAssetCacheService phân giải Asset ID chuẩn, evict theo tag & trim pool thoại', () async {
      expect(
        CafeAssetCacheService.resolveAssetPath('map:cafe-main'),
        'assets/cafe_v2/maps/cafe-main.png',
      );
      expect(
        CafeAssetCacheService.resolveAssetPath('hero:an-nhien'),
        'assets/cafe_v2/characters/an-nhien/idle-0.png',
      );
      expect(
        CafeAssetCacheService.resolveAssetPath('hero:anh-khoa-it:walk:2'),
        'assets/cafe_v2/characters/anh-khoa-it/walk-2.png',
      );
      expect(
        CafeAssetCacheService.resolveAssetPath('boss:boss-dao-ham'),
        'assets/cafe_v2/characters/boss-dao-ham/idle-0.png',
      );
      expect(
        CafeAssetCacheService.resolveAssetPath('item:battle-cold-brew'),
        'assets/cafe_v2/items/battle-cold-brew.png',
      );
      expect(
        CafeAssetCacheService.resolveAssetPath('badge:hoc_ba_chuyen_sau'),
        'assets/cafe_v2/badges/hoc_ba_chuyen_sau.png',
      );
      expect(
        CafeAssetCacheService.resolveAssetPath('companion:study-corner.webp'),
        'assets/companions/study-corner.webp',
      );
      expect(CafeAssetCacheService.resolveAssetPath('map:../etc/passwd'), isNull);
      expect(CafeAssetCacheService.resolveAssetPath('unknown:abc'), isNull);

      final List<String> evicted = <String>[];
      int liveCleared = 0;
      final CafeAssetCacheService cache = CafeAssetCacheService(
        evictImageOverride: (String p) {
          evicted.add(p);
          return true;
        },
        clearLiveImagesOverride: () => liveCleared += 1,
      );

      cache.trackAsset(tag: CafeAssetCacheService.tagStudyRoom, assetIdOrPath: 'companion:study-corner.webp');
      cache.trackAsset(tag: CafeAssetCacheService.tagStudyRoom, assetIdOrPath: 'map:solo-study-room');
      cache.trackAsset(tag: CafeAssetCacheService.tagArenaMatch, assetIdOrPath: 'boss:boss-dao-ham');

      expect(cache.trackedCount(CafeAssetCacheService.tagStudyRoom), 2);
      expect(cache.trackedCount(CafeAssetCacheService.tagArenaMatch), 1);

      final int removedStudy = cache.cleanSessionCache(
        tag: CafeAssetCacheService.tagStudyRoom,
        releaseLiveImages: true,
        trimDialogue: false,
      );
      expect(removedStudy, 2);
      expect(evicted, contains('assets/companions/study-corner.webp'));
      expect(evicted, contains('assets/cafe_v2/maps/solo-study-room.png'));
      expect(cache.trackedCount(CafeAssetCacheService.tagStudyRoom), 0);
      expect(cache.trackedCount(CafeAssetCacheService.tagArenaMatch), 1);
      expect(liveCleared, 1);

      // Idempotent khi gọi lại
      expect(
        cache.cleanSessionCache(tag: CafeAssetCacheService.tagStudyRoom, trimDialogue: false),
        0,
      );

      // Kiểm tra trimAfterTurn dọn bớt pool thoại cũ khi > maxEntries
      final CafeRealtimeDialogueService dlg = CafeRealtimeDialogueService.instance;
      dlg.clearCacheForTest();
      const CafeNpcProfile npc = CafeNpcProfile(
        npcId: 'minh-barista',
        name: 'Minh Barista',
        category: 'service',
        zone: 'barista_jukebox',
        speechRegister: 'mình - bạn',
        signatureMotif: 'chime',
        defaultExpression: 'happy',
        defaultGesture: 'wave',
      );
      for (int i = 0; i < 6; i++) {
        await dlg.prewarmScenarios(
          gateway: const DebugFixtureCafeNpcGateway(),
          npcId: npc.npcId,
          subjectCode: 'S$i',
          scenarios: const <String>['cafe_greeting'],
        );
      }
      final int trimmed = dlg.trimAfterTurn(maxEntries: 2);
      expect(trimmed, greaterThanOrEqualTo(3));
      dlg.clearCacheForTest();
    });

    testWidgets(
      'TC-04: Lưu phiên học trên StudySpaceScreen tự động dọn cache phòng học tag study_room',
      (WidgetTester tester) async {
        final CafeAssetCacheService svc = CafeAssetCacheService.instance;
        svc.clearForTest();
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final GuestWorkspaceViewModel guestVm = GuestWorkspaceViewModel(
          repository: GuestWorkspaceRepository(store: store),
          alarmScheduler: const UnboundAlarmSchedulerService(),
          nowProvider: () => DateTime(2026, 12, 4, 9, 30),
        );
        await guestVm.initialize();

        DateTime clock = DateTime(2026, 12, 4, 9, 30);
        final StudyFocusViewModel studyVm = StudyFocusViewModel(
          repository: LocalStudyFocusRepository(store: store),
          bridge: const UnboundStudyFocusBridge(),
          aiGateway: const DebugFixtureStudyAiGateway(),
          enablePeriodicTicker: false,
          nowProvider: () => clock,
        );
        await studyVm.initialize(ownerScopeKey: 'user:t108');
        await studyVm.setAccountAuthenticated(true, gradeLevel: 'Lớp 11');

        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: StudySpaceScreen(
              guestViewModel: guestVm,
              studyViewModel: studyVm,
              communityRepository: DebugFixtureCommunityRepository(),
              mediaPickerGateway: null,
              onClose: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Bắt đầu phiên học AI -> companion:study-corner.webp được track trong tagStudyRoom
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('study-start-button')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('study-start-button')),
        );
        await tester.pumpAndSettle();
        expect(svc.trackedCount(CafeAssetCacheService.tagStudyRoom), greaterThan(0));

        // Kết thúc phiên -> bấm Lưu phiên học -> cache phòng học được clean về 0
        clock = clock.add(const Duration(minutes: 6));
        await studyVm.finishSession(early: false);
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('study-save-session-button')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('study-save-session-button')),
        );
        await tester.pumpAndSettle();

        expect(svc.trackedCount(CafeAssetCacheService.tagStudyRoom), 0);
      },
    );
  });
}
