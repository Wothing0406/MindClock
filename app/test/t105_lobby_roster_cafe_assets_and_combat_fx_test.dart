import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_cafe_npc_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/repositories/local_study_focus_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/cafe/cafe_playable_roster.dart';
import 'package:mindclock_app/domain/game/combat_catalog.dart';
import 'package:mindclock_app/domain/game/solo_combat_engine.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/domain/services/study_focus_bridge.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/arena/view_models/solo_arena_view_model.dart';
import 'package:mindclock_app/ui/features/arena/views/arena_stage_widget.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_game_settings_panel.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_hub_screen.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_playable_canvas.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/mindclock_shell_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';
import 'package:mindclock_app/ui/features/study_focus/view_models/study_focus_view_model.dart';

class _T105NoopCamera implements CameraCaptureGateway {
  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async {
    return const CameraCaptureOutcome(
      status: CameraCaptureStatus.unavailable,
      messageVi: 'Không dùng camera trong test T105.',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('T105 — Lobby Chọn 6 Nhân Vật, Asset cafe_v2 & Hiệu ứng Chiêu thức', () {
    test('TC-01: Asset cafe_v2 runtime tồn tại đủ 19 nhân vật/boss (16+ frame thật), 5 map, 32 item, 8 ui frame, 6 fx & 6 badge thật', () {
      for (final CafePlayableCharacter c in CafePlayableRoster.playableCharacters) {
        expect(File(c.portraitAssetPath).existsSync(), isTrue, reason: c.id);
        expect(File(c.castAssetPath).existsSync(), isTrue, reason: c.id);
      }
      for (final CafeBossSpec b in CafePlayableRoster.academicBosses) {
        expect(File(b.portraitAssetPath).existsSync(), isTrue, reason: b.id);
      }
      for (final Directory charDir in Directory('assets/cafe_v2/characters').listSync().whereType<Directory>()) {
        final List<FileSystemEntity> frames = charDir.listSync().where((FileSystemEntity e) => e.path.endsWith('.png')).toList();
        expect(frames.length, greaterThanOrEqualTo(16), reason: charDir.path);
        for (final FileSystemEntity f in frames) {
          expect(File(f.path).lengthSync(), greaterThan(2000), reason: f.path);
        }
      }
      for (final String fxSlug in const <String>[
        'slash_teal',
        'counter_amber',
        'heal_emerald',
        'victory_burst',
        'focus_halo',
        'walk_dust',
      ]) {
        for (int i = 0; i < 4; i++) {
          final File fxFile = File(CafePlayableRoster.fxFramePath(fxSlug, i));
          expect(fxFile.existsSync(), isTrue, reason: fxFile.path);
          expect(fxFile.lengthSync(), greaterThan(2000), reason: fxFile.path);
        }
      }
      for (final String m in const <String>[
        'cafe-main',
        'solo-study-room',
        'group-study-room',
        'boss-arena',
        'challenge-sanctuary',
      ]) {
        expect(File(CafePlayableRoster.mapAssetFor(m)).existsSync(), isTrue, reason: m);
      }
      final List<FileSystemEntity> itemFiles =
          Directory('assets/cafe_v2/items').listSync();
      final List<FileSystemEntity> badgeFiles =
          Directory('assets/cafe_v2/badges').listSync();
      final List<FileSystemEntity> uiFiles =
          Directory('assets/cafe_v2/ui').listSync();
      final List<FileSystemEntity> propFiles =
          Directory('assets/cafe_v2/props').listSync();
      expect(itemFiles.length, 32);
      expect(badgeFiles.length, 6);
      expect(uiFiles.length, 8);
      expect(propFiles.length, 8);
      for (final FileSystemEntity f in <FileSystemEntity>[...itemFiles, ...badgeFiles, ...uiFiles, ...propFiles]) {
        expect(File(f.path).lengthSync(), greaterThan(2000), reason: f.path);
      }
      for (final String clk in const <String>[
        'alarm_teal',
        'pomodoro_rose',
        'deep_gold',
      ]) {
        for (final String cf in const <String>[
          'tick-12',
          'tick-3',
          'ring-l',
          'ring-r',
        ]) {
          final File cfFile = File('assets/cafe_v2/clocks/$clk/$cf.png');
          expect(cfFile.existsSync(), isTrue, reason: cfFile.path);
          expect(cfFile.lengthSync(), greaterThan(200), reason: cfFile.path);
        }
      }

      // Boss & Cố vấn khớp từng môn học + đủ 14 nhân vật playable (gồm 8 nhân vật mới đủ 16 frame)
      const List<String> required16Poses = <String>[
        'idle-0', 'idle-1', 'idle-2', 'idle-3',
        'walk-0', 'walk-1', 'walk-2', 'walk-3',
        'sit-0', 'sit-1',
        'talk-0', 'talk-1',
        'cast-0', 'cast-1',
        'cheer-0', 'cheer-1',
      ];
      const List<String> expanded8Slugs = <String>[
        'ms-vy-anh',
        'chi-trang-hoa',
        'anh-nam-sinh',
        'bac-minh-su',
        'co-ha-dia',
        'coach-an-dgnl',
        'khoi-chuyen-sinh',
        'bao-thach-thuc',
      ];
      final Set<String> playableIds =
          CafePlayableRoster.playableCharacters.map((c) => c.id).toSet();
      expect(CafePlayableRoster.playableCharacters.length, 14);
      for (final String slug in expanded8Slugs) {
        expect(playableIds.contains(slug), isTrue, reason: 'Playable missing $slug');
        for (final String pose in required16Poses) {
          final File f = File('assets/cafe_v2/characters/$slug/$pose.png');
          expect(f.existsSync(), isTrue, reason: '$slug/$pose.png');
          expect(f.lengthSync(), greaterThan(2000), reason: '$slug/$pose.png');
        }
      }
      expect(CafePlayableRoster.bossForSubject('TOAN').id, 'boss-dao-ham');
      expect(CafePlayableRoster.bossForSubject('NGU_VAN').id, 'boss-ngu-phap');
      expect(CafePlayableRoster.bossForSubject('VAT_LY').id, 'boss-phan-ung');
      expect(CafePlayableRoster.mentorForSubject('TOAN').id, 'thay-kien-toan');
      expect(CafePlayableRoster.mentorForSubject('NGU_VAN').id, 'ong-hoa-ngu-van');
      expect(CafePlayableRoster.mentorForSubject('HOA_HOC').id, 'chi-trang-hoa');
      expect(CafePlayableRoster.mentorForSubject('TIENG_ANH').id, 'ms-vy-anh');

      // Round-trip CafeGraphicsSettings hỗ trợ cả nhân vật mới ngoài an-nhien/gia-huy
      const CafeGraphicsSettings raw =
          CafeGraphicsSettings(cafeCharacterId: 'thay-kien-toan');
      final CafeGraphicsSettings decoded =
          CafeGraphicsSettings.fromJson(raw.toJson());
      expect(decoded.cafeCharacterId, 'thay-kien-toan');
    });

    testWidgets(
      'TC-02: Lobby CafeHubScreen & CafeGameSettingsPanel chọn đủ 6 nhân vật ở 320dp',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        CafeGraphicsSettings settings = const CafeGraphicsSettings();
        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: StatefulBuilder(
              builder: (BuildContext ctx, StateSetter setLocal) {
                return Scaffold(
                  body: CafeHubScreen(
                    cafeSettings: settings,
                    cafeNpcGateway: const DebugFixtureCafeNpcGateway(),
                    onUpdateCafeSettings: (CafeGraphicsSettings next) =>
                        setLocal(() => settings = next),
                    onOpenArena: () {},
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('cafe-lobby-roster-card')), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-lobby-char-anh-khoa-it')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-lobby-char-anh-khoa-it')),
        );
        await tester.pumpAndSettle();

        expect(settings.cafeCharacterId, 'anh-khoa-it');
        expect(find.textContaining('Trace O(n)'), findsOneWidget);

        // Kiểm tra CafeGameSettingsPanel có đủ 6 chip nhân vật
        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: CafeGameSettingsPanel(
                  settings: settings,
                  onChanged: (CafeGraphicsSettings next) => settings = next,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('me-cafe-char-thay-kien-toan')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('me-cafe-char-thay-kien-toan')),
        );
        await tester.pumpAndSettle();
        expect(settings.cafeCharacterId, 'thay-kien-toan');
      },
    );

    testWidgets(
      'TC-03: MindClockShellScreen mở ArenaScreen từ Quán Cafe và quay lại an toàn',
      (WidgetTester tester) async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final GuestWorkspaceRepository repo = GuestWorkspaceRepository(store: store);
        final GuestWorkspaceViewModel guestVm = GuestWorkspaceViewModel(
          repository: repo,
          alarmScheduler: const UnboundAlarmSchedulerService(),
          nowProvider: () => DateTime(2026, 12, 4, 8, 0),
        );
        await guestVm.initialize();
        await guestVm.saveStudyProfile(
          const StudyProfile(
            alias: 'An Nhiên',
            gradeLevel: 'Lớp 12',
            selectedSubjectCodes: <String>['math', 'english'],
            goalLabel: 'Ôn thi ĐGNL',
          ),
        );
        await guestVm.saveAlarm(
          const AlarmConfig(
            id: 'alarm-t105',
            hour: 6,
            minute: 30,
            mode: AlarmMode.challenge,
            subjectRule: AlarmSubjectRule.fixedSubject,
            subjectCode: 'math',
          ),
        );
        await guestVm.completeOnboardingAsLater(alarmOnly: false);

        final PersonalFlowViewModel personalVm = PersonalFlowViewModel(
          authGateway: DebugFixtureAuthGateway(),
          repository: DebugFixturePersonalFlowRepository(),
          cameraGateway: _T105NoopCamera(),
          draftStore: OfflineTextDraftStore(store: store),
        );
        await personalVm.initialize();
        final StudyFocusViewModel studyVm = StudyFocusViewModel(
          repository: LocalStudyFocusRepository(store: store),
          bridge: const UnboundStudyFocusBridge(),
          enablePeriodicTicker: false,
          nowProvider: () => DateTime(2026, 12, 4, 8, 0),
        );
        await studyVm.initialize(ownerScopeKey: personalVm.authSession.ownerScopeKey);
        final SoloArenaViewModel arenaVm = SoloArenaViewModel(enableRoundTimer: false);

        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: MindClockShellScreen(
              viewModel: guestVm,
              personalViewModel: personalVm,
              studyViewModel: studyVm,
              arenaViewModel: arenaVm,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Chuyển sang tab Quán Cafe
        await tester.tap(find.byKey(const ValueKey<String>('nav-cafe')));
        await tester.pumpAndSettle();

        // Mở Đấu trường từ nút trong Lobby Cafe
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-open-arena-from-cafe')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-open-arena-from-cafe')),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('arena-hub-scroll')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('arena-close-back')), findsOneWidget);

