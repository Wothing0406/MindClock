import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_community_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/models/commitment_group_models.dart';
import 'package:mindclock_app/domain/models/community_models.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/diagnostic_question_bank.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_game_settings_panel.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_hub_screen.dart';
import 'package:mindclock_app/ui/features/community/views/commitment_group_screen.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/diagnostic_practice_sheet.dart';

class _FlakyGroupRepository extends DebugFixtureCommunityRepository {
  bool shouldFail = true;

  @override
  Future<CommitmentGroupHub> fetchCommitmentGroupHub() async {
    if (shouldFail) {
      throw Exception('network_offline');
    }
    return const CommitmentGroupHub(
      groups: <CommitmentGroupDetail>[
        CommitmentGroupDetail(
          groupId: 'grp_t152',
          groupCode: 'CHILL9',
          name: 'Nhóm Học Chill 12A',
          ownerId: 'u_1',
          maxMembers: 4,
          isOwner: true,
          isPrimary: true,
          pet: CommitmentPetSummary(
            keyName: 'mam',
            name: 'Mầm Sáng',
            stage: 2,
            stageLabelVi: 'Chồi khỏe',
            totalCareDays: 5,
            currentStreakDays: 5,
            bestStreakDays: 8,
            todayCareCount: 2,
            memberCount: 2,
            allMembersDoneToday: true,
            totalXp: 120,
            nextStageXp: 240,
            progressionVersion: 'pet-v1',
          ),
          members: <CommitmentGroupMemberItem>[
            CommitmentGroupMemberItem(
              userId: 'u_1',
              alias: 'Long Nguyễn Học Bá Chuỗi Dài Siêu Cấp Lớp 12A1',
              avatarId: 'avatar_sunrise',
              role: 'owner',
              isSelf: true,
            ),
            CommitmentGroupMemberItem(
              userId: 'u_2',
              alias: 'Lan Anh',
              avatarId: 'avatar_forest',
              role: 'member',
              isSelf: false,
            ),
          ],
          pendingRequests: <CommitmentJoinRequestItem>[],
        ),
      ],
      incomingInvites: <CommitmentGroupInviteItem>[],
      membershipLimit: 3,
    );
  }

  @override
  Future<List<PublicStudentProfile>> fetchFriends() async =>
      const <PublicStudentProfile>[];
}

class _SlowRecordingScheduler extends UnboundAlarmSchedulerService {
  int callCount = 0;

  @override
  bool get isOsBridgeConnected => true;

  @override
  Future<AlarmScheduleResult> scheduleAlarm(AlarmConfig alarm) async {
    callCount += 1;
    await Future<void>.delayed(const Duration(milliseconds: 90));
    return const AlarmScheduleResult(
      status: AlarmSyncStatus.scheduledReady,
      errorCode: AlarmBridgeErrorCode.ok,
      messageVi: 'Đã đặt chuông.',
      permissionSnapshot: AlarmPermissionSnapshot(
        isOsBridgeConnected: true,
        exactAlarm: OsPermissionState.granted,
        notifications: OsPermissionState.granted,
        fullScreenIntent: OsPermissionState.granted,
      ),
      scheduledNextEpochMillis: 1796756400000,
    );
  }
}

Future<GuestWorkspaceViewModel> _buildTestWorkspaceVm() async {
  final GuestWorkspaceViewModel vm = GuestWorkspaceViewModel(
    repository: GuestWorkspaceRepository(store: InMemoryKeyValueStore()),
    alarmScheduler: const UnboundAlarmSchedulerService(),
  );
  await vm.initialize();
  await vm.saveStudyProfile(
    const StudyProfile(
      alias: 'Long 12A',
      gradeLevel: 'Lớp 12',
      selectedSubjectCodes: <String>['TOAN', 'VAT_LY'],
    ),
  );
  return vm;
}

