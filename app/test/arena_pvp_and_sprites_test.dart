import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_pvp_gateway.dart';
import 'package:mindclock_app/domain/game/combat_catalog.dart';
import 'package:mindclock_app/domain/game/pvp_models.dart';
import 'package:mindclock_app/domain/game/solo_combat_engine.dart';
import 'package:mindclock_app/domain/game/solo_training_question_bank.dart';
import 'package:mindclock_app/ui/core/widgets/mindclock_avatar_view.dart';
import 'package:mindclock_app/ui/features/arena/view_models/pvp_arena_view_model.dart';

void main() {
  test(
    'T061 TC-01: 6+ Avatar gốc và luật Qi Đánh thường -> Chiêu 1/2',
    () {
      expect(MindClockAvatarCatalog.presets.length, greaterThanOrEqualTo(6));
      for (final String id in const <String>[
        'sunrise',
        'cu_meo',
        'cao_giay',
        'ca_chep',
        'rua_xanh',
        'may_nho',
      ]) {
        expect(MindClockAvatarCatalog.assetPathFor(id), isNotNull);
      }

      final List<SoloActionAvailability> zeroQi = evaluateActionAvailability(
        state: const SoloCombatantState(
          actorId: 'p1',
          displayName: 'Bạn',
          championId: ChampionId.haNhan,
          isBot: false,
          qi: 0,
        ),
        roundNo: 1,
        playerGrade: SoloGradeStatus.correct,
        actionWindowOpen: true,
      );
      expect(
        zeroQi.firstWhere((a) => a.actionType == CombatActionType.basic).enabled,
        isTrue,
      );
      expect(
        zeroQi.firstWhere((a) => a.actionType == CombatActionType.skill1).enabled,
        isFalse,
      );
      expect(
        zeroQi.firstWhere((a) => a.actionType == CombatActionType.skill2).enabled,
        isFalse,
      );

      final List<SoloActionAvailability> twoQi = evaluateActionAvailability(
        state: const SoloCombatantState(
          actorId: 'p1',
          displayName: 'Bạn',
          championId: ChampionId.haNhan,
          isBot: false,
          qi: 2,
        ),
        roundNo: 2,
        playerGrade: SoloGradeStatus.correct,
        actionWindowOpen: true,
      );
      expect(
        twoQi.firstWhere((a) => a.actionType == CombatActionType.skill1).enabled,
        isTrue,
      );
      expect(
        twoQi.firstWhere((a) => a.actionType == CombatActionType.skill2).enabled,
        isTrue,
      );
    },
  );

  test(
    'T061 TC-02: PvpArenaViewModel client-server hàng đợi -> vào trận -> uncertain void -> Đánh thường tích +1 Qi',
    () async {
      final DebugFixturePvpGateway gateway = DebugFixturePvpGateway(
        selfUserId: 'user_a',
        opponentUserId: 'user_b',
      );
      final PvpArenaViewModel vm = PvpArenaViewModel(
        gateway: gateway,
        enableAutoPolling: false,
      );

      vm.configureSubjectAndGrade(subjectCode: 'math', gradeBand: 'Lớp 11');
      await vm.startMatchmake();
      expect(vm.stage, PvpUiStage.queuing);
      await vm.pollOnce();
      expect(vm.stage, PvpUiStage.inMatch);
      expect(vm.snapshot!.status, 'in_progress');
      expect(
        PvpMatchmakeResponse.fromJson(<String, dynamic>{'status': 'waiting'})
            .isWaiting,
        isTrue,
      );

      await vm.submitAnswer(
        answerText: '',
        reasoningText: 'uncertain chưa chắc bước này',
      );
      expect(vm.snapshot!.currentRoundInfo!.state, 'void');

      await gateway.cancelMatchmake();
      vm.leaveFinishedMatch();
      vm.configureSubjectAndGrade(subjectCode: 'math', gradeBand: 'Lớp 11');
      await vm.startMatchmake();
      await vm.pollOnce();

      final SoloApprovedQuestion firstDeckQ =
          SoloTrainingQuestionBank.selectDeterministicDeck(
        subjectCode: 'math',
        seed: 20261119,
      ).first;
      await vm.submitAnswer(
        answerText: firstDeckQ.acceptedAnswers.first,
        reasoningText:
            'Áp dụng đúng công thức: ${firstDeckQ.reasoningKeywords.isNotEmpty ? firstDeckQ.reasoningKeywords.first : "tính từng bước chi tiết"}.',
      );
      await vm.chooseAction(CombatActionType.basic);
      expect(vm.snapshot!.players.first.qi, 1);
      expect(vm.snapshot!.currentRound, 2);
    },
  );
}
