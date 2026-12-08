import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_community_repository.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/models/commitment_group_models.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_hub_screen.dart';
import 'package:mindclock_app/ui/features/community/views/commitment_group_screen.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';

class _GroupStreakTestCommunityRepository
    extends DebugFixtureCommunityRepository {
  _GroupStreakTestCommunityRepository(this._detail);

  final CommitmentGroupDetail _detail;

  @override
  Future<CommitmentGroupHub> fetchCommitmentGroupHub() async =>
      CommitmentGroupHub(
        groups: <CommitmentGroupDetail>[_detail],
        incomingInvites: const <CommitmentGroupInviteItem>[],
        membershipLimit: 3,
      );
}

CommitmentGroupDetail _buildGroup({
  required int currentStreakDays,
  required int bestStreakDays,
  required int todayCareCount,
  required bool allMembersDoneToday,
  String? streakMilestoneLabelVi,
}) {
  return CommitmentGroupDetail(
    groupId: 'grp_t079',
    groupCode: 'NHOM79',
    name: 'Nhóm Ôn Thi 12A',
    ownerId: 'self_user',
    isOwner: true,
    isPrimary: true,
    maxMembers: 4,
    members: const <CommitmentGroupMemberItem>[
      CommitmentGroupMemberItem(
        userId: 'self_user',
        alias: 'Bạn',
        avatarId: 'avatar_sunrise',
        role: 'owner',
        isSelf: true,
      ),
      CommitmentGroupMemberItem(
        userId: 'peer_1',
        alias: 'Minh Anh',
        avatarId: 'avatar_book',
        role: 'member',
        isSelf: false,
      ),
    ],
    pendingRequests: const <CommitmentJoinRequestItem>[],
    pet: CommitmentPetSummary(
      keyName: 'mam',
      name: 'Mầm Xanh',
      stage: currentStreakDays >= 100 ? 4 : 1,
      stageLabelVi: currentStreakDays >= 100 ? 'Cây cổ thụ' : 'Mầm non',
      totalCareDays: currentStreakDays,
      currentStreakDays: currentStreakDays,
      bestStreakDays: bestStreakDays,
      todayCareCount: todayCareCount,
      memberCount: 2,
      allMembersDoneToday: allMembersDoneToday,
      streakMilestoneLabelVi: streakMilestoneLabelVi,
      totalXp: currentStreakDays * 20,
      nextStageXp: 600,
      progressionVersion: 'pet-progression-v0.1',
    ),
  );
}

void main() {
  testWidgets(
    'T079 TC-01/TC-02: CommitmentGroupScreen hiển thị đủ 2/2 giữ Chuỗi 100+ ở 320dp 200%',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final _GroupStreakTestCommunityRepository repo =
          _GroupStreakTestCommunityRepository(
        _buildGroup(
          currentStreakDays: 100,
          bestStreakDays: 100,
          todayCareCount: 2,
          allMembersDoneToday: true,
          streakMilestoneLabelVi: 'Chuỗi 100+',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: CommitmentGroupScreen(repository: repo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('100'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'T079 TC-03: Sảnh Quán Cafe không chứa ngôn từ meta/demo nội bộ',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final InMemoryKeyValueStore kv = InMemoryKeyValueStore();
      final GuestWorkspaceViewModel guestVm = GuestWorkspaceViewModel(
        repository: GuestWorkspaceRepository(store: kv),
        alarmScheduler: const UnboundAlarmSchedulerService(),
      );
      await guestVm.initialize();
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: Scaffold(
            body: CafeHubScreen(
              workspaceViewModel: guestVm,
              cafeSettings: const CafeGraphicsSettings(reduceMotion: true),
              onUpdateCafeSettings: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const List<String> forbiddenLabels = <String>[
        'Tướng gốc',
        'solo-three-v0.1',
        '0 RP',
        'playtest',
        'bảng thử nghiệm',
        'v0.1',
        ' · G1',
        ' · G2',
        ' · G3',
      ];

      for (final Text textWidget
          in tester.widgetList<Text>(find.byType(Text))) {
        final String value = textWidget.data ?? '';
        for (final String forbidden in forbiddenLabels) {
          expect(value.contains(forbidden), isFalse);
        }
      }
    },
  );
}
