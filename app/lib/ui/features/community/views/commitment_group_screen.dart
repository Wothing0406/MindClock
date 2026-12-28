import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/personal_api_client.dart';
import '../../../../domain/models/alarm_config.dart';
import '../../../../domain/models/cafe_pact_quest_models.dart';
import '../../../../domain/models/commitment_group_models.dart';
import '../../../../domain/models/community_models.dart';
import '../../../../domain/services/alarm_scheduler_service.dart';
import '../../../../domain/services/community_repository.dart';
import '../../../../domain/services/diagnostic_question_bank.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mam_pet_view.dart';
import '../../../core/widgets/math_formula_text.dart';
import '../../../core/widgets/mindclock_avatar_view.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../../core/widgets/mindclock_pressable.dart';
import '../../guest_shell/view_models/guest_workspace_view_model.dart';
import '../../guest_shell/views/diagnostic_practice_sheet.dart';
import 'exam_matrix_vault_screen.dart';

class CommitmentGroupScreen extends StatefulWidget {
  const CommitmentGroupScreen({
    super.key,
    required this.repository,
    this.initialGroupId,
    this.alarmScheduler,
    this.workspaceViewModel,
    this.apiClient,
    this.onOpenGroupRaceExam,
  });

  final CommunityRepository repository;
  final String? initialGroupId;
  final AlarmSchedulerService? alarmScheduler;
  final GuestWorkspaceViewModel? workspaceViewModel;
  final PersonalApiClient? apiClient;
  final VoidCallback? onOpenGroupRaceExam;

  @override
  State<CommitmentGroupScreen> createState() => _CommitmentGroupScreenState();
}

class _CommitmentGroupScreenState extends State<CommitmentGroupScreen> {
  static const List<(int, int)> _presetTimes = <(int, int)>[
    (19, 30),
    (20, 0),
    (20, 30),
    (21, 0),
  ];
  static const List<String> _groupSubjects = <String>[
    'TOAN',
    'VAT_LY',
    'HOA_HOC',
    'TIENG_ANH',
    'NGU_VAN',
  ];

  CommitmentGroupHub? _hub;
  List<PublicStudentProfile> _friends = const <PublicStudentProfile>[];
  List<FriendRequestItem> _incomingFriendRequests = const <FriendRequestItem>[];
  bool _loading = true;
  bool _loadFailed = false;
  bool _saving = false;
  bool _schedulingAlarm = false;
  String? _feedback;
  String? _selectedGroupId;

  late final AlarmSchedulerService _effectiveAlarmScheduler;
  int _agreedHour = 20;
  int _agreedMinute = 0;
  String _agreedSubjectCode = 'TOAN';
  int _stakePotCoins = 20;
  AlarmSyncStatus? _groupAlarmSyncStatus;
  String? _groupAlarmStatusNoteVi;

  @override
  void initState() {
    super.initState();
    _effectiveAlarmScheduler = widget.alarmScheduler ??
        (Platform.environment.containsKey('FLUTTER_TEST')
            ? const UnboundAlarmSchedulerService()
            : AndroidMethodChannelAlarmSchedulerService());
    _selectedGroupId = widget.initialGroupId;
    _load();
  }

