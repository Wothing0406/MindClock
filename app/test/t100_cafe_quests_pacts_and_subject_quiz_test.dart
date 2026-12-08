import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/models/cafe_pact_quest_models.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/domain/models/study_profile.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';

void main() {
  Future<GuestWorkspaceViewModel> createVm() async {
    final InMemoryKeyValueStore store = InMemoryKeyValueStore();
    final GuestWorkspaceRepository repo = GuestWorkspaceRepository(store: store);
    final DateTime now = DateTime(2026, 12, 3, 7, 15);
    final GuestWorkspaceViewModel vm = GuestWorkspaceViewModel(
      repository: repo,
      alarmScheduler: const UnboundAlarmSchedulerService(),
      nowProvider: () => now,
    );
    await vm.initialize();
    await vm.saveStudyProfile(
      const StudyProfile(
        alias: 'Minh Anh',
        gradeLevel: 'Lớp 11',
        selectedSubjectCodes: <String>['math', 'literature', 'english'],
      ),
    );
    return vm;
  }

  test('T100 TC-05: Cơ chế kiếm Xu (Dậy đúng giờ, Chăm vào phòng học), idempotency & JSON persistence',
      () async {
    final GuestWorkspaceViewModel vm = await createVm();
    expect(vm.cafeEconomy.cafeCoins, 20);

    await vm.markAlarmOccurrenceCompleted(
      alarmId: 'primary_morning',
      questionId: 'q1',
    );
    expect(vm.cafeEconomy.cafeCoins, 50);
    expect(vm.cafeEconomy.wakeOnTimeCountToday, 1);
    expect(vm.cafeEconomy.currentEmotion, CafeCharacterEmotion.happy);

    final int dupWake = await vm.awardWakeOnTimeIfEligible(isChallenge: true);
    expect(dupWake, 0);
    expect(vm.cafeEconomy.cafeCoins, 50);

    final int studyReward = await vm.recordStudyRoomCheckin(
      sessionId: 'sess-001',
      durationMinutes: 25,
    );
    expect(studyReward, 8);
    expect(vm.cafeEconomy.cafeCoins, 58);
    final int dupStudy = await vm.recordStudyRoomCheckin(
      sessionId: 'sess-001',
      durationMinutes: 25,
    );
    expect(dupStudy, 0);
    expect(vm.cafeEconomy.cafeCoins, 58);

    final int wakeQuest = await vm.claimCafeQuest('daily_wake_on_time');
    expect(wakeQuest, 10);
    expect(vm.cafeEconomy.cafeCoins, 68);
    expect(vm.cafeEconomy.currentEmotion, CafeCharacterEmotion.proud);
    final int dupClaim = await vm.claimCafeQuest('daily_wake_on_time');
    expect(dupClaim, 0);

    final GuestWorkspace decoded =
        GuestWorkspace.fromJson(vm.workspace.toJson());
    expect(decoded.cafeEconomy.cafeCoins, 68);
    expect(decoded.cafeEconomy.claimedQuestKeys.length, 1);

    final CafeEconomyState nextDay =
        decoded.cafeEconomy.normalizedForDate(DateTime(2026, 12, 4, 7, 0));
    expect(nextDay.cafeCoins, 68);
    expect(nextDay.wakeOnTimeCountToday, 0);
    expect(nextDay.studyCheckinCountToday, 0);
  });
}
