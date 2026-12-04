import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/domain/game/combat_catalog.dart';
import 'package:mindclock_app/domain/game/solo_combat_engine.dart';
import 'package:mindclock_app/domain/game/solo_training_question_bank.dart';
import 'package:mindclock_app/domain/models/study_ai_models.dart';
import 'package:mindclock_app/ui/features/arena/view_models/solo_arena_view_model.dart';

void _answerCorrect(SoloArenaViewModel vm) {
  final SoloApprovedQuestion q = vm.currentQuestion!;
  vm.submitAnswer(
    answerText: q.acceptedAnswers.first,
    reasoningText: '${q.reasoningKeywords.first} = 10',
  );
}

const PersonalizedPracticeQuestion _grade12Ai = PersonalizedPracticeQuestion(
  questionId: 'ai_q_test12',
  subjectCode: 'TOAN',
  gradeBand: 'Lớp 12',
  topicId: 'don_dieu',
  difficulty: 1,
  prompt: 'Cho hàm số y = x^3 - 3x. Hàm số đạt cực đại tại x bằng bao nhiêu?',
  reasoningPromptVi: 'Viết bước tính đạo hàm.',
  steps: <String>["Bước 1: y' = 3x^2 - 3 = 0 suy ra x = 1 hoặc x = -1."],
  acceptedAnswers: <String>['-1', 'x=-1'],
  status: 'draft',
  sourceType: 'ai_personalized_draft',
  modelVersion: 'gemini-3.8-flash',
);

void main() {
  test('TC-01: bản đồ Ngẫu nhiên chốt cố định trước trận và giữ xuyên suốt trận', () {
    final SoloArenaViewModel vm =
        SoloArenaViewModel(initialSeed: 20261127, enableRoundTimer: false);
    vm.selectMap('random');
    expect(vm.startSoloMatch(showLoadingScreen: true), isTrue);
    final String lockedBeforeBattle = vm.resolvedMapId;
    expect(SoloArenaViewModel.concreteMapIds, contains(lockedBeforeBattle));
    vm.completeArenaLoading();
    expect(vm.resolvedMapId, lockedBeforeBattle);

    vm.selectMap('dawn_peak');
    vm.startSoloMatch();
    expect(vm.resolvedMapId, 'dawn_peak');
  });

  test('TC-02: Né chiêu đổi làn và giảm sát thương nhận vào theo luật', () {
    final SoloArenaViewModel dodger =
        SoloArenaViewModel(initialSeed: 77, enableRoundTimer: false);
    final SoloArenaViewModel plain =
        SoloArenaViewModel(initialSeed: 77, enableRoundTimer: false);
    dodger.selectDifficulty(BotDifficulty.thuThach);
    plain.selectDifficulty(BotDifficulty.thuThach);
    dodger.startSoloMatch();
    plain.startSoloMatch();

    final int laneBefore = dodger.playerLane;
    dodger.triggerPlayerDodge();
    expect(dodger.playerLane, isNot(laneBefore));
    expect(dodger.playerLane, isNot(dodger.botAttackLane));
    expect(dodger.dodgeActiveThisTurn, isTrue);

    bool sawDodgeHit = false;
    for (int r = 0; r < 4; r++) {
      if (dodger.matchFinished || plain.matchFinished) break;
      if (!dodger.dodgeActiveThisTurn) dodger.triggerPlayerDodge();
      _answerCorrect(dodger);
      _answerCorrect(plain);
      dodger.chooseAction(CombatActionType.basic);
      plain.chooseAction(CombatActionType.basic);
      if ((dodger.dodgeNoticeVi ?? '').contains('Né thành công')) {
        sawDodgeHit = true;
      }
      dodger.advanceAfterFeedback();
      plain.advanceAfterFeedback();
    }
    expect(plain.playerState.hp, lessThan(maxHp));
    expect(sawDodgeHit, isTrue);
    expect(dodger.playerState.hp, greaterThan(plain.playerState.hp));
  });

  test('TC-03: Tự tung chỉ chọn chiêu hợp lệ từ engine sau khi giải đúng', () {
    final SoloArenaViewModel vm = SoloArenaViewModel(enableRoundTimer: false);
    vm.startSoloMatch();
    expect(vm.autoCastSpecial, isFalse);
    vm.toggleAutoCastSpecial();
    _answerCorrect(vm);
    expect(vm.phase, SoloBattlePhase.roundFeedback);
    expect(vm.lastResolution, isNotNull);
    expect(
      vm.lastResolution!.settle.playerADelta.actionUsed,
      CombatActionType.basic,
    );
  });

  test('TC-04: nạp câu từ bank lớp 12 và nguồn AI cá nhân hóa có kiểm soát',
      () async {
    final SoloApprovedQuestion? q =
        SoloTrainingQuestionBank.fromPersonalizedQuestion(_grade12Ai);
    expect(q, isNotNull);
    expect(q!.gradeBand, 'Lớp 12');
    expect(q.subjectCode, 'math');
    expect(q.isAiGenerated, isTrue);
    final SoloGradingFeedback g = gradeSoloTrainingSubmission(
      question: q,
      answerText: '-1',
      reasoningText: "y' = 3x^2 - 3 = 0",
    );
    expect(g.status, SoloGradeStatus.correct);

    final SoloArenaViewModel vm = SoloArenaViewModel(enableRoundTimer: false);
    vm.setGradeLevel('Lớp 12');
    vm.setContinuousQuestionProvider(({
      required String subjectCode,
      required String seedQuestionId,
      required int roundNo,
    }) async =>
        q);
    vm.startSoloMatch();
    expect(vm.currentQuestion!.gradeBand, 'Lớp 12');
    final bool ok = await vm.fetchAiQuestionNow();
    expect(ok, isTrue);
    expect(vm.currentQuestion!.id, 'ai_q_test12');
  });
}
