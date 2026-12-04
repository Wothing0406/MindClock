import 'package:flutter/material.dart';

import '../../../../data/debug/debug_fixture_pvp_gateway.dart';
import '../../../../data/repositories/arena_cosmetic_store.dart';
import '../../../../domain/cafe/cafe_asset_cache_service.dart';
import '../../../../domain/cafe/cafe_playable_roster.dart';
import '../../../../domain/game/combat_catalog.dart';
import '../../../../domain/game/solo_combat_engine.dart';
import '../../../../domain/game/solo_training_question_bank.dart';
import '../../../../domain/models/study_profile.dart';
import '../../../../domain/models/subject_catalog.dart';
import '../../../../domain/services/pvp_gateway.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/math_formula_text.dart';
import '../../../core/widgets/math_input_keypad.dart';
import '../../../core/widgets/mindclock_brand_mark.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../../core/widgets/mindclock_pressable.dart';
import '../../guest_shell/view_models/guest_workspace_view_model.dart';
import '../view_models/pvp_arena_view_model.dart';
import '../view_models/solo_arena_view_model.dart';
import 'arena_lobby_panel.dart';
import 'arena_pvp_lobby.dart';
import 'arena_sprite_stage.dart';
import 'arena_stage_widget.dart';
import 'arena_skill_hand.dart';

enum _ArenaLobbyTab {
  lobby('lobby', 'Sảnh đấu'),
  leaderboard('leaderboard', 'Bảng xếp hạng'),
  shop('shop', 'Daily Shop');

  const _ArenaLobbyTab(this.code, this.labelVi);
  final String code;
  final String labelVi;
}

/// Màn hình Đấu trường G1/G2 (Sảnh chờ + BXH + Daily Shop + Luyện đơn + PvP 1v1).
class ArenaScreen extends StatefulWidget {
  const ArenaScreen({
    super.key,
    required this.guestViewModel,
    required this.arenaViewModel,
    this.pvpGateway,
    this.currentUserId,
    this.cosmeticStore,
    this.cafeCharacterId,
    this.onClose,
  });

  final GuestWorkspaceViewModel guestViewModel;
  final SoloArenaViewModel arenaViewModel;
  final PvpGateway? pvpGateway;
  final String? currentUserId;
  final ArenaCosmeticStore? cosmeticStore;
  final String? cafeCharacterId;
  final VoidCallback? onClose;

  @override
  State<ArenaScreen> createState() => _ArenaScreenState();
}