void main() {
  test(
    'T152.1: Nested parenthesis technical header from screenshot cleans to 100% natural Vietnamese',
    () {
      const String leakedTopic =
          'Chuyên đề: Vectơ và hệ trục tọa độ trong không gian Oxyz (Thông hiểu – Vận dụng (7,0 – 8,5 điểm · Bám sát bài đang học trên lớp)) · '
          'Nguồn: Gemini AI Thời Gian Thực (gemini-flash-lite-latest) · Khuôn mẫu VNHSGE-TOAN-G12-VECTO_KHONG_GIAN';
      final DiagnosticQuestion parsed = DiagnosticQuestion.fromQd764Json(
        <String, dynamic>{
          'questionId': 'q_t152_nested',
          'subject': 'TOAN',
          'examPart': 1,
          'examPartLabelVi': 'PHẦN 1 · MULTIPLE_CHOICE',
          'questionFormat': 'MULTIPLE_CHOICE',
          'topic': 'vecto_khong_gian',
          'topicTitleVi': leakedTopic,
          'stem': 'Cho điểm A(2; -1; 3) trong không gian Oxyz.',
          'options': <String>['(2; -1; 0)', '(0; -1; 3)', '(2; 0; 3)', '(0; 0; 3)'],
          'correctIndex': 0,
        },
      );

      expect(parsed.cleanPartHeaderVi, 'PHẦN I · CHỌN 1 ĐÁP ÁN');
      expect(
        parsed.cleanTopicHeaderVi,
        'Vectơ và hệ trục tọa độ trong không gian Oxyz',
      );
      expect(parsed.cleanTopicHeaderVi.contains('('), isFalse);
      expect(parsed.cleanTopicHeaderVi.contains(')'), isFalse);
      expect(parsed.cleanTopicHeaderVi.contains('Gemini'), isFalse);
      expect(parsed.cleanTopicHeaderVi.contains('VNHSGE'), isFalse);
    },
  );

  testWidgets(
    'T152.2: DiagnosticPracticeSheet handles Empty State -> Reload, Offline Error Banner -> Retry, and Zero Fake Peers',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final GuestWorkspaceViewModel vm = await _buildTestWorkspaceVm();
      bool failNetwork = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: DiagnosticPracticeSheet(
              workspaceViewModel: vm,
              initialOverrideQuestions: const <DiagnosticQuestion>[],
              onlineExamFetcher: ({
                required String subjectCode,
                required String gradeLevel,
                required int playerLevel,
                required List<String> weakTopics,
                required bool timedExam,
              }) async {
                if (failNetwork) {
                  throw Exception('api_timeout');
                }
                return <String, dynamic>{
                  'questions': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'questionId': 'q_online_ok',
                      'subject': 'TOAN',
                      'examPart': 1,
                      'questionFormat': 'MULTIPLE_CHOICE',
                      'topic': 'ham_so',
                      'topicTitleVi': 'Đạo hàm và chiều biến thiên',
                      'stem': 'Đạo hàm của hàm số y = x^2 tại x = 3 bằng bao nhiêu?',
                      'options': <String>['6', '3', '9', '12'],
                      'correctIndex': 0,
                    },
                  ],
                };
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Empty state card renders cleanly with Reload button
      expect(
        find.byKey(const ValueKey<String>('diagnostic-empty-state-card')),
        findsOneWidget,
      );
      // 2. Offline fallback banner renders with Retry button
      expect(
        find.byKey(const ValueKey<String>('diagnostic-offline-fallback-banner')),
        findsOneWidget,
      );

      // Tap Reload on empty state -> loads local backup questions immediately
      await tester.tap(
        find.byKey(const ValueKey<String>('diagnostic-empty-reload-btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('diagnostic-empty-state-card')),
        findsNothing,
      );

      // Recover network & tap Retry on offline banner -> banner disappears
      failNetwork = false;
      await tester.tap(
        find.byKey(const ValueKey<String>('diagnostic-retry-online-btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('diagnostic-offline-fallback-banner')),
        findsNothing,
      );

      // Complete the 1-question exam -> summary has ZERO fake peers
      final Finder opt0 =
          find.byKey(const ValueKey<String>('diagnostic-option-0'));
      await tester.ensureVisible(opt0);
      await tester.pumpAndSettle();
      await tester.tap(opt0);
      await tester.pumpAndSettle();
      final Finder nextBtn =
          find.byKey(const ValueKey<String>('diagnostic-next-btn'));
      await tester.ensureVisible(nextBtn);
      await tester.pumpAndSettle();
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('diagnostic-race-leaderboard-card')),
        findsOneWidget,
      );
      expect(find.textContaining('Minh Khoa'), findsNothing);
      expect(find.textContaining('Bảo Ngọc'), findsNothing);
      expect(find.textContaining('Gia Huy'), findsNothing);
      expect(find.textContaining('Thảo Vy'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'T152.3: CommitmentGroupScreen distinguishes Error State from Empty State, has zero fake member scores, and debounces rapid alarm taps',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final _FlakyGroupRepository repo = _FlakyGroupRepository();
      final _SlowRecordingScheduler scheduler = _SlowRecordingScheduler();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: CommitmentGroupScreen(
            repository: repo,
            alarmScheduler: scheduler,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // When API throws, show Error Card (NOT Empty Hero!)
      expect(
        find.byKey(const ValueKey<String>('group-screen-error-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('group-screen-empty-hero')),
        findsNothing,
      );

      // Recover API and tap Retry
      repo.shouldFail = false;
      await tester.tap(
        find.byKey(const ValueKey<String>('group-retry-load-btn')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('group-screen-error-card')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('group-screen-hero-card')),
        findsOneWidget,
      );

      // Scroll to schedule card: verify zero fake scores & dead buttons when no exam callback provided
      final Finder scheduleBtn =
          find.byKey(const ValueKey<String>('group-schedule-alarm-btn'));
      await tester.scrollUntilVisible(
        scheduleBtn,
        180.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(scheduleBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('s/câu'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('group-open-race-exam-btn')),
        findsNothing,
      );

      // Rapid double-tap on schedule button -> debounced to 1 call
      await tester.tap(scheduleBtn);
      await tester.pump(const Duration(milliseconds: 10));
      await tester.tap(scheduleBtn, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 150));
      expect(scheduler.callCount, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'T152.4: CafeHubScreen and CafeGameSettingsPanel contain zero technical jargon (FPS, BGM, SFX, 3 bus, Reduce Motion, 16:9) at 320dp',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      CafeGraphicsSettings settings = const CafeGraphicsSettings();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  SizedBox(
                    height: 360,
                    child: CafeHubScreen(
                      cafeSettings: settings,
                      onUpdateCafeSettings: (CafeGraphicsSettings next) {
                        settings = next;
                      },
                    ),
                  ),
                  CafeGameSettingsPanel(
                    settings: settings,
                    onChanged: (CafeGraphicsSettings next) {
                      settings = next;
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final String banned in const <String>[
        'FPS',
        'BGM',
        'SFX',
        '3 bus',
        'Reduce Motion',
        '16:9',
        'Cache',
      ]) {
        expect(
          find.textContaining(banned),
          findsNothing,
          reason: 'UI must not expose technical label "$banned"',
        );
      }
      expect(tester.takeException(), isNull);
    },
  );
}
