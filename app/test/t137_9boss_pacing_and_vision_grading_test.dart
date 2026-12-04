import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_auth_gateway.dart';
import 'package:mindclock_app/data/debug/debug_fixture_personal_flow_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/data/services/offline_text_draft_store.dart';
import 'package:mindclock_app/domain/cafe/cafe_playable_roster.dart';
import 'package:mindclock_app/domain/models/alarm_config.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/models/subject_catalog.dart';
import 'package:mindclock_app/domain/models/timetable.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/camera_capture_gateway.dart';
import 'package:mindclock_app/domain/services/morning_question_selector.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_in_game_overlays.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';
import 'package:mindclock_app/ui/features/guest_shell/views/mindclock_shell_screen.dart';
import 'package:mindclock_app/ui/features/personal_flow/view_models/personal_flow_view_model.dart';

class _FakeHandwrittenCamera implements CameraCaptureGateway {
  int captureCalls = 0;

  @override
  Future<CameraCaptureOutcome> captureHandwrittenPhoto() async {
    captureCalls += 1;
    return CameraCaptureOutcome(
      status: CameraCaptureStatus.captured,
      bytes: Uint8List.fromList(<int>[137, 80, 78, 71, 13, 10, 26, 10]),
      mimeType: 'image/png',
      fileName: 'bai_giai_phan_3.png',
    );
  }
}

void main() {
  test(
    'T137: Mở khóa đầy đủ 9 Boss môn học THPT (không gán trùng boss-ngu-phap của Tiếng Anh) & đồng bộ tiến độ thực Tháng 12 (Vectơ Oxyz)',
    () {
      const List<String> nineSubjects = <String>[
        'TOAN',
        'VAT_LY',
        'HOA_HOC',
        'SINH_HOC',
        'NGU_VAN',
        'LICH_SU',
        'DIA_LY',
        'TIN_HOC',
        'TIENG_ANH',
      ];

      for (final String code in nineSubjects) {
        expect(
          SubjectCatalog.isApproved(code),
          isTrue,
          reason: 'SubjectCatalog phải bật hasApprovedQuestions cho $code',
        );
        final bossRoster = CafePlayableRoster.bossForSubject(code);
        final bossOverlay = CafeGameCatalog.bossForSubject(code);
        if (code != 'TIENG_ANH') {
          expect(
            bossRoster.id,
            isNot(equals('boss-ngu-phap')),
            reason: '$code không được khóa cứng vào Boss Tiếng Anh',
          );
          expect(
            bossOverlay.bossSlug,
            isNot(equals('boss-ngu-phap')),
            reason: '$code overlay không được khóa cứng vào Boss Tiếng Anh',
          );
        } else {
          expect(bossRoster.id, 'boss-ngu-phap');
          expect(bossOverlay.bossSlug, 'boss-ngu-phap');
        }
      }

      final MorningQuestionProposal decMath12 =
          MorningQuestionSelector.resolveForAlarm(
        alarm: const AlarmConfig(
          id: 'a1',
          hour: 6,
          minute: 0,
          subjectRule: AlarmSubjectRule.fixedSubject,
          subjectCode: 'math',
        ),
        profile: const StudyProfile(
          alias: 'Quang 12',
          gradeLevel: 'Lớp 12',
          selectedSubjectCodes: <String>['math'],
        ),
        timetable: WeeklyTimetable(),
        weekday: 6,
        referenceDate: DateTime(2026, 12, 5),
      );
      expect(decMath12.topicId, 'vecto_khong_gian_oxyz');
      expect(decMath12.topicNameVi, contains('Oxyz'));
      expect(decMath12.topicNameVi.contains('Tính đơn điệu'), isFalse);
    },
  );

  testWidgets(
    'T137: Phần III Trả lời ngắn QĐ 764 có nút Chụp ảnh bài giải viết tay (AI Vision chấm) song song với ô nhập số',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 1120);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final GuestWorkspaceViewModel gvm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: store),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await gvm.initialize();
      await gvm.saveStudyProfile(
        const StudyProfile(
          alias: 'Quang 12A1',
          gradeLevel: 'Lớp 12',
          selectedSubjectCodes: <String>['TIN_HOC'],
        ),
      );

      final _FakeHandwrittenCamera fakeCamera = _FakeHandwrittenCamera();
      final PersonalFlowViewModel pvm = PersonalFlowViewModel(
        authGateway: DebugFixtureAuthGateway(),
        repository: DebugFixturePersonalFlowRepository(),
        cameraGateway: fakeCamera,
        draftStore: OfflineTextDraftStore(store: store),
      );
      await pvm.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: MindClockShellScreen(
            viewModel: gvm,
            personalViewModel: pvm,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('today-start-diagnostic-btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('today-start-diagnostic-btn')),
      );
      await tester.pumpAndSettle();

      // Môn TIN_HOC đủ 3 Phần chuẩn QĐ 764: qua Phần I -> Phần II -> tới Phần III
      expect(find.textContaining('Tìm kiếm nhị phân'), findsWidgets);
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-option-0')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-option-0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-next-btn')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-next-btn')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-tf-true-0')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-tf-true-0')));
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-tf-false-1')),
      );
      await tester
          .tap(find.byKey(const ValueKey<String>('diagnostic-tf-false-1')));
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-tf-true-2')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-tf-true-2')));
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-tf-false-3')),
      );
      await tester
          .tap(find.byKey(const ValueKey<String>('diagnostic-tf-false-3')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-submit-tf-btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('diagnostic-submit-tf-btn')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostic-next-btn')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('diagnostic-next-btn')));
      await tester.pumpAndSettle();

      // Ở PHẦN III: bấm nút Chụp ảnh bài giải viết tay (AI Vision chấm)
      final Finder photoBtn = find.byKey(
        const ValueKey<String>('diagnostic-short-photo-vision-btn'),
      );
      expect(photoBtn, findsOneWidget);
      await tester.ensureVisible(photoBtn);
      await tester.tap(photoBtn);
      await tester.pumpAndSettle();

      expect(fakeCamera.captureCalls, 1);
      expect(
        find.byKey(const ValueKey<String>('diagnostic-correct-card')),
        findsOneWidget,
      );
    },
  );
}
