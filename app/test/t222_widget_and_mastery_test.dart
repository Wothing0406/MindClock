import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/method_channel_schedule_widget_bridge.dart';
import 'package:mindclock_app/domain/models/daily_todo_task.dart';
import 'package:mindclock_app/domain/models/learning_progress_models.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/schedule_widget_bridge.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/me_guest_screen.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/today_screen.dart';
import 'package:mindclock_app/ui/shared/mastery_readiness_card.dart';
import 'package:mindclock_app/ui/shared/mindclock_toast.dart';

class _SpyWidgetBridge extends ScheduleWidgetBridge {
  final List<String> syncedJsonPayloads = <String>[];
  final List<ScheduleWidgetSnapshot> snapshots = <ScheduleWidgetSnapshot>[];

  @override
  bool get isPlatformConnected => true;

  @override
  Future<void> syncWidgetSnapshot(ScheduleWidgetSnapshot snapshot) async {
    snapshots.add(snapshot);
    syncedJsonPayloads.add(jsonEncode(snapshot.toJson()));
  }

  @override
  Future<void> syncWidgetSnapshotJson(String snapshotJson) async {
    syncedJsonPayloads.add(snapshotJson);
  }

  @override
  Future<void> scheduleTaskReminder(DailyTodoTask task) async {}

  @override
  Future<void> cancelTaskReminder(String taskId) async {}
}