  CommitmentGroupDetail? get _currentGroup {
    final List<CommitmentGroupDetail> groups =
        _hub?.groups ?? const <CommitmentGroupDetail>[];
    if (groups.isEmpty) return null;
    return groups.firstWhere(
      (CommitmentGroupDetail item) => item.groupId == _selectedGroupId,
      orElse: () => groups.first,
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final CommitmentGroupHub hub =
          await widget.repository.fetchCommitmentGroupHub();
      final List<PublicStudentProfile> friends =
          hub.groups.any((CommitmentGroupDetail g) => g.isOwner)
              ? await widget.repository.fetchFriends()
              : const <PublicStudentProfile>[];
      List<FriendRequestItem> incomingFriends = const <FriendRequestItem>[];
      try {
        final ({List<FriendRequestItem> incoming, List<FriendRequestItem> outgoing}) rq =
            await widget.repository.fetchFriendRequests();
        incomingFriends = rq.incoming;
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _hub = hub;
        _loadFailed = false;
        _selectedGroupId = hub.groups.any((CommitmentGroupDetail item) =>
                item.groupId == _selectedGroupId)
            ? _selectedGroupId
            : hub.group?.groupId;
        _friends = friends;
        _incomingFriendRequests = incomingFriends;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
        _feedback = 'Chưa tải được nhóm. Kiểm tra mạng rồi thử lại.';
      });
    }
  }

  Future<void> _act(Future<void> Function() action, String success) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _feedback = null;
    });
    try {
      await action();
      await _load();
      if (!mounted) return;
      setState(() => _feedback = success);
    } catch (_) {
      if (!mounted) return;
      setState(() => _feedback = 'Thao tác chưa hoàn tất. Hãy thử lại.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _copyGroupCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    setState(() => _feedback = 'Đã sao chép mã nhóm $code.');
  }

  Future<void> _openCreateGroupDialog() async {
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController petCtrl = TextEditingController(text: 'Mầm');
    final bool? created = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final MindClockTheme mc = context.mc;
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setLocal) => AlertDialog(
            backgroundColor: mc.surface,
            title: Text('Tạo nhóm giữ chuỗi', style: mc.sectionTitleStyle),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    'Tối đa 4 thành viên. Cả nhóm hoàn thành trong ngày để cộng +1 Chuỗi.',
                    style: mc.captionStyle,
                  ),
                  SizedBox(height: mc.space12),
                  TextField(
                    key: const ValueKey<String>('group-screen-create-name'),
                    controller: nameCtrl,
                    onChanged: (_) => setLocal(() {}),
                    decoration: const InputDecoration(labelText: 'Tên nhóm'),
                    maxLength: 60,
                  ),
                  TextField(
                    key: const ValueKey<String>('group-screen-create-pet'),
                    controller: petCtrl,
                    decoration: const InputDecoration(labelText: 'Tên pet nhóm'),
                    maxLength: 40,
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Hủy'),
              ),
              FilledButton(
                key: const ValueKey<String>('group-screen-create-submit'),
                onPressed: nameCtrl.text.trim().length < 2
                    ? null
                    : () => Navigator.of(dialogContext).pop(true),
                child: const Text('Tạo nhóm'),
              ),
            ],
          ),
        );
      },
    );

    if (created == true && mounted) {
      final String name = nameCtrl.text.trim();
      final String petName =
          petCtrl.text.trim().isEmpty ? 'Mầm' : petCtrl.text.trim();
      await _act(
        () => widget.repository.createCommitmentGroup(name: name, petName: petName),
        'Đã tạo nhóm "$name". Chia sẻ mã để mời bạn vào giữ chuỗi!',
      );
    }
    nameCtrl.dispose();
    petCtrl.dispose();
  }

  Future<void> _openJoinByCodeDialog() async {
    final TextEditingController codeCtrl = TextEditingController();
    final bool? submitted = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final MindClockTheme mc = context.mc;
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setLocal) => AlertDialog(
            backgroundColor: mc.surface,
            title: Text('Nhập mã vào nhóm', style: mc.sectionTitleStyle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Nhập mã 6 ký tự từ trưởng nhóm để gửi yêu cầu tham gia.',
                  style: mc.captionStyle,
                ),
                SizedBox(height: mc.space12),
                TextField(
                  key: const ValueKey<String>('group-screen-join-code'),
                  controller: codeCtrl,
                  onChanged: (_) => setLocal(() {}),
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Mã nhóm'),
                  maxLength: 12,
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Hủy'),
              ),
              FilledButton(
                key: const ValueKey<String>('group-screen-join-submit'),
                onPressed: codeCtrl.text.trim().length < 4
                    ? null
                    : () => Navigator.of(dialogContext).pop(true),
                child: const Text('Gửi yêu cầu'),
              ),
            ],
          ),
        );
      },
    );

    if (submitted == true && mounted) {
      final String code = codeCtrl.text.trim().toUpperCase();
      await _act(
        () => widget.repository.requestCommitmentJoin(code),
        'Đã gửi yêu cầu tham gia mã $code.',
      );
    }
    codeCtrl.dispose();
  }

  Future<void> _openBusyTodayDialog(CommitmentGroupDetail group) async {
    String selectedReason = 'exam';
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final MindClockTheme mc = context.mc;
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setLocal) => AlertDialog(
            backgroundColor: mc.surface,
            title: Text('Xin phép bận hôm nay', style: mc.sectionTitleStyle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Khi bạn báo bận (${group.pet.myBusyQuotaUsed}/${group.pet.myBusyQuotaLimit} lượt tháng này), các bạn còn lại hoàn thành sẽ bảo lưu nguyên Chuỗi nhóm thay vì tụt về 0.',
                  style: mc.captionStyle,
                ),
                SizedBox(height: mc.space12),
                Wrap(
                  spacing: mc.space8,
                  runSpacing: mc.space8,
                  children: <Widget>[
                    for (final (String code, String label) in const <(String, String)>[
                      ('exam', 'Đi thi / Kiểm tra'),
                      ('family', 'Việc gia đình'),
                      ('sick', 'Nghỉ ốm'),
                    ])
                      ChoiceChip(
                        key: ValueKey<String>('group-busy-reason-$code'),
                        label: Text(label),
                        selected: selectedReason == code,
                        onSelected: (_) => setLocal(() => selectedReason = code),
                      ),
                  ],
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Đóng'),
              ),
              FilledButton(
                key: const ValueKey<String>('group-busy-confirm-btn'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Xác nhận bảo lưu'),
              ),
            ],
          ),
        );
      },
    );

    if (confirmed == true && mounted) {
      await _act(
        () => widget.repository.reportCommitmentBusyToday(
          group.groupId,
          reason: selectedReason,
        ),
        'Đã ghi nhận xin phép bận hôm nay · Chuỗi nhóm sẽ được bảo lưu.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final List<CommitmentGroupDetail> groups =
        _hub?.groups ?? const <CommitmentGroupDetail>[];
    final CommitmentGroupDetail? group = _currentGroup;
    final int limit = _hub?.membershipLimit ?? 3;

    return Scaffold(
      backgroundColor: mc.paper,
      appBar: AppBar(
        backgroundColor: mc.paper,
        elevation: 0,
        title: Text('Nhóm giữ chuỗi', style: mc.sectionTitleStyle),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('group-screen-join-action'),
            tooltip: 'Nhập mã nhóm',
            onPressed: _saving ? null : _openJoinByCodeDialog,
            icon: MindClockIcon(MindClockIconKind.lock, color: mc.ink),
          ),
          IconButton(
            key: const ValueKey<String>('group-screen-create-action'),
            tooltip: 'Tạo nhóm mới',
            onPressed: (_saving || groups.length >= limit)
                ? null
                : _openCreateGroupDialog,
            icon: MindClockIcon(MindClockIconKind.plus, color: mc.primary),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? Center(child: Text('Đang tải nhóm...', style: mc.bodyStrongStyle))
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: EdgeInsets.all(mc.space20),
                  children: <Widget>[
                    if (_feedback != null) ...<Widget>[
                      MindClockNoticeBanner(message: _feedback!, isWarm: false),
                      SizedBox(height: mc.space12),
                    ],
                    if ((_hub?.incomingInvites ??
                            const <CommitmentGroupInviteItem>[])
                        .isNotEmpty) ...<Widget>[
                      Text('Lời mời vào nhóm', style: mc.sectionTitleStyle),
                      SizedBox(height: mc.space8),
                      if (_incomingFriendRequests.isNotEmpty) ...<Widget>[
                        Text('Lời mời kết bạn', style: mc.sectionTitleStyle),
                        SizedBox(height: mc.space8),
                        for (final FriendRequestItem fr in _incomingFriendRequests)
                          Padding(
                            padding: EdgeInsets.only(bottom: mc.space8),
                            child: MindClockCard(
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      '${fr.peer.alias} muốn kết bạn giữ chuỗi',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: mc.bodyStrongStyle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  MindClockButton(
                                    label: 'Đồng ý',
                                    icon: MindClockIconKind.check,
                                    expand: false,
                                    onPressed: _saving
                                        ? null
                                        : () => _act(
                                              () => widget.repository.respondFriendRequest(
                                                fr.requestId,
                                                'accept',
                                              ),
                                              'Đã kết bạn với ${fr.peer.alias}.',
                                            ),
                                  ),
                                  const SizedBox(width: 6),
                                  MindClockButton(
                                    label: 'Từ chối',
                                    variant: MindClockButtonVariant.subtle,
                                    expand: false,
                                    onPressed: _saving
                                        ? null
                                        : () => _act(
                                              () => widget.repository.respondFriendRequest(
                                                fr.requestId,
                                                'decline',
                                              ),
                                              'Đã từ chối lời mời kết bạn.',
                                            ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        SizedBox(height: mc.space8),
                      ],
                      for (final CommitmentGroupInviteItem invite
                          in _hub!.incomingInvites)
                        Padding(
                          padding: EdgeInsets.only(bottom: mc.space8),
                          child: MindClockCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(invite.groupName, style: mc.bodyStrongStyle),
                                Text('Từ ${invite.inviterAlias}',
                                    style: mc.captionStyle),
                                SizedBox(height: mc.space8),
                                Wrap(
                                  spacing: mc.space8,
                                  runSpacing: mc.space8,
                                  children: <Widget>[
                                    MindClockButton(
                                      label: 'Tham gia',
                                      icon: MindClockIconKind.check,
                                      expand: false,
                                      onPressed: _saving
                                          ? null
                                          : () => _act(
                                                () => widget.repository
                                                    .respondCommitmentInvite(
                                                        invite.inviteId, 'accept'),
                                                'Đã tham gia nhóm.',
                                              ),
                                    ),
                                    MindClockButton(
                                      label: 'Từ chối',
                                      variant: MindClockButtonVariant.subtle,
                                      expand: false,
                                      onPressed: _saving
                                          ? null
                                          : () => _act(
                                                () => widget.repository
                                                    .respondCommitmentInvite(
                                                        invite.inviteId,
                                                        'decline'),
                                                'Đã từ chối lời mời.',
                                              ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      SizedBox(height: mc.space12),
                    ],
                    if (_loadFailed && _hub == null)
                      _buildErrorStateCard(mc)
                    else if (groups.isEmpty)
                      _buildEmptyHero(mc)
                    else ...<Widget>[
                      _buildGroupSwitcher(mc, groups, group!, limit),
                      SizedBox(height: mc.space12),
                      _buildGroupHeroCard(mc, group),
                      SizedBox(height: mc.space16),
                      _buildGroupStudyScheduleAndRaceCard(mc, group),
                      SizedBox(height: mc.space16),
                      _buildMistakeBountyBoardCard(mc, group),
                      SizedBox(height: mc.space16),
                      _buildGroupStreakRulesCard(mc, group),
                      SizedBox(height: mc.space16),
                      _buildMembersSection(mc, group),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildErrorStateCard(MindClockTheme mc) {
    return Container(
      key: const ValueKey<String>('group-screen-error-card'),
      padding: EdgeInsets.all(mc.space20),
      decoration: BoxDecoration(
        color: mc.surface,
        borderRadius: BorderRadius.circular(mc.radiusPaper),
        border: Border.all(color: mc.error),
      ),
      child: Column(
        children: <Widget>[
          Text(
            'Chưa tải được nhóm',
            textAlign: TextAlign.center,
            style: mc.sectionTitleStyle.copyWith(color: mc.ink),
          ),
          SizedBox(height: mc.space8),
          Text(
            'Kiểm tra mạng rồi bấm thử lại để tải danh sách nhóm của bạn.',
            textAlign: TextAlign.center,
            style: mc.captionStyle.copyWith(color: mc.inkMuted),
          ),
          SizedBox(height: mc.space16),
          MindClockButton(
            key: const ValueKey<String>('group-retry-load-btn'),
            label: 'Thử lại',
            icon: MindClockIconKind.check,
            onPressed: _load,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyHero(MindClockTheme mc) {
    return Container(
      key: const ValueKey<String>('group-screen-empty-hero'),
      padding: EdgeInsets.all(mc.space24),
      decoration: BoxDecoration(
        color: mc.surface,
        borderRadius: BorderRadius.circular(mc.radiusPaper),
        border: Border.all(color: mc.outline),
      ),
      child: Column(
        children: <Widget>[
          const MamPetView(stage: 1, reaction: MamPetReaction.idle, size: 108),
          SizedBox(height: mc.space12),
          Text(
            'Giữ chuỗi cùng bạn bè',
            textAlign: TextAlign.center,
            style: mc.sectionTitleStyle.copyWith(color: mc.ink),
          ),
          SizedBox(height: mc.space8),
          Text(
            'Mỗi nhóm tối đa 4 người cùng hẹn giờ học mỗi ngày.',
            textAlign: TextAlign.center,
            style: mc.captionStyle.copyWith(color: mc.inkMuted),
          ),
          SizedBox(height: mc.space16),
          MindClockButton(
            key: const ValueKey<String>('group-empty-create-btn'),
            label: 'Tạo nhóm',
            icon: MindClockIconKind.plus,
            onPressed: _saving ? null : _openCreateGroupDialog,
          ),
          SizedBox(height: mc.space8),
          MindClockButton(
            key: const ValueKey<String>('group-empty-join-btn'),
            label: 'Nhập mã nhóm',
            icon: MindClockIconKind.lock,
            variant: MindClockButtonVariant.secondary,
            onPressed: _saving ? null : _openJoinByCodeDialog,
          ),
        ],
      ),
    );
  }

  Widget _buildGroupSwitcher(
    MindClockTheme mc,
    List<CommitmentGroupDetail> groups,
    CommitmentGroupDetail selected,
    int limit,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Nhóm của bạn (${groups.length}/$limit)',
          style: mc.captionStyle,
        ),
        SizedBox(height: mc.space8),
        Wrap(
          spacing: mc.space8,
          runSpacing: mc.space8,
          children: groups.map((CommitmentGroupDetail item) {
            final bool isActive = item.groupId == selected.groupId;
            return MindClockPressable(
              key: ValueKey<String>('group-chip-${item.groupId}'),
              onPressed: () => setState(() => _selectedGroupId = item.groupId),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: mc.space12,
                  vertical: mc.space8,
                ),
                decoration: BoxDecoration(
                  color: isActive ? mc.primary : mc.surface,
                  borderRadius: BorderRadius.circular(mc.radiusControl),
                  border: Border.all(
                    color: isActive ? mc.primary : mc.outline,
                  ),
                ),
                child: Text(
                  '${item.name} · ${item.pet.milestoneLabelVi}',
                  style: mc.captionStyle.copyWith(
                    color: isActive ? mc.onPrimary : mc.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            );
          }).toList(growable: false),
        ),
      ],
    );
  }

  Widget _buildGroupHeroCard(MindClockTheme mc, CommitmentGroupDetail group) {
    final CommitmentPetSummary pet = group.pet;
    final int totalMembers = group.members.isEmpty ? 1 : group.members.length;
    final double ratio =
        (pet.todayCareCount / totalMembers).clamp(0.0, 1.0).toDouble();

    return Container(
      key: const ValueKey<String>('group-screen-hero-card'),
      padding: EdgeInsets.all(mc.space20),
      decoration: BoxDecoration(
        color: mc.surface,
        borderRadius: BorderRadius.circular(mc.radiusPaper),
        border: Border.all(
          color: pet.allMembersDoneToday ? mc.sunrise : mc.primary,
          width: 1.5,
        ),
      ),
      child: Column(
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: mc.space8,
            runSpacing: mc.space8,
            children: <Widget>[
              Text(
                group.name,
                style: mc.sectionTitleStyle.copyWith(color: mc.ink),
              ),
              MindClockPressable(
                key: const ValueKey<String>('group-copy-code-btn'),
                onPressed: () => _copyGroupCode(group.groupCode),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: mc.space12,
                    vertical: mc.space4,
                  ),
                  decoration: BoxDecoration(
                    color: mc.primarySoft,
                    borderRadius: BorderRadius.circular(mc.radiusChip),
                    border: Border.all(color: mc.primary.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    'Mã: ${group.groupCode} (Chép)',
                    style: mc.captionStyle.copyWith(
                      color: mc.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: mc.space12),
          MamPetView(
            stage: pet.stage,
            reaction: pet.allMembersDoneToday
                ? MamPetReaction.celebrate
                : (pet.todayCareCount > 0
                    ? MamPetReaction.happy
                    : MamPetReaction.idle),
            size: 112,
          ),
          SizedBox(height: mc.space8),
          Text(
            '${pet.name} · ${pet.stageLabelVi}',
            style: mc.bodyStrongStyle.copyWith(color: mc.ink),
          ),
          SizedBox(height: mc.space8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: mc.space8,
            runSpacing: mc.space8,
            children: <Widget>[
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: mc.space12,
                  vertical: mc.space4,
                ),
                decoration: BoxDecoration(
                  color: mc.sunriseSoft,
                  borderRadius: BorderRadius.circular(mc.radiusChip),
                ),
                child: Text(
                  pet.currentStreakDays > 0
                      ? '${pet.milestoneLabelVi} (${pet.currentStreakDays} ngày)'
                      : 'Chưa mở chuỗi',
                  style: mc.captionStyle.copyWith(
                    color: mc.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: mc.space12,
                  vertical: mc.space4,
                ),
                decoration: BoxDecoration(
                  color: mc.primarySoft,
                  borderRadius: BorderRadius.circular(mc.radiusChip),
                ),
                child: Text(
                  'Hôm nay ${pet.todayCareCount}/$totalMembers người',
                  style: mc.captionStyle.copyWith(
                    color: mc.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: mc.space12),
          ClipRRect(
            borderRadius: BorderRadius.circular(mc.radiusChip),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: mc.primarySoft,
              valueColor: AlwaysStoppedAnimation<Color>(
                pet.allMembersDoneToday ? mc.sunrise : mc.primary,
              ),
            ),
          ),
          SizedBox(height: mc.space8),
          Text(
            pet.allMembersDoneToday
                ? 'Cả nhóm đã hoàn thành hôm nay!'
                : (pet.streakPreservedToday
                    ? 'Hôm nay có ${pet.busyCountToday} bạn báo bận · Đang bảo lưu ${pet.milestoneLabelVi}.'
                    : 'Cả nhóm cùng hoàn thành trong ngày để tăng +1 Chuỗi.'),
            textAlign: TextAlign.center,
            style: mc.captionStyle.copyWith(color: mc.inkMuted),
          ),
          SizedBox(height: mc.space12),
          MindClockButton(
            key: const ValueKey<String>('group-busy-today-btn'),
            label: pet.busyTodayByMe ? 'Đã báo bận' : 'Báo bận hôm nay',
            icon: MindClockIconKind.shield,
            variant: MindClockButtonVariant.secondary,
            onPressed: (_saving ||
                    pet.busyTodayByMe ||
                    pet.myBusyQuotaUsed >= pet.myBusyQuotaLimit)
                ? null
                : () => _openBusyTodayDialog(group),
          ),
          if (!group.isPrimary) ...<Widget>[
            SizedBox(height: mc.space12),
            MindClockButton(
              label: 'Đặt làm nhóm chính',
              icon: MindClockIconKind.sunrise,
              variant: MindClockButtonVariant.secondary,
              onPressed: _saving
                  ? null
                  : () => _act(
                        () => widget.repository
                            .setPrimaryCommitmentGroup(group.groupId),
                        'Đã đặt làm nhóm chính.',
                      ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMembersSection(
      MindClockTheme mc, CommitmentGroupDetail group) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Thành viên (${group.members.length}/${group.maxMembers})',
          style: mc.sectionTitleStyle,
        ),
        SizedBox(height: mc.space8),
        for (final CommitmentGroupMemberItem m in group.members)
          Padding(
            padding: EdgeInsets.only(bottom: mc.space8),
            child: MindClockCard(
              padding: EdgeInsets.all(mc.space12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      MindClockAvatarView(avatarId: m.avatarId, size: 42),
                      SizedBox(width: mc.space12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(m.alias, style: mc.bodyStrongStyle),
                            Text(
                              m.role == 'owner' ? 'Trưởng nhóm' : 'Thành viên',
                              style: mc.captionStyle,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (group.isOwner && m.role != 'owner') ...<Widget>[
                    SizedBox(height: mc.space8),
                    MindClockButton(
                      label: 'Mời ra',
                      variant: MindClockButtonVariant.subtle,
                      expand: false,
                      onPressed: _saving
                          ? null
                          : () => _act(
                                () => widget.repository.removeCommitmentMember(
                                  group.groupId,
                                  m.userId,
                                ),
                                'Đã mời thành viên rời nhóm.',
                              ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        if (group.isOwner && group.pendingRequests.isNotEmpty) ...<Widget>[
          SizedBox(height: mc.space12),
          Text('Yêu cầu xin vào nhóm', style: mc.sectionTitleStyle),
          SizedBox(height: mc.space8),
          for (final CommitmentJoinRequestItem req in group.pendingRequests)
            Padding(
              padding: EdgeInsets.only(bottom: mc.space8),
              child: MindClockCard(
                child: Row(
                  children: <Widget>[
                    Expanded(
                        child: Text(req.alias, style: mc.bodyStrongStyle)),
                    MindClockButton(
                      label: 'Duyệt',
                      expand: false,
                      onPressed: _saving
                          ? null
                          : () => _act(
                                () => widget.repository.respondCommitmentJoinRequest(
                                  group.groupId,
                                  req.requestId,
                                  'accept',
                                ),
                                'Đã duyệt thành viên mới.',
                              ),
                    ),
                  ],
                ),
              ),
            ),
        ],
        if (group.isOwner &&
            group.members.length < group.maxMembers &&
            _friends.isNotEmpty) ...<Widget>[
          SizedBox(height: mc.space12),
          Text('Mời bạn bè vào giữ chuỗi', style: mc.sectionTitleStyle),
          SizedBox(height: mc.space8),
          for (final PublicStudentProfile f in _friends)
            if (!group.members
                .any((CommitmentGroupMemberItem m) => m.userId == f.userId))
              Padding(
                padding: EdgeInsets.only(bottom: mc.space8),
                child: MindClockCard(
                  padding: EdgeInsets.all(mc.space12),
                  child: Row(
                    children: <Widget>[
                      MindClockAvatarView(avatarId: f.avatarId, size: 38),
                      SizedBox(width: mc.space12),
                      Expanded(
                        child: Text(f.alias, style: mc.bodyStrongStyle),
                      ),
                      MindClockButton(
                        label: 'Mời',
                        icon: MindClockIconKind.plus,
                        expand: false,
                        onPressed: _saving
                            ? null
                            : () => _act(
                                  () => widget.repository.inviteCommitmentFriend(
                                    group.groupId,
                                    f.userId,
                                  ),
                                  'Đã gửi lời mời tới ${f.alias}.',
                                ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ],
    );
  }

  String _formatHhMm(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  Future<void> _scheduleAgreedGroupAlarm(CommitmentGroupDetail group) async {
    if (_schedulingAlarm) return;
    setState(() => _schedulingAlarm = true);
    try {
      final String timeLabel = _formatHhMm(_agreedHour, _agreedMinute);
      final String subjLabel =
          DiagnosticQuestionBank.subjectLabelOf(_agreedSubjectCode);
      final AlarmConfig config = AlarmConfig(
        id: 'group_study_${group.groupId}',
        hour: _agreedHour,
        minute: _agreedMinute,
        repeatWeekdays: const <int>[1, 2, 3, 4, 5, 6, 7],
        enabled: true,
        mode: AlarmMode.challenge,
        challengeStyle: AlarmChallengeStyle.miniQuiz,
        subjectRule: AlarmSubjectRule.fixedSubject,
        subjectCode: _agreedSubjectCode,
        label: 'Giờ học nhóm ${group.name} · Môn $subjLabel',
      );
      final AlarmScheduleResult res;
      if (widget.workspaceViewModel != null && widget.alarmScheduler == null) {
        res = await widget.workspaceViewModel!.saveAlarm(config);
      } else {
        res = await _effectiveAlarmScheduler.scheduleAlarm(config);
        if (widget.workspaceViewModel != null) {
          await widget.workspaceViewModel!.saveAlarm(config);
        }
      }
      if (!mounted) return;
      setState(() {
        _groupAlarmSyncStatus = res.status;
        if (res.status == AlarmSyncStatus.scheduledReady) {
          _groupAlarmStatusNoteVi =
              'Đã đặt chuông lúc $timeLabel (Môn $subjLabel) cho nhóm ${group.name}.';
        } else {
          _groupAlarmStatusNoteVi =
              'Đã lưu giờ học nhóm lúc $timeLabel (Môn $subjLabel) · ${res.messageVi}';
        }
        _feedback = _groupAlarmStatusNoteVi;
      });
    } finally {
      if (mounted) {
        setState(() => _schedulingAlarm = false);
      }
    }
  }

  Future<void> _createAndScheduleGroupPact(CommitmentGroupDetail group) async {
    if (_saving || _schedulingAlarm) return;
    final String timeStr = _formatHhMm(_agreedHour, _agreedMinute);
    final int stake = _stakePotCoins;
    if (stake > 0 &&
        widget.workspaceViewModel != null &&
        widget.workspaceViewModel!.cafeEconomy.cafeCoins < stake) {
      setState(() {
        _feedback =
            'Ví hiện chưa đủ $stake Xu để mở Hũ Kèo. Bạn có thể chọn "Không cược Xu".';
      });
      return;
    }
    setState(() {
      _saving = true;
      _feedback = null;
    });
    try {
      await widget.repository.createGroupSchedule(
        group.groupId,
        localTime: timeStr,
        subjectCode: _agreedSubjectCode,
        label: 'Hẹn học nhóm ${group.name}',
        stakeCoins: stake,
      );
      if (stake > 0 && widget.workspaceViewModel != null) {
        await widget.workspaceViewModel!.spendCafeCoins(
          cost: stake,
          reasonVi: 'Góp Hũ Kèo $stake Xu hẹn học nhóm ${group.name}',
          category: 'group_pot_stake',
        );
      }
      await _scheduleAgreedGroupAlarm(group);
      await _load();
      if (!mounted) return;
      setState(() {
        _feedback = stake > 0
            ? 'Đã mở kèo lúc $timeStr và góp $stake Xu vào Hũ Kèo nhóm!'
            : 'Đã gửi lịch hẹn học nhóm lúc $timeStr.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _feedback = e.toString().contains('Xu')
            ? 'Chưa đủ 20 Xu để mở Hũ Kèo. Bạn có thể chọn "Không cược Xu".'
            : 'Chưa tạo được kèo hẹn nhóm. Hãy thử lại.';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _acceptGroupPactSchedule(
    CommitmentGroupDetail group,
    CommitmentGroupScheduleItem sched,
  ) async {
    if (_saving) return;
    final bool needsStake = sched.stakeCoins > 0 && sched.myStakedCoins == 0;
    if (needsStake &&
        widget.workspaceViewModel != null &&
        widget.workspaceViewModel!.cafeEconomy.cafeCoins < sched.stakeCoins) {
      setState(() {
        _feedback = 'Cần ${sched.stakeCoins} Xu để góp vào Hũ Kèo nhóm.';
      });
      return;
    }
    setState(() {
      _saving = true;
      _feedback = null;
    });
    try {
      await widget.repository.acceptGroupSchedule(
        sched.scheduleId,
        joinPot: true,
      );
      if (needsStake && widget.workspaceViewModel != null) {
        await widget.workspaceViewModel!.spendCafeCoins(
          cost: sched.stakeCoins,
          reasonVi: 'Nhận kèo & góp ${sched.stakeCoins} Xu nhóm ${group.name}',
          category: 'group_pot_stake',
        );
      }
      final List<String> parts = sched.localTime.split(':');
      if (parts.length == 2) {
        _agreedHour = int.tryParse(parts[0]) ?? _agreedHour;
        _agreedMinute = int.tryParse(parts[1]) ?? _agreedMinute;
      }
      _agreedSubjectCode = sched.subjectCode;
      await _scheduleAgreedGroupAlarm(group);
      await _load();
      if (!mounted) return;
      setState(() {
        _feedback = needsStake
            ? 'Đã nhận kèo lúc ${sched.localTime} và góp ${sched.stakeCoins} Xu vào Hũ Kèo!'
            : 'Đã nhận kèo hẹn học lúc ${sched.localTime}.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _feedback = 'Chưa đủ Xu hoặc thao tác chưa hoàn tất. Hãy thử lại.';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openPostBountyDialog(CommitmentGroupDetail group) async {
    final List<DiagnosticQuestion> candidates = DiagnosticQuestionBank.catalog
        .where(
          (DiagnosticQuestion q) =>
              q.questionFormat == 'mcq' && q.options.length >= 4,
        )
        .take(4)
        .toList(growable: false);
    if (candidates.isEmpty) return;
    String chosenQid = candidates.first.id;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final MindClockTheme mc = context.mc;
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setLocal) => AlertDialog(
            backgroundColor: mc.surface,
            title: Text('Đăng câu nhờ cứu bồ', style: mc.sectionTitleStyle),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Chọn câu bạn đang vướng để nhờ đồng đội giải thích. Người giải đúng đầu tiên nhận +15 Xu.',
                    style: mc.captionStyle,
                  ),
                  SizedBox(height: mc.space12),
                  for (int i = 0; i < candidates.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ChoiceChip(
                        key: ValueKey<String>('group-pick-bounty-q-$i'),
                        label: MathFormulaText(
                          '${DiagnosticQuestionBank.subjectLabelOf(candidates[i].subjectCode)}: ${candidates[i].prompt}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        selected: chosenQid == candidates[i].id,
                        onSelected: (_) =>
                            setLocal(() => chosenQid = candidates[i].id),
                      ),
                    ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Hủy'),
              ),
              FilledButton(
                key: const ValueKey<String>('group-post-bounty-submit'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Đăng lên nhóm'),
              ),
            ],
          ),
        );
      },
    );
    if (confirmed == true && mounted) {
      await _act(
        () => widget.repository.createGroupBounty(
          group.groupId,
          questionId: chosenQid,
        ),
        'Đã đăng câu hỏi lên Bảng Cứu Bồ của nhóm.',
      );
    }
  }

  Future<void> _openRescueBountyDialog(
    CommitmentGroupDetail group,
    CommitmentMistakeBountyItem bounty,
  ) async {
    final bool? rescued = await showDialog<bool>(
      context: context,
      builder: (_) => _RescueBountyDialog(
        repository: widget.repository,
        groupId: group.groupId,
        bounty: bounty,
      ),
    );
    if (rescued == true && mounted) {
      if (widget.workspaceViewModel != null) {
        await widget.workspaceViewModel!.recordPactOutcome(
          mode: CafePactMode.deep60,
          rewardCoins: bounty.rewardCoins,
          reasonVi: 'Cứu bồ câu hỏi cho ${bounty.authorAlias}',
          nextEmotion: CafeCharacterEmotion.proud,
        );
      }
      await _load();
      if (!mounted) return;
      setState(() {
        _feedback =
            'Cứu bồ thành công! Bạn nhận +${bounty.rewardCoins} Xu và lời giải đã gửi tới ${bounty.authorAlias}.';
      });
    }
  }
  Future<void> _pickCustomGroupTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _agreedHour, minute: _agreedMinute),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _agreedHour = picked.hour;
      _agreedMinute = picked.minute;
    });
  }

  Widget _buildGroupStudyScheduleAndRaceCard(
    MindClockTheme mc,
    CommitmentGroupDetail group,
  ) {
    final String timeStr = _formatHhMm(_agreedHour, _agreedMinute);
    final String subjLabel =
        DiagnosticQuestionBank.subjectLabelOf(_agreedSubjectCode);
    final int doneCount = group.pet.todayCareCount;
    final int totalMembers = group.members.isEmpty ? 1 : group.members.length;
    final bool qualifiesGroupStreak =
        totalMembers == 1 ? doneCount >= 1 : doneCount >= 2;
    final bool canLaunchExam =
        widget.onOpenGroupRaceExam != null || widget.workspaceViewModel != null;

    return Container(
      key: const ValueKey<String>('group-study-schedule-card'),
      padding: EdgeInsets.all(mc.space16),
      decoration: BoxDecoration(
        color: mc.surface,
        borderRadius: BorderRadius.circular(mc.radiusPaper),
        border: Border.all(color: mc.primary, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Hẹn Chuông Học Nhóm',
            style: mc.sectionTitleStyle.copyWith(color: mc.ink),
          ),
          SizedBox(height: mc.space12),
          Text(
            'Giờ hẹn ($timeStr):',
            style: mc.bodyStrongStyle.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              for (final (int h, int m) in _presetTimes)
                ChoiceChip(
                  key: ValueKey<String>(
                      'group-time-chip-${h.toString().padLeft(2, "0")}${m.toString().padLeft(2, "0")}'),
                  selected: _agreedHour == h && _agreedMinute == m,
                  selectedColor: mc.primarySoft,
                  label: Text(
                    _formatHhMm(h, m),
                    style: mc.chipLabelStyle.copyWith(fontSize: 13),
                  ),
                  onSelected: (_) => setState(() {
                    _agreedHour = h;
                    _agreedMinute = m;
                  }),
                ),
              ActionChip(
                key: const ValueKey<String>('group-custom-time-btn'),
                label: Text(
                  'Giờ khác',
                  style: mc.chipLabelStyle.copyWith(fontSize: 13),
                ),
                onPressed: _pickCustomGroupTime,
              ),
            ],
          ),
          SizedBox(height: mc.space8),
          Text(
            'Môn học chung ($subjLabel):',
            style: mc.bodyStrongStyle.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              for (final String code in _groupSubjects)
                ChoiceChip(
                  key: ValueKey<String>('group-subj-chip-$code'),
                  selected: _agreedSubjectCode == code,
                  selectedColor: mc.primarySoft,
                  label: Text(
                    DiagnosticQuestionBank.subjectLabelOf(code),
                    style: mc.chipLabelStyle.copyWith(fontSize: 13),
                  ),
                  onSelected: (_) => setState(() {
                    _agreedSubjectCode = code;
                  }),
                ),
            ],
          ),
          SizedBox(height: mc.space12),
          Text(
            'Hũ Kèo giữ kỷ luật nhóm:',
            style: mc.bodyStrongStyle.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              ChoiceChip(
                key: const ValueKey<String>('group-pot-stake-20'),
                selected: _stakePotCoins == 20,
                selectedColor: mc.sunriseSoft,
                label: Text(
                  'Góp Hũ Kèo 20 Xu',
                  style: mc.chipLabelStyle.copyWith(fontSize: 13),
                ),
                onSelected: (_) => setState(() => _stakePotCoins = 20),
              ),
              ChoiceChip(
                key: const ValueKey<String>('group-pot-stake-0'),
                selected: _stakePotCoins == 0,
                selectedColor: mc.primarySoft,
                label: Text(
                  'Không cược Xu',
                  style: mc.chipLabelStyle.copyWith(fontSize: 13),
                ),
                onSelected: (_) => setState(() => _stakePotCoins = 0),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _stakePotCoins > 0
                ? 'Dậy đúng hẹn & hoàn thành thử thách hôm đó sẽ nhận lại 20 Xu + thưởng 10 Xu.'
                : 'Chỉ đặt lịch hẹn chuông chung, không góp Xu vào hũ.',
            style: mc.captionStyle.copyWith(color: mc.inkMuted),
          ),
          SizedBox(height: mc.space12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              MindClockButton(
                key: const ValueKey<String>('group-create-pot-schedule-btn'),
                label: _stakePotCoins > 0
                    ? 'Tạo kèo & Góp 20 Xu'
                    : 'Gửi kèo hẹn nhóm',
                icon: MindClockIconKind.sunrise,
                expand: false,
                onPressed: (_saving || _schedulingAlarm)
                    ? null
                    : () => _createAndScheduleGroupPact(group),
              ),
              MindClockButton(
                key: const ValueKey<String>('group-schedule-alarm-btn'),
                label:
                    _schedulingAlarm ? 'Đang đặt chuông...' : 'Bật chuông nhóm',
                icon: MindClockIconKind.bell,
                variant: MindClockButtonVariant.secondary,
                expand: false,
                onPressed: _schedulingAlarm
                    ? null
                    : () => _scheduleAgreedGroupAlarm(group),
              ),
            ],
          ),
          if (group.schedules.isNotEmpty) ...<Widget>[
            SizedBox(height: mc.space12),
            for (final CommitmentGroupScheduleItem s in group.schedules)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  key: ValueKey<String>('group-schedule-item-${s.scheduleId}'),
                  width: double.infinity,
                  padding: EdgeInsets.all(mc.space12),
                  decoration: BoxDecoration(
                    color: mc.sunriseSoft,
                    borderRadius: BorderRadius.circular(mc.radiusControl),
                    border: Border.all(color: mc.sunrise),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            '${s.localTime} · Môn ${DiagnosticQuestionBank.subjectLabelOf(s.subjectCode)}',
                            style: mc.bodyStrongStyle.copyWith(color: mc.ink),
                          ),
                          if (s.stakeCoins > 0)
                            Text(
                              'Hũ Kèo: ${s.potTotalCoins} Xu',
                              key: ValueKey<String>(
                                'group-pot-total-${s.scheduleId}',
                              ),
                              style: mc.captionStyle.copyWith(
                                color: mc.ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (s.myDecision == 'accepted' &&
                          (s.stakeCoins == 0 || s.myStakedCoins > 0))
                        Text(
                          s.myStakedCoins > 0
                              ? 'Đã nhận kèo · Đã góp ${s.myStakedCoins} Xu vào hũ'
                              : 'Đã nhận kèo hẹn giờ',
                          style: mc.captionStyle.copyWith(
                            color: mc.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      else
                        MindClockButton(
                          key: ValueKey<String>(
                            'group-accept-pot-btn-${s.scheduleId}',
                          ),
                          label: s.stakeCoins > 0
                              ? 'Nhận kèo · Góp ${s.stakeCoins} Xu'
                              : 'Nhận kèo hẹn học',
                          icon: MindClockIconKind.check,
                          expand: false,
                          onPressed: _saving
                              ? null
                              : () => _acceptGroupPactSchedule(group, s),
                        ),
                    ],
                  ),
                ),
              ),
          ],
          if (_groupAlarmStatusNoteVi != null) ...<Widget>[
            SizedBox(height: mc.space8),
            Container(
              key: const ValueKey<String>('group-alarm-sync-status-pill'),
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _groupAlarmSyncStatus == AlarmSyncStatus.scheduledReady
                    ? mc.primarySoft
                    : mc.sunriseSoft,
                borderRadius: BorderRadius.circular(mc.radiusControl),
                border: Border.all(
                  color: _groupAlarmSyncStatus == AlarmSyncStatus.scheduledReady
                      ? mc.primary
                      : mc.sunrise,
                ),
              ),
              child: Text(
                _groupAlarmStatusNoteVi!,
                style: mc.captionStyle.copyWith(
                  color: mc.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          SizedBox(height: mc.space12),
          Container(
            key: const ValueKey<String>('group-checkin-and-race-section'),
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
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      'Tiến độ hôm nay: $doneCount/$totalMembers thành viên',
                      style: mc.bodyStrongStyle.copyWith(
                        fontSize: 14.5,
                        color: qualifiesGroupStreak ? mc.primary : mc.ink,
                      ),
                    ),
                    Text(
                      group.pet.allMembersDoneToday
                          ? 'Đã xong hôm nay'
                          : 'Hẹn lúc $timeStr',
                      style: mc.captionStyle.copyWith(
                        color: group.pet.allMembersDoneToday
                            ? mc.primary
                            : mc.sunrise,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final CommitmentGroupMemberItem m in group.members)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          m.alias,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: mc.bodyStrongStyle.copyWith(
                            fontSize: 13.5,
                            color: m.isSelf ? mc.primary : mc.ink,
                          ),
                        ),
                        Text(
                          m.role == 'owner' ? 'Trưởng nhóm' : 'Thành viên',
                          style: mc.captionStyle.copyWith(
                            color: mc.inkMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (canLaunchExam) ...<Widget>[
                  const SizedBox(height: 6),
                  MindClockButton(
                    key: const ValueKey<String>('group-open-race-exam-btn'),
                    label: 'Làm đề nhóm',
                    icon: MindClockIconKind.check,
                    onPressed: () {
                      if (widget.onOpenGroupRaceExam != null) {
                        widget.onOpenGroupRaceExam!();
                        return;
                      }
                      if (widget.workspaceViewModel != null) {
                        showDiagnosticPracticeSheet(
                          context: context,
                          workspaceViewModel: widget.workspaceViewModel!,
                          initialSubjectCode: _agreedSubjectCode,
                          initialQuestionCount: 12,
                          initialTimedTransition: true,
                        );
                      }
                    },
                  ),
                ],
                const SizedBox(height: 6),
                MindClockButton(
                  key: const ValueKey<String>('group-open-matrix-vault-btn'),
                  label: 'Ma trận nhóm',
                  icon: MindClockIconKind.book,
                  variant: MindClockButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ExamMatrixVaultScreen(
                        apiClient: widget.apiClient,
                        initialScope: 'group',
                        activeGroupId: group.groupId,
                        defaultGradeLevel:
                            widget.workspaceViewModel?.profile.gradeLevel ??
                                'Lớp 12',
                        defaultSubjectCode: _agreedSubjectCode,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMistakeBountyBoardCard(
    MindClockTheme mc,
    CommitmentGroupDetail group,
  ) {
    return Container(
      key: const ValueKey<String>('group-bounty-board-card'),
      padding: EdgeInsets.all(mc.space16),
      decoration: BoxDecoration(
        color: mc.surface,
        borderRadius: BorderRadius.circular(mc.radiusPaper),
        border: Border.all(color: mc.outline, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                'Bảng Cứu Bồ Lỗi Sai',
                style: mc.sectionTitleStyle.copyWith(color: mc.ink),
              ),
              MindClockButton(
                key: const ValueKey<String>('group-post-bounty-btn'),
                label: 'Đăng câu nhờ cứu',
                icon: MindClockIconKind.plus,
                variant: MindClockButtonVariant.secondary,
                expand: false,
                onPressed: _saving ? null : () => _openPostBountyDialog(group),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Giải đúng và ghi lời giải ngắn cho câu bạn cùng nhóm đang vướng để nhận +15 Xu.',
            style: mc.captionStyle.copyWith(color: mc.inkMuted),
          ),
          SizedBox(height: mc.space12),
          if (group.bounties.isEmpty)
            Text(
              'Chưa có câu hỏi nào đang chờ cứu bồ trong nhóm.',
              key: const ValueKey<String>('group-bounty-empty-note'),
              style: mc.captionStyle.copyWith(color: mc.inkMuted),
            )
          else
            for (final CommitmentMistakeBountyItem b in group.bounties)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  key: ValueKey<String>('group-bounty-item-${b.bountyId}'),
                  width: double.infinity,
                  padding: EdgeInsets.all(mc.space12),
                  decoration: BoxDecoration(
                    color: b.status == 'rescued' ? mc.primarySoft : mc.paper,
                    borderRadius: BorderRadius.circular(mc.radiusControl),
                    border: Border.all(
                      color: b.status == 'rescued' ? mc.primary : mc.outline,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            '${b.authorAlias} · ${DiagnosticQuestionBank.subjectLabelOf(b.subjectCode)}',
                            style: mc.bodyStrongStyle.copyWith(color: mc.ink),
                          ),
                          Text(
                            '+${b.rewardCoins} Xu',
                            style: mc.captionStyle.copyWith(
                              color: mc.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      MathFormulaText(
                        b.promptExcerpt,
                        style: mc.bodyStyle.copyWith(color: mc.ink),
                      ),
                      const SizedBox(height: 8),
                      if (b.status == 'rescued')
                        MathFormulaText(
                          'Đã được ${b.rescuerAlias ?? 'đồng đội'} cứu: ${b.rescuerNoteVi ?? ''}',
                          key: ValueKey<String>(
                            'group-bounty-rescued-${b.bountyId}',
                          ),
                          style: mc.captionStyle.copyWith(
                            color: mc.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      else if (b.isMine)
                        Text(
                          'Đang chờ bạn cùng nhóm giải giúp',
                          key: ValueKey<String>(
                            'group-bounty-mine-pending-${b.bountyId}',
                          ),
                          style: mc.captionStyle.copyWith(color: mc.inkMuted),
                        )
                      else
                        MindClockButton(
                          key: ValueKey<String>(
                            'group-rescue-bounty-btn-${b.bountyId}',
                          ),
                          label: 'Cứu bồ (+${b.rewardCoins} Xu)',
                          icon: MindClockIconKind.check,
                          expand: false,
                          onPressed: _saving
                              ? null
                              : () => _openRescueBountyDialog(group, b),
                        ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildGroupStreakRulesCard(
    MindClockTheme mc,
    CommitmentGroupDetail group,
  ) {
    return Container(
      key: const ValueKey<String>('group-streak-rules-card'),
      padding: EdgeInsets.all(mc.space16),
      decoration: BoxDecoration(
        color: mc.sunriseSoft,
        borderRadius: BorderRadius.circular(mc.radiusPaper),
        border: Border.all(color: mc.sunrise, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Quy Tắc Tách Bạch Chuỗi Cá Nhân & Chuỗi Nhóm',
            style: mc.bodyStrongStyle.copyWith(fontSize: 15.5, color: mc.ink),
          ),
          const SizedBox(height: 6),
          Text(
            '1. Chuỗi Cá Nhân: Tăng +1 ngày ngay khi riêng bạn hoàn thành báo thức học hoặc đề cá nhân trong ngày (bạn cùng nhóm vắng mặt cũng không làm mất chuỗi riêng của bạn).',
            style: mc.captionStyle.copyWith(color: mc.ink, height: 1.38),
          ),
          const SizedBox(height: 4),
          Text(
            '2. Chuỗi Nhóm (${group.pet.milestoneLabelVi}): Chỉ tăng +1 ngày khi đến giờ chuông hẹn có từ 2 thành viên trở lên cùng điểm danh vào bàn đúng giờ và hoàn thành đề đua điểm của nhóm.',
            style: mc.captionStyle.copyWith(color: mc.ink, height: 1.38),
          ),
          const SizedBox(height: 4),
          Text(
            '3. Bảo lưu khi bận: Thành viên bận đột xuất cần bấm "Báo bận hôm nay" trước giờ hẹn (tối đa ${group.pet.myBusyQuotaLimit} lượt) hoặc dùng Khiên Bảo Lưu để giữ Chuỗi Nhóm.',
            style: mc.captionStyle.copyWith(color: mc.ink, height: 1.38),
          ),
        ],
      ),
    );
  }
}

class _RescueBountyDialog extends StatefulWidget {
  const _RescueBountyDialog({
    required this.repository,
    required this.groupId,
    required this.bounty,
  });

  final CommunityRepository repository;
  final String groupId;
  final CommitmentMistakeBountyItem bounty;

  @override
  State<_RescueBountyDialog> createState() => _RescueBountyDialogState();
}

class _RescueBountyDialogState extends State<_RescueBountyDialog> {
  final TextEditingController _noteCtrl = TextEditingController();
  int? _chosenIdx;
  bool _submitting = false;
  String? _dialogError;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || _chosenIdx == null || _noteCtrl.text.trim().length < 8) {
      return;
    }
    setState(() {
      _submitting = true;
      _dialogError = null;
    });
    try {
      final Map<String, dynamic> res =
          await widget.repository.rescueGroupBounty(
        widget.groupId,
        widget.bounty.bountyId,
        answerPayload: _chosenIdx!,
        explanationVi: _noteCtrl.text.trim(),
      );
      if (!mounted) return;
      if (res['rescued'] == true) {
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _submitting = false;
          _dialogError = 'Đáp án chưa chính xác. Hãy kiểm tra lại bước tính!';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _dialogError = 'Chưa gửi được lời giải. Hãy thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final CommitmentMistakeBountyItem bounty = widget.bounty;
    return AlertDialog(
      backgroundColor: mc.surface,
      title: Text(
        'Cứu bồ cho ${bounty.authorAlias} (+${bounty.rewardCoins} Xu)',
        style: mc.sectionTitleStyle,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            MathFormulaText(bounty.promptExcerpt, style: mc.bodyStyle),
            SizedBox(height: mc.space12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List<Widget>.generate(
                bounty.options.length,
                (int i) => ChoiceChip(
                  key: ValueKey<String>('group-rescue-opt-$i'),
                  label: MathFormulaText(
                    '${i < 4 ? const <String>['A', 'B', 'C', 'D'][i] : '${i + 1}'}. ${bounty.options[i]}',
                  ),
                  selected: _chosenIdx == i,
                  onSelected: (_) => setState(() => _chosenIdx = i),
                ),
              ),
            ),
            SizedBox(height: mc.space12),
            TextField(
              key: const ValueKey<String>('group-rescue-note-input'),
              controller: _noteCtrl,
              onChanged: (_) => setState(() => _dialogError = null),
              maxLines: 2,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Giải thích ngắn giúp bạn hiểu bài',
              ),
            ),
            if (_dialogError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _dialogError!,
                  style: mc.captionStyle.copyWith(color: mc.error),
                ),
              ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Đóng'),
        ),
        FilledButton(
          key: const ValueKey<String>('group-rescue-submit-btn'),
          onPressed:
              (_submitting || _chosenIdx == null || _noteCtrl.text.trim().length < 8)
                  ? null
                  : _submit,
          child: const Text('Gửi lời giải'),
        ),
      ],
    );
  }
}