class _ArenaScreenState extends State<ArenaScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _answerController = TextEditingController();
  final TextEditingController _reasoningController = TextEditingController();
  bool _showRulesCard = false;
  bool _showPvp1v1 = false;
  _ArenaLobbyTab _lobbyTab = _ArenaLobbyTab.lobby;
  ChampionId _lobbyPreviewChampion = ChampionId.haNhan;
  int? _lastAwardedMatchCoins;
  final Set<int> _expandedSummaryRounds = <int>{};
  late final AnimationController _loadingController;
  PvpArenaViewModel? _pvpViewModel;
  ArenaCosmeticStore? _ownedCosmeticStore;
  bool _loadingPrecacheStarted = false;

  PvpArenaViewModel get _pvpVm => _pvpViewModel ??= PvpArenaViewModel(
        gateway: widget.pvpGateway ?? DebugFixturePvpGateway(),
        enableAutoPolling: false,
      );

  ArenaCosmeticStore get _cosmeticStore =>
      widget.cosmeticStore ??
      (_ownedCosmeticStore ??= ArenaCosmeticStore(
        store: widget.guestViewModel.repository.store,
        ownerScopeKey: widget.guestViewModel.ownerScopeKey,
      ));

  @override
  void initState() {
    super.initState();
    _loadingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..addStatusListener((AnimationStatus status) {
        if (status == AnimationStatus.completed &&
            mounted &&
            widget.arenaViewModel.section == ArenaSection.loading) {
          widget.arenaViewModel.completeArenaLoading();
        }
      });
    widget.arenaViewModel.addListener(_onArenaChanged);
    widget.guestViewModel.addListener(_onGuestChanged);
    _cosmeticStore.addListener(_onCosmeticsChanged);
    if (!_cosmeticStore.isLoaded) {
      _cosmeticStore.load();
    }
  }

  @override
  void dispose() {
    _loadingController.dispose();
    _pvpViewModel?.dispose();
    widget.arenaViewModel.removeListener(_onArenaChanged);
    widget.guestViewModel.removeListener(_onGuestChanged);
    _cosmeticStore.removeListener(_onCosmeticsChanged);
    _ownedCosmeticStore?.dispose();
    _answerController.dispose();
    _reasoningController.dispose();
    CafeAssetCacheService.instance.cleanSessionCache(
      tag: CafeAssetCacheService.tagArenaMatch,
      trimDialogue: false,
      releaseLiveImages: true,
    );
    super.dispose();
  }

  void _onCosmeticsChanged() {
    if (mounted) setState(() {});
  }

  void _onGuestChanged() {
    if (!mounted) return;
    _cosmeticStore.switchScope(widget.guestViewModel.ownerScopeKey);
  }

  void _onArenaChanged() {
    if (!mounted) return;
    final SoloArenaViewModel vm = widget.arenaViewModel;
    if (vm.section == ArenaSection.loading) {
      _lastAwardedMatchCoins = null;
      _beginLoadingSequence();
    } else {
      _loadingController.stop();
      _loadingPrecacheStarted = false;
    }
    if (vm.section == ArenaSection.summary) {
      _maybeAwardSoloMatchCoins(vm);
      CafeAssetCacheService.instance.cleanSessionCache(
        tag: CafeAssetCacheService.tagArenaMatch,
        trimDialogue: false,
        releaseLiveImages: true,
      );
    }
    setState(() {});
  }

  Future<void> _maybeAwardSoloMatchCoins(SoloArenaViewModel vm) async {
    final String matchKey =
        'solo_${vm.seed}_${vm.history.length}_${vm.playerState.hp}_${vm.botState.hp}';
    final int correctRounds = vm.history
        .where((SoloRoundHistoryItem i) => i.playerGrade == SoloGradeStatus.correct)
        .length;
    final bool won = vm.playerState.hp > vm.botState.hp ||
        (vm.botState.hp == 0 && vm.playerState.hp > 0);
    final int awarded = await _cosmeticStore.awardMatchResult(
      matchKey: matchKey,
      won: won,
      correctRounds: correctRounds,
      totalRounds: vm.history.length,
      isPvp: false,
    );
    if (mounted && awarded > 0) {
      setState(() => _lastAwardedMatchCoins = awarded);
    }
  }

  void _beginLoadingSequence() {
    if (_loadingPrecacheStarted) return;
    _loadingPrecacheStarted = true;

    final bool reduceMotion = widget.arenaViewModel.reduceMotionOverride ||
        MediaQuery.maybeDisableAnimationsOf(context) == true;
    _loadingController.duration =
        Duration(milliseconds: reduceMotion ? 120 : 650);
    _loadingController.forward(from: 0.0);

    // Precache background map + hai chân dung + các icon chiêu trước khi vào round 1
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final SoloArenaViewModel vm = widget.arenaViewModel;
      final ChampionSpec pSpec = CombatCatalog.getSpec(vm.playerChampion);
      final ChampionSpec bSpec = CombatCatalog.getSpec(vm.botChampion);
      final List<String> assets = <String>{
        CombatCatalog.mapCourtyardAssetPath,
        CombatCatalog.basicAttackAssetPath,
        pSpec.portraitAssetPath,
        bSpec.portraitAssetPath,
        pSpec.skill1.iconAssetPath,
        pSpec.skill2.iconAssetPath,
        bSpec.skill1.iconAssetPath,
        bSpec.skill2.iconAssetPath,
      }.toList();
      for (final String path in assets) {
        if (!mounted) return;
        CafeAssetCacheService.instance.trackAsset(
          tag: CafeAssetCacheService.tagArenaMatch,
          assetIdOrPath: path,
        );
        try {
          await precacheImage(
            AssetImage(path),
            context,
            onError: (_, __) {},
          );
        } catch (_) {
          // Tiếp tục an toàn nếu thiết bị không nạp được 1 asset (đã có vector fallback).
        }
      }
    });
  }

  void _clearInputs() {
    _answerController.clear();
    _reasoningController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final Widget content;
    if (_showPvp1v1) {
      content = ArenaPvpLobby(
        viewModel: _pvpVm,
        profile: widget.guestViewModel.profile,
        userId:
            (widget.currentUserId != null && widget.currentUserId!.isNotEmpty)
                ? widget.currentUserId!
                : 'debug_user_a',
        onBackToHub: () => setState(() => _showPvp1v1 = false),
      );
    } else {
      final SoloArenaViewModel vm = widget.arenaViewModel;
      content = switch (vm.section) {
        ArenaSection.hub => _buildHub(context, vm),
        ArenaSection.setup => _buildSetup(context, vm),
        ArenaSection.loading => _buildLoading(context, vm),
        ArenaSection.battle => _buildBattle(context, vm),
        ArenaSection.summary => _buildSummary(context, vm),
      };
    }
    return Scaffold(
      backgroundColor: mc.paper,
      body: SafeArea(child: content),
    );
  }

  Widget _buildHub(BuildContext context, SoloArenaViewModel vm) {
    final MindClockTheme mc = context.mc;
    return SingleChildScrollView(
      key: const ValueKey<String>('arena-hub-scroll'),
      padding: EdgeInsets.all(mc.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (widget.onClose != null)
                MindClockButton(
                  key: const ValueKey<String>('arena-close-back'),
                  label: 'Quay lại Quán Cafe',
                  variant: MindClockButtonVariant.subtle,
                  expand: false,
                  onPressed: widget.onClose,
                ),
              Text('Đấu trường', style: mc.screenTitleStyle),
              MindClockStatusPill(
                label: widget.cafeCharacterId != null
                    ? 'Võ đường · ${CafePlayableRoster.byId(widget.cafeCharacterId).nameVi}'
                    : 'Võ đường · Mùa Giao hữu',
              ),
            ],
          ),
          SizedBox(height: mc.space12),
          ArenaLobbyProfileBanner(
            profile: widget.guestViewModel.profile,
            cosmeticStore: _cosmeticStore,
          ),
          SizedBox(height: mc.space12),
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            children: _ArenaLobbyTab.values.map((_ArenaLobbyTab tab) {
              final bool selected = _lobbyTab == tab;
              return MindClockPressable(
                key: ValueKey<String>('arena-lobby-tab-${tab.code}'),
                selected: selected,
                semanticLabel: 'Mở mục ${tab.labelVi}',
                onPressed: () => setState(() => _lobbyTab = tab),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: mc.space12,
                    vertical: mc.space8,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? mc.primary : mc.surface,
                    borderRadius: BorderRadius.circular(mc.radiusChip),
                    border: Border.all(
                      color: selected ? mc.primary : mc.outline,
                    ),
                  ),
                  child: Text(
                    tab.labelVi,
                    style: mc.chipLabelStyle.copyWith(
                      color: selected ? mc.onPrimary : mc.ink,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          SizedBox(height: mc.space12),
          if (_lobbyTab == _ArenaLobbyTab.leaderboard)
            ArenaLeaderboardPanel(
              profile: widget.guestViewModel.profile,
              cosmeticStore: _cosmeticStore,
            )
          else if (_lobbyTab == _ArenaLobbyTab.shop)
            ArenaDailyShopPanel(cosmeticStore: _cosmeticStore)
          else ...<Widget>[
            ArenaLobbyChampionShowcase(
              selectedChampion: _lobbyPreviewChampion,
              equippedAuraId: _cosmeticStore.state.equippedAuraId,
              onSelectChampion: (ChampionId id) {
                setState(() => _lobbyPreviewChampion = id);
                vm.selectPlayerChampion(id);
              },
              onInspectChampion: (ChampionSpec spec) =>
                  _showChampionDetailSheet(context, spec),
            ),
            SizedBox(height: mc.space12),
            MindClockButton(
              key: const ValueKey<String>('arena-toggle-rules'),
              label: _showRulesCard
                  ? 'Ẩn luật đấu'
                  : 'Xem Luật đấu',
              icon: MindClockIconKind.info,
              variant: MindClockButtonVariant.subtle,
              onPressed: () => setState(() => _showRulesCard = !_showRulesCard),
            ),
            if (_showRulesCard) ...<Widget>[
              SizedBox(height: mc.space12),
              MindClockCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Luật đấu chuẩn',
                        style: mc.sectionTitleStyle),
                    SizedBox(height: mc.space8),
                    Text(
                      '• Mỗi bên bắt đầu với $maxHp HP, $maxArmor Giáp, 0 Chắn, 0 Qi; tối đa $maxCombatRounds round.\n'
                      '• Chỉ câu trả lời đúng rõ (kèm bước trình bày) mới kích hoạt hành động và cộng +1 Qi sau round (tối đa $maxQi Qi; round 3 bí mật +1 Qi thêm).\n'
                      '• Sát thương trừ đồng thời: Chắn → Giáp → HP. Hồi phục sau khi chịu đòn; về 0 HP không hồi cứu.\n'
                      '• Luyện đơn với Máy tập theo mã trận, không tính điểm hạng.',
                      style: mc.captionStyle.copyWith(color: mc.ink),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: mc.space16),

            // Cửa 1: Luyện đơn
            MindClockCard(
              highlighted: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: mc.space8,
                    runSpacing: mc.space8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text('Luyện đơn', style: mc.sectionTitleStyle),
                      const MindClockStatusPill(label: 'Sẵn sàng · Offline'),
                    ],
                  ),
                  SizedBox(height: mc.space8),
                  Text(
                    'Đấu tập cùng Máy tập theo luật chuẩn và hỗ trợ xem lại trận.',
                    style: mc.bodyStyle,
                  ),
                  SizedBox(height: mc.space12),
                  MindClockButton(
                    key: const ValueKey<String>('arena-enter-solo'),
                    label: 'Vào Luyện đơn',
                    icon: MindClockIconKind.arena,
                    onPressed: () => vm.openSoloSetup(
                      profile: widget.guestViewModel.profile,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: mc.space12),

            // Cửa 2: Đấu đơn 1v1 (G2 — Giao hữu cùng server /v1/pvp/*, 0 RP)
            MindClockCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: mc.space8,
                    runSpacing: mc.space8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text('Đấu đơn 1v1', style: mc.sectionTitleStyle),
                      const MindClockStatusPill(
                        label: 'Giao hữu · Đã mở',
                        accentWarm: false,
                      ),
                    ],
                  ),
                  SizedBox(height: mc.space8),
                  Text(
                    'So tài 1v1 cùng người chơi khác với bộ câu hỏi và trọng tài đồng bộ.',
                    style: mc.captionStyle.copyWith(color: mc.ink),
                  ),
                  SizedBox(height: mc.space8),
                  MindClockButton(
                    key: const ValueKey<String>('arena-enter-1v1'),
                    label: 'Vào Đấu đơn 1v1',
                    icon: MindClockIconKind.arena,
                    variant: MindClockButtonVariant.secondary,
                    onPressed: () => setState(() => _showPvp1v1 = true),
                  ),
                ],
              ),
            ),
            SizedBox(height: mc.space12),

            // Cửa 3: Đấu đội 2v2 (G3 — chưa mở)
            MindClockCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: mc.space8,
                    runSpacing: mc.space8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text('Đấu đội 2v2', style: mc.sectionTitleStyle),
                      const MindClockStatusPill(
                          label: 'Sắp mở', accentWarm: true),
                    ],
                  ),
                  SizedBox(height: mc.space8),
                  Text(
                    'Ghép đôi hai người cùng đội đấu 2v2 theo mùa giải sắp tới.',
                    style: mc.captionStyle.copyWith(color: mc.ink),
                  ),
                  SizedBox(height: mc.space8),
                  const MindClockButton(
                    key: ValueKey<String>('arena-enter-2v2-locked'),
                    label: 'Đang khóa · Sắp mở',
                    icon: MindClockIconKind.lock,
                    variant: MindClockButtonVariant.subtle,
                    onPressed: null,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSetup(BuildContext context, SoloArenaViewModel vm) {
    final MindClockTheme mc = context.mc;
    final StudyProfile profile = widget.guestViewModel.profile;

    return SingleChildScrollView(
      key: const ValueKey<String>('arena-setup-scroll'),
      padding: EdgeInsets.all(mc.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text('Thiết lập Luyện đơn', style: mc.screenTitleStyle),
              MindClockButton(
                key: const ValueKey<String>('arena-setup-back'),
                label: 'Về Đấu trường',
                variant: MindClockButtonVariant.subtle,
                expand: false,
                onPressed: vm.backToHub,
              ),
            ],
          ),
          SizedBox(height: mc.space8),
          const MindClockNoticeBanner(
            message:
                'Chế độ Luyện đơn dùng bộ câu đã tải sẵn trên máy (chạy được khi mất mạng) cùng Máy tập rèn phản xạ.',
            isWarm: false,
          ),
          if (vm.setupErrorVi != null) ...<Widget>[
            SizedBox(height: mc.space12),
            MindClockNoticeBanner(message: vm.setupErrorVi!),
          ],
          SizedBox(height: mc.space16),

          // 1. Chọn môn
          MindClockCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('1. Chọn môn luyện tập', style: mc.sectionTitleStyle),
                SizedBox(height: mc.space4),
                Text(
                  'Môn có câu duyệt sẵn trên máy: Toán, Vật lí, Tiếng Anh, Sinh học.',
                  style: mc.captionStyle,
                ),
                SizedBox(height: mc.space12),
                Text('Chọn bản đồ chiến đấu', style: mc.bodyStrongStyle),
                SizedBox(height: mc.space8),
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space8,
                  children: <Widget>[
                    _ToggleChip(
                      key: const ValueKey<String>('arena-map-courtyard'),
                      label: 'Võ đường Bình minh',
                      active: vm.selectedMapId == 'courtyard',
                      onTap: () => vm.selectMap('courtyard'),
                    ),
                    _ToggleChip(
                      key: const ValueKey<String>('arena-map-dawn_peak'),
                      label: 'Đỉnh Tri thức',
                      active: vm.selectedMapId == 'dawn_peak',
                      onTap: () => vm.selectMap('dawn_peak'),
                    ),
                    _ToggleChip(
                      key: const ValueKey<String>('arena-map-night_library'),
                      label: 'Thư viện Đêm',
                      active: vm.selectedMapId == 'night_library',
                      onTap: () => vm.selectMap('night_library'),
                    ),
                    _ToggleChip(
                      key: const ValueKey<String>('arena-map-random'),
                      label: 'Ngẫu nhiên',
                      active: vm.selectedMapId == 'random',
                      onTap: () => vm.selectMap('random'),
                    ),
                  ],
                ),
                SizedBox(height: mc.space12),
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space8,
                  children: SubjectCatalog.allSubjects.map((SubjectInfo subj) {
                    final bool selected = vm.selectedSubjectCode == subj.code;
                    final bool cached =
                        SoloTrainingQuestionBank.hasApprovedCacheFor(subj.code);
                    return MindClockPressable(
                      key: ValueKey<String>('arena-subject-${subj.code}'),
                      selected: selected,
                      semanticLabel:
                          'Môn ${subj.nameVi}, ${cached ? "có câu duyệt" : "chưa có câu duyệt"}',
                      onPressed: () => vm.selectSubject(subj.code),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: mc.space12,
                          vertical: mc.space8,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? mc.primary
                              : (cached ? mc.primarySoft : mc.paper),
                          borderRadius: BorderRadius.circular(mc.radiusChip),
                          border: Border.all(
                            color: selected
                                ? mc.primary
                                : (cached ? mc.primary : mc.outline),
                          ),
                        ),
                        child: Text(
                          cached ? subj.nameVi : '${subj.nameVi} (chưa có câu)',
                          style: mc.chipLabelStyle.copyWith(
                            color: selected ? mc.onPrimary : mc.ink,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          SizedBox(height: mc.space16),

          // 2. Chọn tướng của bạn
          MindClockCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('2. Chọn võ sĩ ra trận',
                    style: mc.sectionTitleStyle),
                SizedBox(height: mc.space12),
                ...ChampionId.values.map((ChampionId id) {
                  final ChampionSpec spec = CombatCatalog.getSpec(id);
                  final bool selected = vm.playerChampion == id;
                  return Padding(
                    padding: EdgeInsets.only(bottom: mc.space12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        MindClockPressable(
                          key: ValueKey<String>('arena-champion-${id.code}'),
                          selected: selected,
                          semanticLabel:
                              'Chọn tướng ${spec.nameVi}, ${spec.roleVi}',
                          onPressed: () => vm.selectPlayerChampion(id),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(mc.space12),
                            decoration: BoxDecoration(
                              color: selected ? mc.primarySoft : mc.paper,
                              borderRadius:
                                  BorderRadius.circular(mc.radiusControl),
                              border: Border.all(
                                color: selected ? mc.primary : mc.outline,
                                width: selected ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    _ChampionPortraitThumb(
                                      assetPath: spec.portraitAssetPath,
                                      fallbackInitials: spec.nameVi,
                                      size: 56,
                                      highlighted: selected,
                                    ),
                                    SizedBox(width: mc.space12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Wrap(
                                            spacing: mc.space8,
                                            runSpacing: mc.space4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: <Widget>[
                                              Text(spec.nameVi,
                                                  style: mc.bodyStrongStyle),
                                              MindClockStatusPill(
                                                label: spec.roleVi,
                                                accentWarm: !selected,
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: mc.space4),
                                          Text(
                                            'Nội tại (${spec.passiveNameVi}): ${spec.passiveDescriptionVi}',
                                            style: mc.captionStyle
                                                .copyWith(color: mc.ink),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: mc.space8),
                                Text(
                                  'Chiêu 1 (${spec.skill1.qiCost} Qi): ${spec.skill1.nameVi} · ${spec.skill1.damage} ST'
                                  '${spec.skill1.addWard > 0 ? " +${spec.skill1.addWard} chắn" : ""}'
                                  '${spec.skill1.healArmor > 0 ? " +${spec.skill1.healArmor} giáp" : ""}',
                                  style: mc.captionStyle,
                                ),
                                Text(
                                  'Chiêu 2 (${spec.skill2.qiCost} Qi): ${spec.skill2.nameVi} · ${spec.skill2.damage} ST'
                                  '${spec.skill2.healHp > 0 ? " +${spec.skill2.healHp} HP" : ""}'
                                  '${spec.skill2.healArmor > 0 ? " +${spec.skill2.healArmor} giáp" : ""}'
                                  '${spec.skill2.forbidRound6 ? " (cấm round 6)" : ""}',
                                  style: mc.captionStyle,
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: mc.space4),
                        MindClockButton(
                          key: ValueKey<String>(
                              'arena-champion-detail-${id.code}'),
                          label:
                              'Xem chi tiết ${spec.nameVi} (nội tại & chiêu thức)',
                          icon: MindClockIconKind.info,
                          variant: MindClockButtonVariant.subtle,
                          onPressed: () =>
                              _showChampionDetailSheet(context, spec),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          SizedBox(height: mc.space16),

          // 3. Máy tập, độ khó, seed & trợ năng
          MindClockCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('3. Máy tập, luật & trợ năng',
                    style: mc.sectionTitleStyle),
                SizedBox(height: mc.space8),
                Text('Độ khó Máy tập (deterministic theo seed):',
                    style: mc.bodyStrongStyle),
                SizedBox(height: mc.space8),
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space8,
                  children: BotDifficulty.values.map((BotDifficulty diff) {
                    final bool selected = vm.botDifficulty == diff;
                    return MindClockPressable(
                      key: ValueKey<String>('arena-difficulty-${diff.code}'),
                      selected: selected,
                      semanticLabel: 'Độ khó Máy tập ${diff.labelVi}',
                      onPressed: () => vm.selectDifficulty(diff),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: mc.space12,
                          vertical: mc.space8,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? mc.primary : mc.paper,
                          borderRadius: BorderRadius.circular(mc.radiusChip),
                          border: Border.all(
                            color: selected ? mc.primary : mc.outline,
                          ),
                        ),
                        child: Text(
                          diff.labelVi,
                          style: mc.chipLabelStyle.copyWith(
                            color: selected ? mc.onPrimary : mc.ink,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                SizedBox(height: mc.space4),
                Text(vm.botDifficulty.descriptionVi, style: mc.captionStyle),

                SizedBox(height: mc.space12),
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      'Tướng Máy tập: ${CombatCatalog.getSpec(vm.botChampion).nameVi}',
                      style: mc.bodyStrongStyle,
                    ),
                    ...ChampionId.values.map((ChampionId id) {
                      final bool selected = vm.botChampion == id;
                      return MindClockPressable(
                        key: ValueKey<String>('arena-bot-champion-${id.code}'),
                        selected: selected,
                        semanticLabel:
                            'Chọn tướng Máy tập ${CombatCatalog.getSpec(id).nameVi}',
                        onPressed: () => vm.selectBotChampion(id),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: mc.space8,
                            vertical: mc.space4,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? mc.sunriseSoft : mc.paper,
                            borderRadius: BorderRadius.circular(mc.radiusChip),
                            border: Border.all(
                              color: selected ? mc.sunrise : mc.outline,
                            ),
                          ),
                          child: Text(
                            CombatCatalog.getSpec(id).nameVi,
                            style: mc.chipLabelStyle,
                          ),
                        ),
                      );
                    }),
                  ],
                ),

                SizedBox(height: mc.space12),
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    MindClockStatusPill(
                      key: const ValueKey<String>('arena-seed-pill'),
                      label: 'Seed phát lại: #${vm.seed}',
                    ),
                    MindClockButton(
                      key: const ValueKey<String>('arena-reroll-seed'),
                      label: 'Đổi seed',
                      variant: MindClockButtonVariant.subtle,
                      expand: false,
                      onPressed: vm.nextPresetSeed,
                    ),
                  ],
                ),

                SizedBox(height: mc.space12),
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space8,
                  children: <Widget>[
                    _ToggleChip(
                      key: const ValueKey<String>('arena-toggle-no-timer'),
                      label: vm.noTimeLimit
                          ? 'Không giới hạn thời gian: Bật'
                          : 'Giới hạn ${vm.roundTimeLimitSeconds}s/lượt',
                      active: vm.noTimeLimit,
                      onTap: vm.toggleNoTimeLimit,
                    ),
                    ...SoloArenaViewModel.timePresetSeconds.map((int sec) {
                      final bool active =
                          !vm.noTimeLimit && vm.roundTimeLimitSeconds == sec;
                      return _ToggleChip(
                        key: ValueKey<String>('arena-timer-$sec'),
                        label: '${sec}s/lượt',
                        active: active,
                        onTap: () => vm.selectRoundTimeLimit(sec),
                      );
                    }),
                    _ToggleChip(
                      key: const ValueKey<String>('arena-toggle-reduce-motion'),
                      label: vm.reduceMotionOverride
                          ? 'Giảm chuyển động: Bật'
                          : 'Giảm chuyển động: Theo máy',
                      active: vm.reduceMotionOverride,
                      onTap: vm.toggleReduceMotion,
                    ),
                    _ToggleChip(
                      key: const ValueKey<String>('arena-toggle-sound'),
                      label: vm.soundEnabled
                          ? 'Âm thanh game: Bật'
                          : 'Âm thanh game: Tắt',
                      active: vm.soundEnabled,
                      onTap: vm.toggleSound,
                    ),
                    _ToggleChip(
                      key:
                          const ValueKey<String>('arena-toggle-asset-fallback'),
                      label: vm.simulateAssetFallback
                          ? 'Fallback lỗi asset: Đang bật'
                          : 'Fallback lỗi asset: Bình thường',
                      active: vm.simulateAssetFallback,
                      onTap: vm.toggleSimulateAssetFallback,
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: mc.space16),
          MindClockButton(
            key: const ValueKey<String>('arena-start-solo-match'),
            label: 'Bắt đầu Luyện đơn',
            icon: MindClockIconKind.play,
            onPressed: () {
              _clearInputs();
              vm.startSoloMatch(
                playerName: profile.alias,
                showLoadingScreen: true,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLoading(BuildContext context, SoloArenaViewModel vm) {
    final MindClockTheme mc = context.mc;
    final ChampionSpec playerSpec = CombatCatalog.getSpec(vm.playerChampion);
    final ChampionSpec botSpec = CombatCatalog.getSpec(vm.botChampion);
    final CafeBossSpec subjectBoss = CafePlayableRoster.bossForSubject(
      vm.selectedSubjectCode,
      seed: vm.seed,
    );
    final CafePlayableCharacter subjectMentor =
        CafePlayableRoster.mentorForSubject(vm.selectedSubjectCode);

    return SingleChildScrollView(
      key: const ValueKey<String>('arena-loading-screen'),
      padding: EdgeInsets.all(mc.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: EdgeInsets.all(mc.space20),
            decoration: BoxDecoration(
              color: mc.night,
              borderRadius: BorderRadius.circular(mc.radiusCard),
              border: Border.all(color: mc.sunrise),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                const MindClockBrandMark(size: 56),
                SizedBox(height: mc.space12),
                const MindClockStatusPill(
                  label: 'Luyện đơn · Đấu tập',
                ),
                SizedBox(height: mc.space12),
                Text(
                  'Đang chuẩn bị sân đấu...',
                  textAlign: TextAlign.center,
                  style: mc.screenTitleStyle.copyWith(color: mc.nightText),
                ),
                SizedBox(height: mc.space4),
                Text(
                  'Sân đấu: ${ArenaMapTheme.byId(vm.resolvedMapId).nameVi} · ${SubjectCatalog.nameFor(vm.selectedSubjectCode)} · $maxCombatRounds lượt\n'
                  'Boss: ${subjectBoss.nameVi} · Cố vấn: ${subjectMentor.nameVi}',
                  textAlign: TextAlign.center,
                  style: mc.captionStyle.copyWith(color: mc.nightText),
                ),
                SizedBox(height: mc.space20),
                Wrap(
                  spacing: mc.space12,
                  runSpacing: mc.space12,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    _LoadingFighterBadge(
                      name: vm.playerState.displayName,
                      championName: playerSpec.nameVi,
                      role: playerSpec.roleVi,
                      assetPath: playerSpec.portraitAssetPath,
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Image.asset(
                          'assets/cafe_v2/ui/match-vs-crest.png',
                          width: 48,
                          height: 48,
                          filterQuality: FilterQuality.none,
                          errorBuilder: (_, __, ___) => Text(
                            'VS',
                            style: mc.bodyStrongStyle.copyWith(color: mc.sunrise),
                          ),
                        ),
                        Text(
                          'VS',
                          style: mc.captionStyle.copyWith(
                            color: mc.sunrise,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    _LoadingFighterBadge(
                      name: subjectBoss.nameVi,
                      championName: botSpec.nameVi,
                      role: subjectBoss.subjectLabelVi,
                      assetPath: vm.simulateAssetFallback
                          ? botSpec.portraitAssetPath
                          : subjectBoss.portraitAssetPath,
                    ),
                  ],
                ),
                SizedBox(height: mc.space20),
                AnimatedBuilder(
                  animation: _loadingController,
                  builder: (BuildContext context, _) {
                    final double pct = 0.15 + 0.85 * _loadingController.value;
                    return Column(
                      children: <Widget>[
                        MindClockLoadingProgressBar(
                          value: pct,
                          onNightSurface: true,
                        ),
                        SizedBox(height: mc.space8),
                        Text(
                          pct >= 0.98
                              ? 'Sân đấu đã sẵn sàng.'
                              : 'Đang nạp bộ câu hỏi & hình ảnh kỹ năng...',
                          textAlign: TextAlign.center,
                          style: mc.captionStyle.copyWith(color: mc.nightText),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          SizedBox(height: mc.space16),
          MindClockButton(
            key: const ValueKey<String>('arena-enter-battle-now'),
            label: 'Vào trận ngay',
            icon: MindClockIconKind.play,
            onPressed: () {
              _loadingController.stop();
              vm.completeArenaLoading();
            },
          ),
          SizedBox(height: mc.space8),
          MindClockButton(
            key: const ValueKey<String>('arena-cancel-loading'),
            label: 'Quay lại chọn tướng',
            variant: MindClockButtonVariant.subtle,
            onPressed: () {
              _loadingController.stop();
              vm.cancelArenaLoading();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBattle(BuildContext context, SoloArenaViewModel vm) {
    final MindClockTheme mc = context.mc;
    final SoloApprovedQuestion? q = vm.currentQuestion;
    final bool isCompactStage = vm.phase == SoloBattlePhase.answering ||
        vm.phase == SoloBattlePhase.gradedUncertain ||
        vm.phase == SoloBattlePhase.gradedIncorrect;

    return SingleChildScrollView(
      key: const ValueKey<String>('arena-battle-scroll'),
      padding: EdgeInsets.all(mc.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Header gọn: Lượt luyện, Round, Seed, nút Bỏ qua/Tắt âm/Thoát
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Wrap(
                spacing: mc.space8,
                runSpacing: mc.space4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    'Chiến đấu KO · Bạn ${vm.playerState.hp} HP vs ${vm.botState.hp} HP',
                    key: const ValueKey<String>('arena-round-header'),
                    style: mc.sectionTitleStyle,
                  ),
                  if (vm.isCurrentRoundSecret)
                    const MindClockStatusPill(
                      label: 'Round bí mật (+1 Qi)',
                      accentWarm: true,
                    ),
                ],
              ),
              MindClockButton(
                key: const ValueKey<String>('arena-exit-battle'),
                label: 'Thoát luyện',
                variant: MindClockButtonVariant.subtle,
                expand: false,
                onPressed: vm.backToHub,
              ),
            ],
          ),
          SizedBox(height: mc.space8),
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space4,
            children: <Widget>[
              _ToggleChip(
                key: const ValueKey<String>('arena-battle-skip-fx'),
                label:
                    vm.skipEffects ? 'Bỏ qua hiệu ứng: Bật' : 'Bỏ qua hiệu ứng',
                active: vm.skipEffects,
                onTap: vm.toggleSkipEffects,
              ),
              _ToggleChip(
                key: const ValueKey<String>('arena-battle-sound'),
                label: vm.soundEnabled ? 'Âm: Bật' : 'Âm: Tắt',
                active: vm.soundEnabled,
                onTap: vm.toggleSound,
              ),
              MindClockStatusPill(label: 'Mã trận #${vm.seed}'),
            ],
          ),
          SizedBox(height: mc.space12),

          // Sân đấu: thu gọn khi đang giải câu để câu/ô trình bày luôn lớn hơn sân
          ArenaStageWidget(
            playerState: vm.playerState,
            botState: vm.botState,
            compact: isCompactStage,
            reduceMotion: vm.reduceMotionOverride,
            skipEffects: vm.skipEffects,
            soundEnabled: vm.soundEnabled,
            assetFallbackMode: vm.simulateAssetFallback,
            mapId: vm.resolvedMapId,
            playerLane: vm.playerLane,
            botAttackLane: vm.botAttackLane,
            dodgeActive: vm.dodgeActiveThisTurn,
            dodgeNoticeVi: vm.dodgeNoticeVi,
            onDodge: vm.phase == SoloBattlePhase.roundFeedback
                ? null
                : vm.triggerPlayerDodge,
            lastResolution: vm.phase == SoloBattlePhase.roundFeedback
                ? vm.lastResolution
                : null,
          ),
          SizedBox(height: mc.space8),
          Center(
            child: _RoundDial(
              roundNo: vm.currentRound,
              secondsLeft: vm.noTimeLimit
                  ? null
                  : (vm.remainingRoundSeconds ?? vm.roundTimeLimitSeconds),
            ),
          ),
          SizedBox(height: mc.space8),
          ArenaSkillHand(
            champion: vm.playerState.championId,
            options: vm.actionOptions,
            onAction: vm.chooseAction,
            qi: vm.playerState.qi,
            passiveTriggerCount: vm.playerState.passiveTriggerCount,
            onDodge: vm.phase == SoloBattlePhase.roundFeedback
                ? null
                : vm.triggerPlayerDodge,
            dodgeActive: vm.dodgeActiveThisTurn,
            autoCastSpecial: vm.autoCastSpecial,
            onToggleAutoCast: vm.toggleAutoCastSpecial,
          ),
          SizedBox(height: mc.space12),
          // Đề bài mở quyền ra đòn; bộ chiêu luôn có mặt trên sân.
          if (q != null)
            MindClockCard(
              highlighted: vm.phase == SoloBattlePhase.answering,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: mc.space8,
                    runSpacing: mc.space4,
                    children: <Widget>[
                      MindClockStatusPill(
                        label: SubjectCatalog.nameFor(q.subjectCode),
                      ),
                      MindClockStatusPill(
                        label: q.isAiGenerated
                            ? '${q.gradeBand} · Câu cá nhân hóa'
                            : q.gradeBand,
                      ),
                      if (vm.noTimeLimit)
                        const MindClockStatusPill(
                          label: 'Không giới hạn thời gian',
                        )
                      else
                        MindClockStatusPill(
                          key: const ValueKey<String>('arena-round-countdown'),
                          label:
                              'Thời gian còn: ${vm.remainingRoundSeconds ?? vm.roundTimeLimitSeconds}s',
                          accentWarm: (vm.remainingRoundSeconds ??
                                  vm.roundTimeLimitSeconds) <=
                              10,
                        ),
                    ],
                  ),
                  SizedBox(height: mc.space12),
                  MathFormulaText(
                    q.prompt,
                    key: const ValueKey<String>('arena-question-prompt'),
                    style: mc.sectionTitleStyle,
                  ),
                  SizedBox(height: mc.space8),
                  Text(
                    'Yêu cầu trình bày: ${q.reasoningPromptVi}',
                    style: mc.bodyStyle.copyWith(color: mc.inkMuted),
                  ),
                  if (vm.phase == SoloBattlePhase.answering) ...<Widget>[
                    SizedBox(height: mc.space12),
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: mc.space4,
                      children: <Widget>[
                        MindClockButton(
                          key: const ValueKey<String>(
                              'arena-quick-step-hint-chip'),
                          label: 'Điền khung bước biến đổi',
                          icon: MindClockIconKind.edit,
                          variant: MindClockButtonVariant.subtle,
                          expand: false,
                          onPressed: () {
                            if (_reasoningController.text.trim().isEmpty) {
                              _reasoningController.text =
                                  'Bước 1: Chuyển vế / áp dụng công thức.';
                            }
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: mc.space8),
                    // 4 thẻ chọn nhanh 1 chạm giúp giải trận mượt trên điện thoại (T087)
                    Builder(
                      builder: (BuildContext context) {
                        final List<SoloQuickChoice> quickChoices =
                            SoloTrainingQuestionBank.quickChoicesFor(q);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Chọn đáp án để kích hoạt chiêu',
                              style: mc.captionStyle,
                            ),
                            SizedBox(height: mc.space4),
                            _AnswerCardGrid(
                              choices: quickChoices,
                              onPick: (int idx) {
                                      _answerController.text =
                                          quickChoices[idx].answerValue;
                                      _reasoningController.text =
                                          quickChoices[idx].reasoningStep;
                                      vm.submitAnswer(
                                        answerText:
                                            quickChoices[idx].answerValue,
                                        reasoningText:
                                            quickChoices[idx].reasoningStep,
                                      );
                                    },
                            ),
                            SizedBox(height: mc.space12),
                          ],
                        );
                      },
                    ),
                    Text('Hoặc tự nhập đáp án', style: mc.bodyStrongStyle),
                    SizedBox(height: mc.space4),
                    TextField(
                      key: const ValueKey<String>('arena-answer-input'),
                      controller: _answerController,
                      decoration: InputDecoration(
                        hintText:
                            'Nhập đáp án (ví dụ: 8, 0,5, 2 A, x^2, 3/4, 25%)',
                        filled: true,
                        fillColor: mc.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(mc.radiusControl),
                          borderSide: BorderSide(color: mc.outline),
                        ),
                      ),
                    ),
                    SizedBox(height: mc.space8),
                    MathInputKeypad(
                      controller: _answerController,
                      compact: true,
                    ),
                    SizedBox(height: mc.space12),
                    Text(
                      'Bước trình bày (bắt buộc để kích hoạt chiêu)',
                      style: mc.bodyStrongStyle,
                    ),
                    SizedBox(height: mc.space4),
                    TextField(
                      key: const ValueKey<String>('arena-reasoning-input'),
                      controller: _reasoningController,
                      minLines: 3,
                      maxLines: 5,
                      decoration: InputDecoration(
                        hintText:
                            'Viết ngắn gọn 1–2 bước biến đổi hoặc công thức bạn áp dụng...',
                        filled: true,
                        fillColor: mc.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(mc.radiusControl),
                          borderSide: BorderSide(color: mc.outline),
                        ),
                      ),
                    ),
                    SizedBox(height: mc.space8),
                    MathInputKeypad(
                      key: const ValueKey<String>('arena-reasoning-keypad'),
                      controller: _reasoningController,
                      compact: true,
                    ),
                    SizedBox(height: mc.space16),
                    MindClockButton(
                      key: const ValueKey<String>('arena-submit-answer'),
                      label: 'Nộp bài & Chấm',
                      icon: MindClockIconKind.check,
                      onPressed: () {
                        vm.submitAnswer(
                          answerText: _answerController.text,
                          reasoningText: _reasoningController.text,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),

          // Phản hồi sau nộp theo 3 trạng thái
          if (vm.phase == SoloBattlePhase.gradedUncertain &&
              vm.lastGrading != null) ...<Widget>[
            SizedBox(height: mc.space12),
            MindClockCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const MindClockStatusPill(
                    key: ValueKey<String>('arena-grade-pill-uncertain'),
                    label: 'Kết quả: Chưa chắc (không phạt)',
                    accentWarm: true,
                  ),
                  SizedBox(height: mc.space8),
                  Text(vm.lastGrading!.feedbackVi, style: mc.bodyStyle),
                  SizedBox(height: mc.space12),
                  MindClockButton(
                    key: const ValueKey<String>('arena-uncertain-retry'),
                    label: 'Sửa lại chữ trình bày',
                    icon: MindClockIconKind.edit,
                    onPressed: vm.editSubmissionAgain,
                  ),
                  SizedBox(height: mc.space8),
                  MindClockButton(
                    key: const ValueKey<String>('arena-uncertain-swap'),
                    label: 'Đổi câu khác (không mất HP/lượt)',
                    icon: MindClockIconKind.book,
                    variant: MindClockButtonVariant.secondary,
                    onPressed: () {
                      _clearInputs();
                      vm.swapQuestionOnUncertain();
                    },
                  ),
                ],
              ),
            ),
          ],

          if (vm.phase == SoloBattlePhase.gradedIncorrect &&
              vm.lastGrading != null) ...<Widget>[
            SizedBox(height: mc.space12),
            MindClockCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const MindClockStatusPill(
                    key: ValueKey<String>('arena-grade-pill-incorrect'),
                    label: 'Kết quả: Chưa đúng',
                    accentWarm: true,
                  ),
                  SizedBox(height: mc.space8),
                  Text(vm.lastGrading!.feedbackVi, style: mc.bodyStyle),
                  if (vm.lastGrading!.oneStepHintVi != null) ...<Widget>[
                    SizedBox(height: mc.space8),
                    MindClockNoticeBanner(
                      message:
                          'Gợi ý 1 bước: ${vm.lastGrading!.oneStepHintVi!}',
                    ),
                  ],
                  SizedBox(height: mc.space12),
                  MindClockButton(
                    key: const ValueKey<String>('arena-incorrect-retry'),
                    label: 'Sửa bài & thử lại',
                    icon: MindClockIconKind.edit,
                    onPressed: vm.editSubmissionAgain,
                  ),
                  SizedBox(height: mc.space8),
                  MindClockButton(
                    key: const ValueKey<String>('arena-incorrect-continue'),
                    label: 'Tiếp tục lượt (không ra đòn)',
                    icon: MindClockIconKind.play,
                    variant: MindClockButtonVariant.secondary,
                    onPressed: vm.continueTurnAfterIncorrect,
                  ),
                  if (vm.lastGrading!.canRevealRubric) ...<Widget>[
                    SizedBox(height: mc.space8),
                    MindClockButton(
                      key: const ValueKey<String>('arena-toggle-rubric'),
                      label: vm.showRubricReveal
                          ? 'Ẩn cách chấm'
                          : 'Xem cách chấm',
                      icon: MindClockIconKind.info,
                      variant: MindClockButtonVariant.subtle,
                      onPressed: vm.toggleRubricReveal,
                    ),
                  ],
                  if (vm.showRubricReveal && q != null) _buildRubricBox(mc, q),
                ],
              ),
            ),
          ],

          // Cửa sổ chọn hành động (chỉ mở khi đúng rõ)
          if (vm.phase == SoloBattlePhase.choosingAction &&
              vm.lastGrading != null) ...<Widget>[
            SizedBox(height: mc.space12),
            MindClockCard(
              highlighted: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: mc.space8,
                    runSpacing: mc.space8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      const MindClockStatusPill(
                        key: ValueKey<String>('arena-grade-pill-correct'),
                        label: 'Kết quả: Đúng rõ',
                      ),
                      Text(
                        'Chọn đòn đánh hoặc chiêu (Qi hiện có: ${vm.playerState.qi}/$maxQi)',
                        style: mc.bodyStrongStyle,
                      ),
                    ],
                  ),
                  SizedBox(height: mc.space8),
                  Text(vm.lastGrading!.feedbackVi, style: mc.captionStyle),
                  SizedBox(height: mc.space12),
                  MindClockButton(
                    key: const ValueKey<String>('arena-toggle-rubric'),
                    label:
                        vm.showRubricReveal ? 'Ẩn cách chấm' : 'Xem cách chấm',
                    icon: MindClockIconKind.info,
                    variant: MindClockButtonVariant.subtle,
                    onPressed: vm.toggleRubricReveal,
                  ),
                  if (vm.showRubricReveal && q != null) _buildRubricBox(mc, q),
                ],
              ),
            ),
          ],

          // Phản hồi sau khi settle round
          if (vm.phase == SoloBattlePhase.roundFeedback &&
              vm.lastResolution != null) ...<Widget>[
            SizedBox(height: mc.space12),
            _buildRoundFeedbackCard(context, vm, q),
          ],
          SizedBox(height: mc.space24),
        ],
      ),
    );
  }

  Widget _buildRoundFeedbackCard(
    BuildContext context,
    SoloArenaViewModel vm,
    SoloApprovedQuestion? q,
  ) {
    final MindClockTheme mc = context.mc;
    final SoloRoundResolution res = vm.lastResolution!;
    final pDelta = res.settle.playerADelta;
    final bDelta = res.settle.playerBDelta;

    return MindClockCard(
      highlighted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Kết quả Round ${res.settle.roundNo}',
            key: const ValueKey<String>('arena-round-feedback-title'),
            style: mc.sectionTitleStyle,
          ),
          SizedBox(height: mc.space8),
          Text(
            'Bạn gây ${pDelta.rawDamageDealt} sát thương'
            '${pDelta.hpHealed > 0 ? " · hồi +${pDelta.hpHealed} HP" : ""}'
            '${pDelta.armorHealed > 0 ? " · hồi +${pDelta.armorHealed} Giáp" : ""}'
            '${pDelta.wardAddedInRound > 0 ? " · tạo +${pDelta.wardAddedInRound} Chắn" : ""}'
            ' · nhận +${pDelta.qiGained} Qi.',
            style: mc.bodyStyle,
          ),
          SizedBox(height: mc.space4),
          Text(
            '${res.botDecision.summaryVi} Bạn chịu ${pDelta.damageTaken} ST '
            '(Chắn ${pDelta.wardAbsorbed}, Giáp ${pDelta.armorDamageTaken}, HP ${pDelta.hpDamageTaken}).',
            style: mc.captionStyle.copyWith(color: mc.ink),
          ),
          if (pDelta.passiveTriggered &&
              pDelta.passiveEffectVi != null) ...<Widget>[
            SizedBox(height: mc.space8),
            MindClockNoticeBanner(
              message: 'Nội tại của bạn kích hoạt: ${pDelta.passiveEffectVi!}',
              isWarm: false,
            ),
          ],
          if (bDelta.passiveTriggered &&
              bDelta.passiveEffectVi != null) ...<Widget>[
            SizedBox(height: mc.space8),
            MindClockNoticeBanner(
              message: 'Nội tại Máy tập kích hoạt: ${bDelta.passiveEffectVi!}',
            ),
          ],
          SizedBox(height: mc.space12),
          MindClockButton(
            key: const ValueKey<String>('arena-next-round'),
            label: vm.matchFinished || vm.currentRound >= maxCombatRounds
                ? 'Xem tổng kết lượt luyện'
                : 'Sang Round ${vm.currentRound + 1}',
            icon: MindClockIconKind.play,
            onPressed: () {
              _clearInputs();
              vm.advanceAfterFeedback();
            },
          ),
          if (q != null) ...<Widget>[
            SizedBox(height: mc.space8),
            MindClockButton(
              key: const ValueKey<String>('arena-feedback-rubric'),
              label: vm.showRubricReveal ? 'Ẩn cách chấm' : 'Xem cách chấm',
              icon: MindClockIconKind.info,
              variant: MindClockButtonVariant.subtle,
              onPressed: vm.toggleRubricReveal,
            ),
            if (vm.showRubricReveal) _buildRubricBox(mc, q),
          ],
        ],
      ),
    );
  }

  Widget _buildRubricBox(MindClockTheme mc, SoloApprovedQuestion q) {
    return Padding(
      padding: EdgeInsets.only(top: mc.space8),
      child: Container(
        key: const ValueKey<String>('arena-rubric-reveal-box'),
        width: double.infinity,
        padding: EdgeInsets.all(mc.space12),
        decoration: BoxDecoration(
          color: mc.paper,
          borderRadius: BorderRadius.circular(mc.radiusControl),
          border: Border.all(color: mc.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Cách chấm (Rubric rev ${q.rubricRevision})',
              style: mc.bodyStrongStyle,
            ),
            SizedBox(height: mc.space4),
            ...q.gradingRubricStepsVi.map(
              (String step) => Padding(
                padding: EdgeInsets.only(bottom: mc.space4),
                child: Text('• $step',
                    style: mc.captionStyle.copyWith(color: mc.ink)),
              ),
            ),
            Text(
              'Lời giải ngắn: ${q.explanationAfterRevealVi}',
              style: mc.captionStyle.copyWith(color: mc.primary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(BuildContext context, SoloArenaViewModel vm) {
    final MindClockTheme mc = context.mc;
    final ChampionSpec playerSpec = CombatCatalog.getSpec(vm.playerChampion);
    final ChampionSpec botSpec = CombatCatalog.getSpec(vm.botChampion);
    final CafeBossSpec subjectBoss = CafePlayableRoster.bossForSubject(
      vm.selectedSubjectCode,
      seed: vm.seed,
    );
    final CafePlayableCharacter subjectMentor =
        CafePlayableRoster.mentorForSubject(vm.selectedSubjectCode);
    final bool playerWon = vm.playerState.hp > vm.botState.hp ||
        (vm.botState.hp == 0 && vm.playerState.hp > 0);
    final int starsEarned = !playerWon
        ? 0
        : (vm.playerState.hp >= 75 ? 3 : (vm.playerState.hp >= 45 ? 2 : 1));
    final bool disableMotion =
        vm.reduceMotionOverride || MediaQuery.disableAnimationsOf(context);

    return SingleChildScrollView(
      key: const ValueKey<String>('arena-summary-scroll'),
      padding: EdgeInsets.all(mc.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: mc.space16,
              vertical: mc.space12,
            ),
            decoration: BoxDecoration(
              color: mc.night,
              borderRadius: BorderRadius.circular(mc.radiusCard),
              border: Border.all(color: playerWon ? mc.sunrise : mc.nightError),
            ),
            child: Column(
              children: <Widget>[
                Image.asset(
                  playerWon
                      ? 'assets/cafe_v2/ui/victory-banner-frame.png'
                      : 'assets/cafe_v2/ui/defeat-banner-frame.png',
                  height: 64,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
                SizedBox(height: mc.space8),
                Text(
                  playerWon
                      ? 'CHIẾN THẮNG ${subjectBoss.nameVi.toUpperCase()} · VƯỢT ẢI ${'★' * starsEarned}${'☆' * (3 - starsEarned)}'
                      : 'CHƯA VƯỢT ẢI · ÔN LẠI CÙNG ${subjectMentor.nameVi.toUpperCase()}',
                  key: const ValueKey<String>('arena-summary-stage-banner'),
                  textAlign: TextAlign.center,
                  style: mc.bodyStrongStyle.copyWith(
                    color: playerWon ? mc.sunrise : mc.nightError,
                  ),
                ),
                SizedBox(height: mc.space4),
                Text(
                  playerWon
                      ? 'Cố vấn ${subjectMentor.nameVi} chúc mừng bạn chinh phục ${subjectBoss.subjectLabelVi}!'
                      : 'Mẹo từ ${subjectMentor.nameVi}: ${subjectBoss.counterStrategyVi}',
                  textAlign: TextAlign.center,
                  style: mc.captionStyle.copyWith(color: mc.nightText),
                ),
              ],
            ),
          ),
          SizedBox(height: mc.space12),
          const MindClockStatusPill(
            key: ValueKey<String>('arena-summary-local-pill'),
            label: 'Tổng kết trận đấu · Giao hữu',
          ),
          SizedBox(height: mc.space8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              ArenaSpriteActor(
                spec: playerSpec,
                facingRight: true,
                isBot: false,
                disableMotion: disableMotion,
                assetFallbackMode: vm.simulateAssetFallback,
                isWinner: playerWon,
                size: 74,
              ),
              SizedBox(width: mc.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      vm.summaryOutcomeTitleVi(),
                      key: const ValueKey<String>('arena-summary-outcome'),
                      style: mc.screenTitleStyle,
                    ),
                    SizedBox(height: mc.space4),
                    Text(vm.summaryFinishReasonVi(), style: mc.bodyStyle),
                  ],
                ),
              ),
            ],
          ),
          if (_lastAwardedMatchCoins != null) ...<Widget>[
            SizedBox(height: mc.space8),
            MindClockStatusPill(
              key: const ValueKey<String>('arena-summary-coins-pill'),
              label: 'Thưởng mỹ thuật: +$_lastAwardedMatchCoins Xu',
              accentWarm: false,
            ),
          ],
          SizedBox(height: mc.space12),
          MindClockCard(
            highlighted: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Thông số kết thúc trận',
                    style: mc.sectionTitleStyle),
                SizedBox(height: mc.space8),
                Text(
                  '• Bạn (${playerSpec.nameVi}): HP ${vm.playerState.hp}/$maxHp · Giáp ${vm.playerState.armor}/$maxArmor · Qi ${vm.playerState.qi}/$maxQi',
                  style: mc.bodyStrongStyle,
                ),
                SizedBox(height: mc.space4),
                Text(
                  '• Máy tập (${botSpec.nameVi}): HP ${vm.botState.hp}/$maxHp · Giáp ${vm.botState.armor}/$maxArmor · Qi ${vm.botState.qi}/$maxQi',
                  style: mc.bodyStyle,
                ),
                SizedBox(height: mc.space8),
                Text(
                  'Môn: ${SubjectCatalog.nameFor(vm.selectedSubjectCode)} · '
                  'Độ khó: ${vm.botDifficulty.labelVi} · Mã trận: #${vm.seed}',
                  style: mc.captionStyle,
                ),
              ],
            ),
          ),
          SizedBox(height: mc.space16),
          Text('Nhật ký từng round & phát lại (Replay)',
              style: mc.sectionTitleStyle),
          SizedBox(height: mc.space8),
          ...vm.history.map((SoloRoundHistoryItem item) {
            final bool expanded = _expandedSummaryRounds.contains(item.roundNo);
            return Padding(
              padding: EdgeInsets.only(bottom: mc.space8),
              child: MindClockCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: mc.space8,
                      runSpacing: mc.space4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text('Round ${item.roundNo}',
                            style: mc.bodyStrongStyle),
                        MindClockStatusPill(
                          label: item.playerGrade.labelVi,
                          accentWarm:
                              item.playerGrade != SoloGradeStatus.correct,
                        ),
                      ],
                    ),
                    SizedBox(height: mc.space4),
                    Text(item.question.prompt,
                        style: mc.captionStyle.copyWith(color: mc.ink)),
                    SizedBox(height: mc.space4),
                    Text(
                      'Bạn: gây ${item.resolution.settle.playerADelta.rawDamageDealt} ST, còn ${item.resolution.settle.playerADelta.newHp} HP · '
                      'Máy tập: gây ${item.resolution.settle.playerBDelta.rawDamageDealt} ST, còn ${item.resolution.settle.playerBDelta.newHp} HP',
                      style: mc.captionStyle,
                    ),
                    SizedBox(height: mc.space8),
                    MindClockButton(
                      key: ValueKey<String>(
                          'arena-summary-rubric-${item.roundNo}'),
                      label: expanded ? 'Ẩn cách chấm' : 'Xem cách chấm',
                      variant: MindClockButtonVariant.subtle,
                      expand: false,
                      onPressed: () {
                        setState(() {
                          if (expanded) {
                            _expandedSummaryRounds.remove(item.roundNo);
                          } else {
                            _expandedSummaryRounds.add(item.roundNo);
                          }
                        });
                      },
                    ),
                    if (expanded) _buildRubricBox(mc, item.question),
                  ],
                ),
              ),
            );
          }),
          SizedBox(height: mc.space12),
          if (playerWon) ...<Widget>[
            MindClockButton(
              key: const ValueKey<String>('arena-next-stage'),
              label: 'Vượt ải tiếp theo →',
              icon: MindClockIconKind.play,
              onPressed: () {
                _clearInputs();
                _expandedSummaryRounds.clear();
                vm.replayNextStage(
                  playerName: widget.guestViewModel.profile.alias,
                  showLoadingScreen: true,
                );
              },
            ),
            SizedBox(height: mc.space8),
          ],
          MindClockButton(
            key: const ValueKey<String>('arena-replay-same-seed'),
            label: 'Đấu lại cùng mã trận (#${vm.seed})',
            icon: MindClockIconKind.play,
            variant: playerWon
                ? MindClockButtonVariant.secondary
                : MindClockButtonVariant.primary,
            onPressed: () {
              _clearInputs();
              _expandedSummaryRounds.clear();
              vm.replayWithSameSeed(
                playerName: widget.guestViewModel.profile.alias,
                showLoadingScreen: true,
              );
            },
          ),
          SizedBox(height: mc.space8),
          MindClockButton(
            key: const ValueKey<String>('arena-back-to-setup'),
            label: 'Đổi môn / đổi tướng',
            icon: MindClockIconKind.edit,
            variant: MindClockButtonVariant.secondary,
            onPressed: () {
              _clearInputs();
              _expandedSummaryRounds.clear();
              vm.openSoloSetup(profile: widget.guestViewModel.profile);
            },
          ),
          SizedBox(height: mc.space8),
          MindClockButton(
            key: const ValueKey<String>('arena-back-to-hub'),
            label: 'Về Đấu trường',
            variant: MindClockButtonVariant.subtle,
            onPressed: () {
              _clearInputs();
              _expandedSummaryRounds.clear();
              vm.backToHub();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showChampionDetailSheet(
    BuildContext context,
    ChampionSpec spec,
  ) async {
    final MindClockTheme mc = context.mc;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: mc.paper,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(mc.radiusCard)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            key:
                ValueKey<String>('arena-champion-detail-sheet-${spec.id.code}'),
            padding: EdgeInsets.all(mc.space20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ArenaSpriteActor(
                      spec: spec,
                      facingRight: true,
                      isBot: false,
                      disableMotion: MediaQuery.disableAnimationsOf(context),
                      assetFallbackMode: false,
                      size: 88,
                    ),
                    SizedBox(width: mc.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(spec.nameVi, style: mc.screenTitleStyle),
                          SizedBox(height: mc.space4),
                          MindClockStatusPill(
                            label: spec.roleVi,
                            accentWarm: false,
                          ),
                          SizedBox(height: mc.space8),
                          Text(
                            '$baseHp HP · $baseArmor Giáp · Tối đa $maxQi Qi · $maxCombatRounds Round',
                            style: mc.captionStyle,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: mc.space12),
                Text(spec.loreVi, style: mc.bodyStyle),
                SizedBox(height: mc.space16),
                MindClockCard(
                  highlighted: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Nội tại: ${spec.passiveNameVi}',
                        style: mc.sectionTitleStyle,
                      ),
                      SizedBox(height: mc.space4),
                      Text(spec.passiveDescriptionVi, style: mc.bodyStyle),
                    ],
                  ),
                ),
                SizedBox(height: mc.space12),
                _ChampionSkillDetailRow(
                  title:
                      'Đánh thường ($basicAttackQiCost Qi · $basicAttackDamage ST)',
                  assetPath: CombatCatalog.basicAttackAssetPath,
                  descriptionVi: spec.basicAttackDescriptionVi,
                ),
                SizedBox(height: mc.space8),
                _ChampionSkillDetailRow(
                  title:
                      'Chiêu 1 · ${spec.skill1.nameVi} (${spec.skill1.qiCost} Qi · ${spec.skill1.damage} ST)',
                  assetPath: spec.skill1.iconAssetPath,
                  descriptionVi: spec.skill1.descriptionVi,
                ),
                SizedBox(height: mc.space8),
                _ChampionSkillDetailRow(
                  title:
                      'Chiêu 2 · ${spec.skill2.nameVi} (${spec.skill2.qiCost} Qi · ${spec.skill2.damage} ST)',
                  assetPath: spec.skill2.iconAssetPath,
                  descriptionVi: spec.skill2.descriptionVi,
                ),
                SizedBox(height: mc.space16),
                MindClockButton(
                  key: const ValueKey<String>('arena-champion-detail-close'),
                  label: 'Đóng xem chi tiết',
                  variant: MindClockButtonVariant.secondary,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ChampionPortraitThumb extends StatelessWidget {
  const _ChampionPortraitThumb({
    required this.assetPath,
    required this.fallbackInitials,
    required this.size,
    required this.highlighted,
  });

  final String assetPath;
  final String fallbackInitials;
  final double size;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: mc.night,
        borderRadius: BorderRadius.circular(mc.radiusControl),
        border: Border.all(
          color: highlighted ? mc.primary : mc.outline,
          width: highlighted ? 1.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(mc.radiusControl - 1),
        child: Image.asset(
          assetPath,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Center(
            child: Text(
              fallbackInitials.substring(0, 2).toUpperCase(),
              style: mc.sectionTitleStyle.copyWith(color: mc.nightText),
            ),
          ),
        ),
      ),
    );
  }
}

class _SkillIconThumb extends StatelessWidget {
  const _SkillIconThumb({
    required this.assetPath,
    required this.size,
  });

  final String assetPath;
  final double size;
  final bool dimmed = false;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return Opacity(
      opacity: dimmed ? 0.5 : 1.0,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: mc.night,
          borderRadius: BorderRadius.circular(mc.radiusChip),
          border: Border.all(color: mc.outline),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(mc.radiusChip - 1),
          child: Image.asset(
            assetPath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Center(
              child: MindClockIcon(
                MindClockIconKind.arena,
                color: mc.sunrise,
                size: size * 0.55,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChampionSkillDetailRow extends StatelessWidget {
  const _ChampionSkillDetailRow({
    required this.title,
    required this.assetPath,
    required this.descriptionVi,
  });

  final String title;
  final String assetPath;
  final String descriptionVi;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(mc.space12),
      decoration: BoxDecoration(
        color: mc.surface,
        borderRadius: BorderRadius.circular(mc.radiusControl),
        border: Border.all(color: mc.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _SkillIconThumb(assetPath: assetPath, size: 48),
          SizedBox(width: mc.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: mc.bodyStrongStyle),
                SizedBox(height: mc.space4),
                Text(descriptionVi, style: mc.captionStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return MindClockPressable(
      onPressed: onTap,
      selected: active,
      semanticLabel: label,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: mc.space12,
          vertical: mc.space8,
        ),
        decoration: BoxDecoration(
          color: active ? mc.primarySoft : mc.paper,
          borderRadius: BorderRadius.circular(mc.radiusChip),
          border: Border.all(color: active ? mc.primary : mc.outline),
        ),
        child: Text(
          label,
          style: mc.chipLabelStyle.copyWith(color: mc.ink),
        ),
      ),
    );
  }
}

class _LoadingFighterBadge extends StatelessWidget {
  const _LoadingFighterBadge({
    required this.name,
    required this.championName,
    required this.role,
    required this.assetPath,
  });

  final String name;
  final String championName;
  final String role;
  final String assetPath;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return Container(
      width: 128,
      padding: EdgeInsets.all(mc.space12),
      decoration: BoxDecoration(
        color: mc.nightSurface,
        borderRadius: BorderRadius.circular(mc.radiusCard),
        border: Border.all(color: mc.outline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _ChampionPortraitThumb(
            assetPath: assetPath,
            fallbackInitials: championName,
            size: 64,
            highlighted: true,
          ),
          SizedBox(height: mc.space8),
          Text(
            name,
            textAlign: TextAlign.center,
            style: mc.captionStyle.copyWith(color: mc.sunrise),
          ),
          Text(
            championName,
            textAlign: TextAlign.center,
            style: mc.bodyStrongStyle.copyWith(color: mc.nightText),
          ),
          Text(
            role,
            textAlign: TextAlign.center,
            style: mc.captionStyle.copyWith(color: mc.nightText),
          ),
        ],
      ),
    );
  }
}

/// Đồng hồ tròn giữa sân: số giây còn lại (khi có giới hạn) hoặc số lượt.
class _RoundDial extends StatelessWidget {
  const _RoundDial({required this.roundNo, required this.secondsLeft});

  final int roundNo;
  final int? secondsLeft;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final bool urgent = secondsLeft != null && secondsLeft! <= 10;
    final TextScaler cappedScaler = MediaQuery.textScalerOf(context).clamp(
      minScaleFactor: 1.0,
      maxScaleFactor: 1.35,
    );
    return Semantics(
      label: secondsLeft == null
          ? 'Lượt $roundNo, không giới hạn thời gian'
          : 'Lượt $roundNo, còn $secondsLeft giây',
      child: Container(
        key: const ValueKey<String>('arena-round-dial'),
        constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: mc.night,
          border: Border.all(
            color: urgent ? mc.nightError : mc.sunrise,
            width: 3,
          ),
        ),
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                secondsLeft == null ? '$roundNo' : '$secondsLeft',
                textScaler: cappedScaler,
                style: mc.sectionTitleStyle.copyWith(
                  color: urgent ? mc.nightError : mc.nightText,
                ),
              ),
              Text(
                secondsLeft == null ? 'lượt' : 'giây',
                textScaler: cappedScaler,
                style: mc.captionStyle.copyWith(
                  color: urgent ? mc.nightError : mc.sunrise,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lưới 2×2 thẻ đáp án A–D; chạm một thẻ là nộp kèm bước trình bày ngắn.
class _AnswerCardGrid extends StatelessWidget {
  const _AnswerCardGrid({required this.choices, required this.onPick});

  final List<SoloQuickChoice> choices;
  final ValueChanged<int> onPick;

  static const List<String> _letters = <String>['A', 'B', 'C', 'D'];

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    Widget card(int idx) => MindClockPressable(
          key: ValueKey<String>('arena-quick-card-$idx'),
          semanticLabel: 'Đáp án ${_letters[idx]}: ${choices[idx].label}',
          onPressed: () => onPick(idx),
          child: Container(
            padding: EdgeInsets.all(mc.space8),
            decoration: BoxDecoration(
              color: mc.sunriseSoft,
              borderRadius: BorderRadius.circular(mc.radiusControl),
              border: Border.all(color: mc.sunrise, width: 1.5),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: mc.night,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _letters[idx],
                    textScaler: MediaQuery.textScalerOf(context).clamp(
                      minScaleFactor: 1.0,
                      maxScaleFactor: 1.35,
                    ),
                    style: mc.bodyStrongStyle.copyWith(color: mc.sunrise),
                  ),
                ),
                SizedBox(width: mc.space8),
                Expanded(
                  child: MathFormulaText(
                    choices[idx].label,
                    style: mc.bodyStrongStyle.copyWith(color: mc.ink),
                  ),
                ),
              ],
            ),
          ),
        );

    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < choices.length; i += 2) {
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: mc.space8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: card(i)),
              SizedBox(width: mc.space8),
              Expanded(
                child: i + 1 < choices.length ? card(i + 1) : const SizedBox(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}