void _expectNoBannedJargon(String text) {
  final List<String> banned = <String>[
    'API',
    'LLM',
    'JSON',
    'RAG',
    'Elo',
    'FSRS',
    'LaTeX',
    'Prompt',
    'Token',
    'Debug',
    'Mock',
    'Fallback',
    'Schema',
    'Fine-tune',
  ];
  for (final String term in banned) {
    final RegExp pattern = RegExp('\\b${RegExp.escape(term)}\\b', caseSensitive: false);
    expect(
      pattern.hasMatch(text),
      isFalse,
      reason: 'Found banned technical term "$term" in student-facing copy: $text',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('T222 ScheduleWidgetBridge & native widget contract', () {
    test('MethodChannelScheduleWidgetBridge handles extended JSON and getInitialWidgetAction', () async {
      final List<MethodCall> calls = <MethodCall>[];
      String? pendingAction = 'open_study';
      const MethodChannel channel =
          MethodChannel(MethodChannelScheduleWidgetBridge.channelName);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
        calls.add(call);
        if (call.method == 'getInitialWidgetAction') {
          final String? out = pendingAction;
          pendingAction = null;
          return out;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      const MethodChannelScheduleWidgetBridge bridge =
          MethodChannelScheduleWidgetBridge(channel: channel);
      final String payload = jsonEncode(<String, dynamic>{
        'dateIso': '2027-01-02',
        'weekdayShortVi': 'TH 7',
        'dayNumberLabel': '2',
        'monthLabelVi': '02/01',
        'doneCount': 2,
        'totalCount': 4,
        'streakDays': 7,
        'masteryLabelVi': 'Vững kiến thức · Toán',
        'nextAlarmLabelVi': 'Chuông 05:30',
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'timeLabel': '07:00',
            'title': 'Toán',
            'categoryLabelVi': 'Chính khóa',
            'isDone': true,
          },
        ],
      });
      await bridge.syncWidgetSnapshotJson(payload);
      expect(calls.first.method, 'syncWidgetSnapshot');
      final Map<String, dynamic> sent = jsonDecode(
        (calls.first.arguments as Map<dynamic, dynamic>)['snapshotJson']
            as String,
      ) as Map<String, dynamic>;
      expect(sent['streakDays'], 7);
      expect(sent['masteryLabelVi'], 'Vững kiến thức · Toán');

      expect(await bridge.getInitialWidgetAction(), 'open_study');
      expect(await bridge.getInitialWidgetAction(), isNull);

      pendingAction = 'open_alarms';
      expect(await bridge.getInitialWidgetAction(), 'open_alarms');

      pendingAction = 'untrusted_route';
      expect(await bridge.getInitialWidgetAction(), isNull);
    });

    test('Android native widget Kotlin & XML meet T222 contract', () {
      const String providerPath =
          'android/app/src/main/kotlin/com/mindclock/app/MindClockScheduleWidgetProvider.kt';
      const String handlerPath =
          'android/app/src/main/kotlin/com/mindclock/app/ScheduleWidgetBridgeHandler.kt';
      const String mainActivityPath =
          'android/app/src/main/kotlin/com/mindclock/app/MainActivity.kt';
      const String layoutPath =
          'android/app/src/main/res/layout/mindclock_schedule_widget.xml';

      final String provider = File(providerPath).readAsStringSync();
      final String handler = File(handlerPath).readAsStringSync();
      final String mainActivity = File(mainActivityPath).readAsStringSync();
      final String layout = File(layoutPath).readAsStringSync();

      expect(provider.contains('[Done]'), isFalse);
      expect(provider.contains('"✓"'), isTrue);
      expect(provider.contains('streakDays'), isTrue);
      expect(provider.contains('Chuỗi '), isTrue);
      expect(provider.contains('masteryLabelVi'), isTrue);
      expect(provider.contains('nextAlarmLabelVi'), isTrue);
      expect(provider.contains('EXTRA_WIDGET_ACTION'), isTrue);
      expect(provider.contains('"open_study"'), isTrue);
      expect(provider.contains('"open_alarms"'), isTrue);

      expect(handler.contains('"getInitialWidgetAction"'), isTrue);
      expect(handler.contains('removeExtra(EXTRA_WIDGET_ACTION)'), isTrue);
      expect(mainActivity.contains('onNewIntent'), isTrue);
      expect(mainActivity.contains('captureIntentAction'), isTrue);

      expect(layout.contains('Vào bàn học'), isTrue);
      expect(layout.contains('Báo thức'), isTrue);
      expect(layout.contains('widget_btn_open_study'), isTrue);
      expect(layout.contains('widget_btn_open_alarms'), isTrue);
      expect(layout.contains('android:minHeight="44dp"'), isTrue);
    });
  });

  group('T222 MindClockToast & NotificationCenterSheet', () {
    testWidgets('MindClockToast displays warm themed snackbar and fires action', (WidgetTester tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                return ElevatedButton(
                  onPressed: () {
                    MindClockToast.show(
                      context,
                      'Đã lưu lịch học hôm nay.',
                      tone: MindClockToastTone.success,
                      actionLabel: 'Xem',
                      onAction: () => tapped = true,
                    );
                  },
                  child: const Text('Trigger'),
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Trigger'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('mindclock-toast-container')), findsOneWidget);
      expect(find.text('Đã lưu lịch học hôm nay.'), findsOneWidget);
      await tester.tap(find.text('Xem'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets('NotificationCenterSheet renders unread dot, badges, read actions, empty & error states', (WidgetTester tester) async {
      String? readId;
      bool readAll = false;
      bool retried = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: NotificationCenterSheet(
              initialItems: const <MindClockNotificationItem>[
                MindClockNotificationItem(
                  id: 'n1',
                  category: MindClockNotificationCategory.alarm,
                  titleVi: 'Báo thức 05:30 đã bật',
                  bodyVi: 'Chuông chạy trực tiếp trên máy.',
                  timeLabelVi: 'Hôm nay',
                ),
                MindClockNotificationItem(
                  id: 'n2',
                  category: MindClockNotificationCategory.achievement,
                  titleVi: 'Giữ chuỗi 5 ngày',
                  bodyVi: 'Tiếp tục nhịp học mỗi sáng nhé.',
                  timeLabelVi: 'Thành tích',
                  isRead: true,
                ),
              ],
              onMarkRead: (String id) => readId = id,
              onMarkAllRead: () => readAll = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('notif-unread-dot-n1')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('notif-unread-dot-n2')), findsNothing);
      expect(find.text('Báo thức'), findsOneWidget);
      expect(find.text('Thành tích'), findsWidgets);
      _expectNoBannedJargon('Báo thức 05:30 đã bật Chuông chạy trực tiếp trên máy.');

      await tester.tap(find.byKey(const ValueKey<String>('notif-item-n1')));
      await tester.pumpAndSettle();
      expect(readId, 'n1');
      expect(find.byKey(const ValueKey<String>('notif-unread-dot-n1')), findsNothing);

      // Re-open with unread item to verify mark all read
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: NotificationCenterSheet(
              key: const ValueKey<String>('sheet-2'),
              initialItems: const <MindClockNotificationItem>[
                MindClockNotificationItem(
                  id: 'n3',
                  category: MindClockNotificationCategory.study,
                  titleVi: 'Ôn 2 câu sai hôm nay',
                  bodyVi: 'Chỉ mất 3 phút.',
                  timeLabelVi: 'Gợi ý',
                ),
              ],
              onMarkAllRead: () => readAll = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('notif-mark-all-read-btn')));
      await tester.pumpAndSettle();
      expect(readAll, isTrue);

      // Empty state
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const Scaffold(
            body: NotificationCenterSheet(
              key: ValueKey<String>('sheet-empty'),
              initialItems: <MindClockNotificationItem>[],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('notif-empty-state')), findsOneWidget);

      // Error state
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: NotificationCenterSheet(
              key: const ValueKey<String>('sheet-err'),
              initialItems: const <MindClockNotificationItem>[],
              errorMessageVi: 'Không tải được thông báo lúc này.',
              onRetry: () => retried = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('notif-error-state')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('notif-retry-btn')));
      await tester.pumpAndSettle();
      expect(retried, isTrue);
    });
  });

  group('T222 MasteryReadinessCard & circadian guard', () {
    test('Challenge tiers, mastery bands, and NO coffee after 20:00', () {
      expect(MasteryReadinessData.challengeLevelForPercent(0, practiced: 0), 'Khởi động');
      expect(MasteryReadinessData.challengeLevelForPercent(50, practiced: 10), 'Vừa sức');
      expect(MasteryReadinessData.challengeLevelForPercent(75, practiced: 10), 'Nâng cao');
      expect(MasteryReadinessData.challengeLevelForPercent(92, practiced: 10), 'Chinh phục');

      for (final int hour in <int>[20, 21, 22, 23, 0, 1, 2, 3, 4]) {
        final String tip = MasteryReadinessData.buildKhoiPaceTip(
          hourOfDay: hour,
          masteryPercent: 70,
          openMistakesCount: 1,
        );
        expect(tip.toLowerCase().contains('cà phê'), isFalse,
            reason: 'Hour $hour must not suggest coffee: $tip');
        expect(tip.toLowerCase().contains('coffee'), isFalse);
        _expectNoBannedJargon(tip);
      }

      const LearningProgressLedger ledger = LearningProgressLedger(
        totalPracticed: 10,
        totalCorrect: 8,
        topics: <TopicMasteryRecord>[
          TopicMasteryRecord(
            topicId: 't1',
            topicTitleVi: 'Đạo hàm',
            subjectCode: 'TOAN',
            gradeBand: 'Lớp 12',
            attemptsCount: 10,
            correctCount: 8,
            lastPracticedIso: '2027-01-02T08:00:00Z',
          ),
        ],
        mistakes: <MistakeNotebookEntry>[
          MistakeNotebookEntry(
            questionId: 'q1',
            subjectCode: 'TOAN',
            gradeBand: 'Lớp 12',
            topicId: 't1',
            topicTitleVi: 'Cực trị hàm số',
            prompt: 'Tìm cực trị',
            wrongAnswerText: '1',
            correctAnswerText: '2',
            detectedMisconceptionVi: 'Nhầm dấu đạo hàm',
            stepByStepFixVi: 'Xét lại bảng biến thiên',
            recordedAtIso: '2027-01-02T08:00:00Z',
          ),
        ],
      );
      final MasteryReadinessData data = MasteryReadinessData.fromLedger(
        ledger: ledger,
        selectedSubjectCodes: const <String>['TOAN'],
        now: DateTime(2027, 1, 2, 21, 15),
      );
      expect(data.masteryPercent, 80);
      expect(data.challengeLevelVi, 'Nâng cao');
      expect(data.widgetLabelVi, 'Vững kiến thức · Toán');
      expect(data.minhBossPromptVi.contains('Cực trị hàm số'), isTrue);
      expect(data.khoiPaceTipVi.toLowerCase().contains('cà phê'), isFalse);
      _expectNoBannedJargon(data.minhBossPromptVi);
      _expectNoBannedJargon(data.khoiPaceTipVi);
    });

    testWidgets('MasteryReadinessCard fits cleanly at 320dp and 200% text scale', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 760),
            textScaler: TextScaler.linear(2.0),
            disableAnimations: true,
          ),
          child: MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: MasteryReadinessCard(
                  data: const MasteryReadinessData(
                    masteryPercent: 78,
                    masteryBandVi: 'Vững kiến thức',
                    challengeLevelVi: 'Nâng cao',
                    primarySubjectVi: 'Toán',
                    minhBossPromptVi: 'Minh gợi ý: Chinh phục lỗi sai "Cực trị hàm số".',
                    khoiPaceTipVi: 'Khôi nhắc: Buổi tối uống nước ấm rồi ngủ đúng giờ.',
                  ),
                  onStartChallenge: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Độ vững kiến thức'), findsOneWidget);
      expect(find.text('78%'), findsOneWidget);
      expect(find.text('Mức thử thách: Nâng cao'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TodayScreen and MeGuestScreen wire bell (>=44dp), mastery card, and widget JSON sync', (WidgetTester tester) async {
      final _SpyWidgetBridge spyBridge = _SpyWidgetBridge();
      final GuestWorkspaceViewModel vm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: InMemoryKeyValueStore()),
        alarmScheduler: const UnboundAlarmSchedulerService(),
        scheduleWidgetBridge: spyBridge,
      );
      await vm.initialize();
      await vm.saveStudyProfile(
        const StudyProfile(
          alias: 'Minh Anh',
          gradeLevel: 'Lớp 12',
          selectedSubjectCodes: <String>['TOAN'],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: TodayScreen(
              viewModel: vm,
              scheduleWidgetBridge: spyBridge,
              onCreateAlarm: () {},
              onEditAlarm: (_) {},
              onOpenTimetableAndProfile: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder todayBell = find.byKey(const ValueKey<String>('today-notification-bell-btn'));
      expect(todayBell, findsOneWidget);
      final Size bellSize = tester.getSize(todayBell);
      expect(bellSize.width, greaterThanOrEqualTo(44));
      expect(bellSize.height, greaterThanOrEqualTo(44));
      expect(find.byKey(const ValueKey<String>('mastery-readiness-card')), findsOneWidget);

      // Verify upgraded widget snapshot JSON includes new fields
      expect(spyBridge.syncedJsonPayloads, isNotEmpty);
      final Map<String, dynamic> decoded =
          jsonDecode(spyBridge.syncedJsonPayloads.last) as Map<String, dynamic>;
      expect(decoded.containsKey('streakDays'), isTrue);
      expect(decoded.containsKey('masteryLabelVi'), isTrue);
      expect(decoded.containsKey('nextAlarmLabelVi'), isTrue);
      expect(decoded.containsKey('items'), isTrue);

      // Open NotificationCenterSheet from bell
      await tester.tap(todayBell);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('notification-center-sheet')), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const ValueKey<String>('notification-center-sheet')))).pop();
      await tester.pumpAndSettle();

      // Verify MeGuestScreen wiring
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: MeGuestScreen(
              viewModel: vm,
              onEditProfileAndTimetable: () {},
              onResetGuestData: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder meBell = find.byKey(const ValueKey<String>('me-notification-bell-btn'));
      expect(meBell, findsOneWidget);
      final Size meBellSize = tester.getSize(meBell);
      expect(meBellSize.width, greaterThanOrEqualTo(44));
      expect(meBellSize.height, greaterThanOrEqualTo(44));
      expect(find.byKey(const ValueKey<String>('mastery-readiness-card')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