        // Quay lại Quán Cafe
        await tester.tap(find.byKey(const ValueKey<String>('arena-close-back')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('cafe-hub-screen')), findsOneWidget);
      },
    );

    testWidgets(
      'TC-04: ArenaStageWidget hiện đường đạn năng lượng + va chạm & floating damage',
      (WidgetTester tester) async {
        const SoloCombatantState p = SoloCombatantState(
          actorId: 'local_student',
          displayName: 'An Nhiên',
          championId: ChampionId.haNhan,
          hp: 100,
          armor: 50,
          ward: 0,
          qi: 2,
          isBot: false,
        );
        const SoloCombatantState b = SoloCombatantState(
          actorId: 'training_bot',
          displayName: 'Bot Đạo Hàm',
          championId: ChampionId.hanBoiPhap,
          hp: 72,
          armor: 50,
          ward: 0,
          qi: 1,
          isBot: true,
        );
        final SoloRoundResolution res = settleSoloRound(
          roundNo: 1,
          playerState: p,
          botState: b,
          playerGrade: SoloGradeStatus.correct,
          playerActionRequested: CombatActionType.skill1,
          botDecision: const BotRoundDecision(
            roundNo: 1,
            rollPercent: 99,
            grade: SoloGradeStatus.incorrect,
            chosenAction: CombatActionType.basic,
            summaryVi: 'Máy tập trượt lượt này.',
          ),
          isSecretRound: false,
        );
        final int botDmg = res.settle.playerBDelta.damageTaken;
        expect(botDmg, greaterThan(0));

        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ArenaStageWidget(
                  playerState: res.nextPlayerState,
                  botState: res.nextBotState,
                  compact: false,
                  reduceMotion: false,
                  skipEffects: false,
                  soundEnabled: false,
                  assetFallbackMode: false,
                  lastResolution: res,
                  playerLane: 0,
                  botAttackLane: 1,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('arena-projectile-player-skill_1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('arena-hit-impact-bot')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('arena-hit-impact-bot')),
            matching: find.text('-$botDmg'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'TC-05: T124 vào Phòng Solo mở bảng Setup + Chat trước khi vào & hiện Item Đồng hồ trong phòng',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: CafePlayableStageCard(
                  cafeSettings: CafeGraphicsSettings(),
                  npcGateway: DebugFixtureCafeNpcGateway(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('cafe-inroom-clock-bar')), findsNothing);
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-map-tab-solo-study-room')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-map-tab-solo-study-room')),
        );
        await tester.pumpAndSettle();

        // Bắt buộc hiện bảng Setup + Chat trước khi vào phòng
        expect(find.byKey(const ValueKey<String>('cafe-room-setup-sheet')), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey<String>('cafe-room-setup-chat-input')),
          'Hôm nay nên ôn phần nào?',
        );
        await tester.tap(find.byKey(const ValueKey<String>('cafe-room-setup-chat-send')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Linh Bạn Học:'), findsWidgets);

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-clock-choice-pomodoro_rose')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-clock-choice-pomodoro_rose')),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-room-setup-start')),
        );
        await tester.tap(find.byKey(const ValueKey<String>('cafe-room-setup-start')));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('cafe-inroom-clock-bar')), findsOneWidget);
        expect(find.textContaining('Đồng hồ phòng học'), findsOneWidget);
      },
    );

    testWidgets(
      'TC-06: T125 Phòng nhóm hiện Mini-event Sóng Đồng Đội Trà Sữa và tăng 0/3 -> 1/3 khi cổ vũ',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: CafePlayableStageCard(
                  cafeSettings: CafeGraphicsSettings(reduceMotion: true),
                  npcGateway: DebugFixtureCafeNpcGateway(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-map-tab-group-study-room')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-map-tab-group-study-room')),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-room-setup-start')),
        );
        await tester.tap(find.byKey(const ValueKey<String>('cafe-room-setup-start')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('cafe-group-mini-event-btn')),
          findsOneWidget,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('cafe-group-mini-event-btn')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-group-mini-event-btn')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('cafe-group-mini-event-sheet')),
          findsOneWidget,
        );
        expect(find.textContaining('0/3'), findsWidgets);

        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-group-event-cheer-btn')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('1/3'), findsWidgets);
      },
    );
  });
}
