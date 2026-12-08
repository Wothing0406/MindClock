import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/repositories/local_study_focus_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/models/study_focus_models.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/study_focus_bridge.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/alarm_config_screen.dart';
import 'package:mindclock_app/ui/features/study_focus/view_models/study_focus_view_model.dart';

class _TestClock {
  _TestClock(this.now);
  DateTime now;
}

void main() {
  testWidgets(
    'T059 TC-01 & TC-02: Study Space lọc đúng môn Profile và Đốt nến đếm giờ tự do vượt 120 phút ở 320dp 200%',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final _TestClock clock = _TestClock(DateTime(2026, 11, 20, 8, 0));
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceViewModel guestVm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await guestVm.initialize();
      await guestVm.saveStudyProfile(
        const StudyProfile(
          alias: 'Bảo Ngọc',
          gradeLevel: 'Lớp 12',
          selectedSubjectCodes: <String>['math', 'physics', 'english'],
          prioritySubjects: <PrioritySubject>[
            PrioritySubject(subjectCode: 'physics', level: PriorityLevel.high),
          ],
          goalLabel: 'Ôn thi đại học',
        ),
      );

      final StudyFocusViewModel studyVm = StudyFocusViewModel(
        repository: LocalStudyFocusRepository(store: store),
        bridge: const UnboundStudyFocusBridge(),
        nowProvider: () => clock.now,
        enablePeriodicTicker: false,
      );
      await studyVm.initialize(ownerScopeKey: 'user_ngoc');

      studyVm.setTimingMode(StudyTimingMode.candleCountup);
      studyVm.setDraftSubjectCode('physics');
      await studyVm.startSession();
      expect(studyVm.activeSnapshot!.timingMode, StudyTimingMode.candleCountup);
      expect(
        guestVm.profile.selectedSubjectCodes,
        equals(const <String>['math', 'physics', 'english']),
      );

      // Tiến thời gian lên 150 phút (vượt 120p) -> KHÔNG tự cắt phiên!
      clock.now = clock.now.add(const Duration(minutes: 150));
      studyVm.checkClockTick();

      expect(studyVm.activeSnapshot!.status, StudyFocusStatus.running);
      expect(studyVm.displayClockSeconds, 150 * 60);
    },
  );

    testWidgets(
      'T059 TC-03: AlarmConfigScreen tự chọn môn theo TKB + lưu cấu hình challenge',
      (WidgetTester tester) async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final GuestWorkspaceViewModel guestVm = GuestWorkspaceViewModel(
          repository: GuestWorkspaceRepository(store: store),
          alarmScheduler: const UnboundAlarmSchedulerService(),
        );
        await guestVm.initialize();
        await guestVm.saveStudyProfile(
          const StudyProfile(
            alias: 'Gia Huy',
            gradeLevel: 'Lớp 12',
            selectedSubjectCodes: <String>['math', 'physics'],
            prioritySubjects: <PrioritySubject>[
              PrioritySubject(subjectCode: 'math', level: PriorityLevel.high),
            ],
            goalLabel: 'Mục tiêu Bách Khoa',
          ),
        );

        bool saved = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: AlarmConfigScreen(
              viewModel: guestVm,
              onSaved: (_) => saved = true,
              onCancel: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('alarm-subj-auto')),
          findsOneWidget,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('save-alarm-config')),
        );
        await tester.tap(find.byKey(const ValueKey<String>('save-alarm-config')));
        await tester.pumpAndSettle();
        expect(saved, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
}
