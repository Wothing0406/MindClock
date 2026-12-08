import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_community_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/models/commitment_group_models.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/diagnostic_question_bank.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/community/views/commitment_group_screen.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/diagnostic_practice_sheet.dart';

class _RecordingAlarmScheduler extends UnboundAlarmSchedulerService {
  final List<AlarmConfig> scheduled = <AlarmConfig>[];

  @override
  bool get isOsBridgeConnected => true;

  @override
  Future<AlarmScheduleResult> scheduleAlarm(AlarmConfig alarm) async {
    scheduled.add(alarm);
    return const AlarmScheduleResult(
      status: AlarmSyncStatus.scheduledReady,
      errorCode: AlarmBridgeErrorCode.ok,
      messageVi: 'Android đã xác nhận lập lịch báo thức.',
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

class _SeededGroupCommunityRepository extends DebugFixtureCommunityRepository {
  @override
  Future<CommitmentGroupHub> fetchCommitmentGroupHub() async {
    const CommitmentGroupDetail detail = CommitmentGroupDetail(
      groupId: 'grp_alpha_12',
      groupCode: 'MC12A1',
      name: 'Tổ Đội Toán Lý 12A1',
      ownerId: 'u_me',
      isOwner: true,
      isPrimary: true,
      maxMembers: 4,
      pet: CommitmentPetSummary(
        keyName: 'mam',
        name: 'Mầm Lửa',
        stage: 2,
        stageLabelVi: 'Chồi khỏe',
        totalCareDays: 8,
        currentStreakDays: 8,
        bestStreakDays: 8,
        todayCareCount: 1,
        memberCount: 3,
        allMembersDoneToday: false,
        totalXp: 160,
        nextStageXp: 240,
        progressionVersion: 'pet-v1',
      ),
      members: <CommitmentGroupMemberItem>[
        CommitmentGroupMemberItem(
          userId: 'u_me',
          alias: 'Long 12A1',
          avatarId: 'avatar_sunrise',
          role: 'owner',
          isSelf: true,
        ),
        CommitmentGroupMemberItem(
          userId: 'u_2',
          alias: 'Minh Khoa',
          avatarId: 'avatar_forest',
          role: 'member',
          isSelf: false,
        ),
        CommitmentGroupMemberItem(
          userId: 'u_3',
          alias: 'Bảo Ngọc',
          avatarId: 'avatar_ocean',
          role: 'member',
          isSelf: false,
        ),
      ],
      pendingRequests: <CommitmentJoinRequestItem>[],
    );
    return const CommitmentGroupHub(
      groups: <CommitmentGroupDetail>[detail],
      incomingInvites: <CommitmentGroupInviteItem>[],
      membershipLimit: 3,
    );
  }
}

Future<GuestWorkspaceViewModel> _buildGuestVm() async {
  final InMemoryKeyValueStore store = InMemoryKeyValueStore();
  final GuestWorkspaceViewModel gvm = GuestWorkspaceViewModel(
    repository: GuestWorkspaceRepository(store: store),
    alarmScheduler: const UnboundAlarmSchedulerService(),
  );
  await gvm.initialize();
  await gvm.saveStudyProfile(
    const StudyProfile(
      alias: 'Long 12A1',
      gradeLevel: 'Lớp 12',
      selectedSubjectCodes: <String>['TOAN', 'VAT_LY'],
    ),
  );
  return gvm;
}

void main() {
  test(
    'T151.1: DiagnosticQuestionBank builds 12 and 22 unique 3-part questions and cleans all legacy jargon',
    () {
      final List<DiagnosticQuestion> set12 =
          DiagnosticQuestionBank.questionsFor(
        gradeBand: 'Lớp 12',
        subjectCode: 'TOAN',
        limit: 12,
      );
      final List<DiagnosticQuestion> set22 =
          DiagnosticQuestionBank.questionsFor(
        gradeBand: 'Lớp 12',
        subjectCode: 'TOAN',
        limit: 22,
      );
      expect(set12.length, 12);
      expect(set22.length, 22);
      expect(set22.map((DiagnosticQuestion q) => q.id).toSet().length, 22);
      expect(
        set22.where((DiagnosticQuestion q) => q.examPart == 1).length,
        12,
      );
      expect(
        set22.where((DiagnosticQuestion q) => q.examPart == 2).length,
        4,
      );
      expect(
        set22.where((DiagnosticQuestion q) => q.examPart == 3).length,
        6,
      );

      final DiagnosticQuestion parsed = DiagnosticQuestion.fromQd764Json(
        <String, dynamic>{
          'questionId': 'legacy_jargon_q',
          'subject': 'TOAN',
          'examPart': 1,
          'examPartLabelVi': 'PHẦN 1 · MULTIPLE_CHOICE',
          'questionFormat': 'MULTIPLE_CHOICE',
          'topic': 'vecto_khong_gian',
          'topicTitleVi':
              'Chuyên đề: Vectơ và hệ trục tọa độ trong không gian Oxyz (Thông hiểu – Vận dụng) · Nguồn: Gemini AI Thời Gian Thực (gemini-flash-lite-latest) · Khuôn mẫu VNHSGE-TOAN-G12',
          'stem':
              'Trong không gian Oxyz, cho điểm A(1; 2; 3). Hình chiếu của A lên mặt phẳng (Oxy) là:',
          'options': <String>['(1; 2; 0)', '(0; 0; 3)', '(1; 0; 3)', '(0; 2; 3)'],
          'correctIndex': 0,
        },
      );
      expect(parsed.cleanPartHeaderVi.contains('MULTIPLE_CHOICE'), isFalse);
      expect(parsed.cleanTopicHeaderVi.contains('Gemini'), isFalse);
      expect(parsed.cleanTopicHeaderVi.contains('VNHSGE'), isFalse);
      expect(parsed.cleanTopicHeaderVi.contains('Nguồn:'), isFalse);
      expect(parsed.cleanTopicHeaderVi.contains('Thông hiểu'), isFalse);
      expect(parsed.effectiveDiagramKind, 'space_oxyz');
    },
  );

  testWidgets(
    'T151.2: DiagnosticPracticeSheet purges technical jargon, renders vector diagram, switches 12/22 scale, and shows Race Leaderboard',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(520, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final GuestWorkspaceViewModel gvm = await _buildGuestVm();
      DateTime fakeNow = DateTime(2026, 12, 8, 19, 30, 0);

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: DiagnosticPracticeSheet(
              workspaceViewModel: gvm,
              initialSubjectCode: 'TOAN',
              nowProvider: () => fakeNow,
              onlineExamFetcher: ({
                required String subjectCode,
                required String gradeLevel,
                required int playerLevel,
                required List<String> weakTopics,
                required bool timedExam,
              }) async {
                return <String, dynamic>{
                  'questions': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'questionId': 't151_oxyz_1',
                      'subject': 'TOAN',
                      'examPart': 1,
                      'examPartLabelVi': 'PHẦN 1 · MULTIPLE_CHOICE',
                      'questionFormat': 'MULTIPLE_CHOICE',
                      'topic': 'vecto_khong_gian',
                      'topicTitleVi':
                          'Vectơ và hệ trục tọa độ trong không gian Oxyz (Thông hiểu – Vận dụng) · Nguồn: Gemini AI Thời Gian Thực · Khuôn mẫu VNHSGE-TOAN-G12',
                      'stem':
                          'Trong không gian Oxyz, hình chiếu vuông góc của A(3; -2; 5) lên mặt phẳng (Oxy) là:',
                      'options': <String>[
                        'M(3; -2; 0)',
                        'N(0; 0; 5)',
                        'P(3; 0; 5)',
                        'Q(0; -2; 5)',
                      ],
                      'correctIndex': 0,
                      'solutionRevealed': true,
                      'optionDiagnosticsVi': <String>[
                        'Chính xác: chiếu lên (Oxy) thì z = 0.',
                        'Nhầm với trục Oz.',
                        'Nhầm với (Oxz).',
                        'Nhầm với (Oyz).',
                      ],
                      'solution': <String, dynamic>{
                        'stepByStepVi': <String>['Giữ nguyên x, y và đặt z = 0.'],
                        'keyFormulaVi': 'A(x; y; z) -> M(x; y; 0) trên (Oxy)',
                      },
                    },
                  ],
                };
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Verify zero jargon on screen
      expect(find.textContaining('MULTIPLE_CHOICE'), findsNothing);
      expect(find.textContaining('Gemini'), findsNothing);
      expect(find.textContaining('VNHSGE'), findsNothing);
      expect(find.textContaining('Khuôn mẫu'), findsNothing);
      expect(find.textContaining('QĐ 764'), findsNothing);

      // Verify live Speed & Score Pacing bar + Vector Oxyz Diagram Card
      expect(
        find.byKey(const ValueKey<String>('diagnostic-race-pacing-bar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('diagnostic-question-diagram-card')),
        findsOneWidget,
      );

      // Verify 12 & 22 scale chips exist
      expect(
        find.byKey(const ValueKey<String>('exam-scale-chip-12')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('exam-scale-chip-22')),
        findsOneWidget,
      );

      // Answer the question and finish to verify Race Leaderboard card
      fakeNow = fakeNow.add(const Duration(seconds: 12));
      final Finder opt0 = find.byKey(const ValueKey<String>('diagnostic-option-0'));
      await tester.ensureVisible(opt0);
      await tester.tap(opt0);
      await tester.pump(const Duration(milliseconds: 80));

      final Finder nextBtn = find.byKey(const ValueKey<String>('diagnostic-next-btn'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.byKey(const ValueKey<String>('diagnostic-post-exam-review-screen')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('diagnostic-race-leaderboard-card')),
        findsOneWidget,
      );
      expect(
        find.textContaining('TỐC ĐỘ & KẾT QUẢ LƯỢT NÀY'),
        findsOneWidget,
      );
      expect(find.textContaining('Minh Khoa'), findsNothing);
    },
  );

  testWidgets(
    'T151.3: CommitmentGroupScreen schedules Group Study Alarm via AlarmSchedulerService, tracks check-in race, and separates Personal vs Group Streak',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(520, 1180);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final _RecordingAlarmScheduler alarmScheduler = _RecordingAlarmScheduler();
      int openedRaceExamCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: CommitmentGroupScreen(
            repository: _SeededGroupCommunityRepository(),
            alarmScheduler: alarmScheduler,
            onOpenGroupRaceExam: () => openedRaceExamCount += 1,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      expect(
        find.byKey(const ValueKey<String>('group-study-schedule-card')),
        findsOneWidget,
      );

      // Select 20:30 & Vật lí, then schedule group alarm
      final Finder time2030 =
          find.byKey(const ValueKey<String>('group-time-chip-2030'));
      await tester.scrollUntilVisible(
        time2030,
        180.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(time2030);
      await tester.pump(const Duration(milliseconds: 50));

      final Finder subjLy =
          find.byKey(const ValueKey<String>('group-subj-chip-VAT_LY'));
      await tester.scrollUntilVisible(
        subjLy,
        180.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(subjLy);
      await tester.pump(const Duration(milliseconds: 50));

      final Finder scheduleBtn =
          find.byKey(const ValueKey<String>('group-schedule-alarm-btn'));
      await tester.scrollUntilVisible(
        scheduleBtn,
        180.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(scheduleBtn);
      await tester.pump(const Duration(milliseconds: 80));

      expect(alarmScheduler.scheduled.length, 1);
      final AlarmConfig cfg = alarmScheduler.scheduled.first;
      expect(cfg.id, 'group_study_grp_alpha_12');
      expect(cfg.hour, 20);
      expect(cfg.minute, 30);
      expect(cfg.mode, AlarmMode.challenge);
      expect(cfg.subjectCode, 'VAT_LY');
      expect(
        find.byKey(const ValueKey<String>('group-alarm-sync-status-pill')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Đã đặt chuông lúc 20:30'),
        findsOneWidget,
      );

      // Mở bộ đề đua nhóm -> kích hoạt callback thật
      final Finder openRaceExamBtn =
          find.byKey(const ValueKey<String>('group-open-race-exam-btn'));
      await tester.scrollUntilVisible(
        openRaceExamBtn,
        180.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(openRaceExamBtn);
      await tester.pump(const Duration(milliseconds: 80));

      expect(openedRaceExamCount, 1);

      // Scroll down to verify Personal vs Group Streak rules card in ListView
      final Finder streakRulesCard =
          find.byKey(const ValueKey<String>('group-streak-rules-card'));
      await tester.scrollUntilVisible(
        streakRulesCard,
        220.0,
        scrollable: find.byType(Scrollable).first,
      );
      expect(streakRulesCard, findsOneWidget);
      expect(
        find.textContaining('Quy Tắc Tách Bạch Chuỗi Cá Nhân & Chuỗi Nhóm'),
        findsOneWidget,
      );
    },
  );
}
