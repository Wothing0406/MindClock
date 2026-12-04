import 'package:flutter/material.dart';

import '../../../../data/services/personal_api_client.dart';
import '../../../../domain/models/guest_workspace.dart';
import '../../../../domain/models/study_profile.dart';
import '../../../../domain/services/alarm_scheduler_service.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_avatar_view.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../cafe/views/cafe_game_settings_panel.dart';
import '../../cafe/views/cafe_quest_and_pact_sheet.dart';
import '../../personal_flow/view_models/personal_flow_view_model.dart';
import '../../personal_flow/views/account_auth_card.dart';
import '../view_models/guest_workspace_view_model.dart';

enum _SettingsScope { all, appOnly, gameOnly }

/// Màn hình `Menu & Cài đặt` thiết kế chuẩn Facebook Menu:
/// - Thẻ tóm tắt tài khoản trên cùng
/// - Lối tắt nhanh (Shortcuts ngang)
/// - Các mục Cài đặt & Quyền riêng tư / Game / Trợ giúp chia nhóm gập-mở rõ ràng.
class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({
    super.key,
    required this.viewModel,
    required this.onEditProfileAndTimetable,
    required this.onResetGuestData,
    this.personalViewModel,
    this.onDeleteAccount,
  });

  final GuestWorkspaceViewModel viewModel;
  final PersonalFlowViewModel? personalViewModel;
  final VoidCallback onEditProfileAndTimetable;
  final VoidCallback onResetGuestData;
  final Future<void> Function()? onDeleteAccount;

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  _SettingsScope _scope = _SettingsScope.all;
  bool _expandPrivacyAndApp = true;
  bool _expandHelp = false;
  bool _confirmingDeleteAccount = false;
  bool _deletingAccount = false;
  late final TextEditingController _selfHostUrlCtrl = TextEditingController(
    text: PersonalApiClient.runtimeOverrideUrlString ?? '',
  );
  String? _selfHostSavedNoticeVi;

  @override
  void dispose() {
    _selfHostUrlCtrl.dispose();
    super.dispose();
  }

  String _permissionLabel(OsPermissionState state) => switch (state) {
        OsPermissionState.granted => 'Đã bật',
        OsPermissionState.denied => 'Cần bật',
        OsPermissionState.unknown => 'Chưa kiểm tra',
      };

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (BuildContext context, _) {
        final GuestWorkspaceViewModel vm = widget.viewModel;
        final StudyProfile profile = vm.profile;
        final CafeGraphicsSettings cafeSettings = vm.cafeSettings;
        final AlarmPermissionSnapshot perms = vm.permissionSnapshot;
        final bool isAuthed =
            widget.personalViewModel?.authSession.isAuthenticated ?? false;
        final String? email = widget.personalViewModel?.authSession.email;

        return Scaffold(
          key: const ValueKey<String>('app-settings-screen'),
          backgroundColor: mc.paper,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(mc.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // 1. Header Menu
                  Row(
                    children: <Widget>[
                      IconButton(
                        key: const ValueKey<String>('settings-back-btn'),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.arrow_back_rounded, color: mc.ink),
                      ),
                      Expanded(
                        child: Text('Menu & Cài đặt', style: mc.screenTitleStyle),
                      ),
                    ],
                  ),
                  SizedBox(height: mc.space8),

                  // 2. Thẻ tài khoản đầu Menu (kiểu Facebook Menu)
                  Container(
                    padding: EdgeInsets.all(mc.space12),
                    decoration: BoxDecoration(
                      color: mc.surface,
                      borderRadius: BorderRadius.circular(mc.radiusCard),
                      border: Border.all(color: mc.outline),
                    ),
                    child: Row(
                      children: <Widget>[
                        MindClockAvatarView(
                          avatarId: profile.avatarId,
                          customAvatarPath: profile.customAvatarPath,
                          size: 46,
                          selected: true,
                        ),
                        SizedBox(width: mc.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                profile.alias.isNotEmpty
                                    ? profile.alias
                                    : 'Học sinh MindClock',
                                style: mc.bodyStrongStyle,
                              ),
                              Text(
                                isAuthed
                                    ? (email ?? 'Đang đồng bộ trực tuyến')
                                    : 'Đang dùng trực tiếp trên thiết bị',
                                style: mc.captionStyle,
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: mc.inkMuted),
                      ],
                    ),
                  ),
                  SizedBox(height: mc.space16),

                  // 3. Lối tắt của bạn
                  Text('Lối tắt của bạn', style: mc.bodyStrongStyle),
                  SizedBox(height: mc.space8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _ShortcutTile(
                          key: const ValueKey<String>('me-edit-profile'),
                          icon: Icons.calendar_month_rounded,
                          label: 'Thời khóa biểu & Môn học',
                          onTap: () {
                            Navigator.of(context).pop();
                            widget.onEditProfileAndTimetable();
                          },
                        ),
                      ),
                      SizedBox(width: mc.space8),
                      Expanded(
                        child: _ShortcutTile(
                          key: const ValueKey<String>(
                              'me-open-quest-board-button'),
                          icon: Icons.local_cafe_rounded,
                          label: 'Nhiệm vụ Quán Cafe',
                          onTap: () => showCafeQuestAndPactSheet(
                            context: context,
                            viewModel: vm,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: mc.space16),

                  // 4. Bộ lọc nhanh nhóm cài đặt
                  Wrap(
                    key: const ValueKey<String>('me-settings-scope-filter'),
                    spacing: mc.space8,
                    runSpacing: mc.space8,
                    children: <Widget>[
                      ChoiceChip(
                        key: const ValueKey<String>('me-settings-filter-all'),
                        label: const Text('Tất cả'),
                        selected: _scope == _SettingsScope.all,
                        onSelected: (_) =>
                            setState(() => _scope = _SettingsScope.all),
                      ),
                      ChoiceChip(
                        key: const ValueKey<String>('me-settings-filter-app'),
                        label: const Text('Ứng dụng & Báo thức'),
                        selected: _scope == _SettingsScope.appOnly,
                        onSelected: (_) =>
                            setState(() => _scope = _SettingsScope.appOnly),
                      ),
                      ChoiceChip(
                        key: const ValueKey<String>('me-settings-filter-game'),
                        label: const Text('Game Quán Cafe'),
                        selected: _scope == _SettingsScope.gameOnly,
                        onSelected: (_) =>
                            setState(() => _scope = _SettingsScope.gameOnly),
                      ),
                    ],
                  ),
                  SizedBox(height: mc.space12),

                  // 5. Mục 1: Cài đặt và quyền riêng tư (Accordion gập/mở kiểu FB)
                  if (_scope != _SettingsScope.gameOnly)
                    Material(
                      key: const ValueKey<String>('me-app-settings-section'),
                      color: mc.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(mc.radiusCard),
                        side: BorderSide(color: mc.outline),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: <Widget>[
                          ListTile(
                            leading: Icon(Icons.settings_outlined,
                                color: mc.primary),
                            title: Text('Cài đặt và quyền riêng tư',
                                style: mc.bodyStrongStyle),
                            subtitle: Text(
                              'Giao diện, tài khoản Google & quyền chuông báo thức',
                              style: mc.captionStyle,
                            ),
                            trailing: Icon(
                              _expandPrivacyAndApp
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                            ),
                            onTap: () => setState(() =>
                                _expandPrivacyAndApp = !_expandPrivacyAndApp),
                          ),
                          if (_expandPrivacyAndApp)
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                mc.space16,
                                0,
                                mc.space16,
                                mc.space16,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Divider(),
                                  // Mục con A: Giao diện Sáng / Tối
                                  Text('Giao diện màu sắc',
                                      style: mc.bodyStrongStyle),
                                  SizedBox(height: mc.space8),
                                  Wrap(
                                    spacing: mc.space8,
                                    children: <Widget>[
                                      ChoiceChip(
                                        key: const ValueKey<String>(
                                            'settings-theme-light'),
                                        selected: !cafeSettings.darkThemeEnabled,
                                        selectedColor: mc.primarySoft,
                                        avatar: Icon(
                                          Icons.wb_sunny_rounded,
                                          size: 16,
                                          color: mc.sunrise,
                                        ),
                                        label: Text('Sáng ấm (Khuyên dùng)',
                                            style: mc.chipLabelStyle),
                                        onSelected: (_) => vm.saveCafeSettings(
                                          cafeSettings.copyWith(
                                              darkThemeEnabled: false),
                                        ),
                                      ),
                                      ChoiceChip(
                                        key: const ValueKey<String>(
                                            'settings-theme-dark'),
                                        selected: cafeSettings.darkThemeEnabled,
                                        selectedColor: mc.primarySoft,
                                        avatar: Icon(
                                          Icons.nightlight_round,
                                          size: 15,
                                          color: mc.primary,
                                        ),
                                        label: Text('Chế độ tối',
                                            style: mc.chipLabelStyle),
                                        onSelected: (_) => vm.saveCafeSettings(
                                          cafeSettings.copyWith(
                                              darkThemeEnabled: true),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: mc.space16),

                                  // Mục con B: Tài khoản & Đăng nhập Google
                                  if (widget.personalViewModel != null) ...<Widget>[
                                    AccountAuthCard(
                                        viewModel: widget.personalViewModel!),
                                    SizedBox(height: mc.space16),
                                  ],

                                  // Mục con B2: Máy chủ Tự Host (Laptop phụ 24/7)
                                  Text(
                                    'Máy chủ Tự Host (Laptop phụ 24/7)',
                                    style: mc.bodyStrongStyle,
                                  ),
                                  SizedBox(height: mc.space4),
                                  Text(
                                    'Nhập tên miền Cloudflare Tunnel hoặc IP mạng LAN của laptop phụ để dùng AI & đồng bộ trực tuyến.',
                                    style: mc.captionStyle,
                                  ),
                                  SizedBox(height: mc.space8),
                                  Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: TextField(
                                          key: const ValueKey<String>(
                                              'settings-selfhost-url-input'),
                                          controller: _selfHostUrlCtrl,
                                          decoration: InputDecoration(
                                            hintText:
                                                'https://api.ieltsoasis.site hoặc http://192.168.1.50:8080',
                                            isDense: true,
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      mc.radiusControl),
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: mc.space8),
                                      MindClockButton(
                                        key: const ValueKey<String>(
                                            'settings-selfhost-save-btn'),
                                        label: 'Lưu',
                                        icon: MindClockIconKind.check,
                                        expand: false,
                                        onPressed: () async {
                                          final String raw =
                                              _selfHostUrlCtrl.text.trim();
                                          final bool ok = PersonalApiClient
                                              .setRuntimeOverrideUrl(raw);
                                          if (!ok) {
                                            setState(() {
                                              _selfHostSavedNoticeVi =
                                                  'URL chưa hợp lệ (cần bắt đầu bằng http:// hoặc https://).';
                                            });
                                            return;
                                          }
                                          await vm.repository.store.writeString(
                                            PersonalApiClient.selfHostUrlPrefsKey,
                                            PersonalApiClient
                                                    .runtimeOverrideUrlString ??
                                                '',
                                          );
                                          if (!mounted) return;
                                          setState(() {
                                            _selfHostSavedNoticeVi = raw.isEmpty
                                                ? 'Đã khôi phục địa chỉ máy chủ mặc định.'
                                                : 'Đã lưu máy chủ tự host: ${PersonalApiClient.runtimeOverrideUrlString}';
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                  if (_selfHostSavedNoticeVi != null) ...<Widget>[
                                    SizedBox(height: mc.space8),
                                    MindClockNoticeBanner(
                                      message: _selfHostSavedNoticeVi!,
                                      isWarm: false,
                                    ),
                                  ],
                                  SizedBox(height: mc.space16),

                                  // Mục con C: Chuông báo thức
                                  Text('Chuông báo thức màn hình khóa',
                                      style: mc.bodyStrongStyle),
                                  SizedBox(height: mc.space4),
                                  Text(
                                    'Đúng giờ: ${_permissionLabel(perms.exactAlarm)} · Thông báo: ${_permissionLabel(perms.notifications)} · Hiện trên màn khóa: ${_permissionLabel(perms.fullScreenIntent)}',
                                    style: mc.captionStyle,
                                  ),
                                  SizedBox(height: mc.space8),
                                  if (!vm.isOsBridgeConnected)
                                    const MindClockNoticeBanner(
                                      message: AppStrings.alarmOsUnboundExplain,
                                      isWarm: false,
                                    )
                                  else if (vm.needsOsPermissions) ...<Widget>[
                                    const MindClockNoticeBanner(
                                      message:
                                          AppStrings.alarmPermissionMissingExplain,
                                    ),
                                    SizedBox(height: mc.space8),
                                    ...vm.missingPermissionActions.map(
                                      (AlarmPermissionAction action) => Padding(
                                        padding:
                                            EdgeInsets.only(bottom: mc.space8),
                                        child: MindClockButton(
                                          key: ValueKey<String>(
                                              'me-perm-${action.wireAction}'),
                                          label:
                                              vm.labelForPermissionAction(action),
                                          icon: MindClockIconKind.warning,
                                          variant:
                                              MindClockButtonVariant.secondary,
                                          onPressed: () =>
                                              vm.openPermissionSettings(action),
                                        ),
                                      ),
                                    ),
                                  ] else
                                    const MindClockNoticeBanner(
                                      message:
                                          'Đã bật đủ quyền để chuông kêu to ngay cả khi khóa máy.',
                                      isWarm: false,
                                    ),
                                  if (vm.isOsBridgeConnected) ...<Widget>[
                                    SizedBox(height: mc.space8),
                                    Wrap(
                                      spacing: mc.space8,
                                      runSpacing: mc.space8,
                                      children: <Widget>[
                                        MindClockButton(
                                          key: const ValueKey<String>(
                                              'me-perm-battery'),
                                          label: vm.labelForPermissionAction(
                                            AlarmPermissionAction
                                                .batteryOptimizationSettings,
                                          ),
                                          icon: MindClockIconKind.clock,
                                          variant: MindClockButtonVariant.subtle,
                                          expand: false,
                                          onPressed: () =>
                                              vm.openPermissionSettings(
                                            AlarmPermissionAction
                                                .batteryOptimizationSettings,
                                          ),
                                        ),
                                        MindClockButton(
                                          key: const ValueKey<String>(
                                              'me-refresh-os-status'),
                                          label: 'Kiểm tra lại',
                                          icon: MindClockIconKind.check,
                                          variant: MindClockButtonVariant.subtle,
                                          expand: false,
                                          onPressed: vm.refreshOsStatus,
                                        ),
                                      ],
                                    ),
                                  ],

                                  // Mục con D: Xóa tài khoản online (nếu đang đăng nhập)
                                  if (isAuthed &&
                                      widget.onDeleteAccount != null) ...<Widget>[
                                    SizedBox(height: mc.space16),
                                    if (!_confirmingDeleteAccount)
                                      MindClockButton(
                                        key: const ValueKey<String>(
                                            'me-delete-account-btn'),
                                        label: 'Xóa tài khoản trực tuyến',
                                        icon: MindClockIconKind.trash,
                                        variant: MindClockButtonVariant.subtle,
                                        onPressed: _deletingAccount
                                            ? null
                                            : () => setState(() =>
                                                _confirmingDeleteAccount = true),
                                      )
                                    else
                                      MindClockCard(
                                        key: const ValueKey<String>(
                                            'me-delete-account-confirm-card'),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              'Xác nhận xóa tài khoản trực tuyến?',
                                              style: mc.sectionTitleStyle,
                                            ),
                                            SizedBox(height: mc.space8),
                                            Text(
                                              'Tài khoản & hồ sơ trên đám mây sẽ bị xóa. Các báo thức trên điện thoại vẫn được giữ nguyên.',
                                              style: mc.captionStyle,
                                            ),
                                            SizedBox(height: mc.space12),
                                            MindClockButton(
                                              key: const ValueKey<String>(
                                                  'me-delete-account-confirm'),
                                              label: _deletingAccount
                                                  ? 'Đang xóa...'
                                                  : 'Xác nhận xóa tài khoản',
                                              icon: MindClockIconKind.trash,
                                              onPressed: _deletingAccount
                                                  ? null
                                                  : () async {
                                                      final NavigatorState nav =
                                                          Navigator.of(context);
                                                      setState(() =>
                                                          _deletingAccount =
                                                              true);
                                                      try {
                                                        await widget
                                                            .onDeleteAccount!();
                                                        if (mounted &&
                                                            nav.canPop()) {
                                                          nav.pop();
                                                        }
                                                      } finally {
                                                        if (mounted) {
                                                          setState(() {
                                                            _deletingAccount =
                                                                false;
                                                            _confirmingDeleteAccount =
                                                                false;
                                                          });
                                                        }
                                                      }
                                                    },
                                            ),
                                            SizedBox(height: mc.space8),
                                            MindClockButton(
                                              key: const ValueKey<String>(
                                                  'me-delete-account-cancel'),
                                              label: 'Giữ lại tài khoản',
                                              icon: MindClockIconKind.check,
                                              variant:
                                                  MindClockButtonVariant.subtle,
                                              onPressed: _deletingAccount
                                                  ? null
                                                  : () => setState(() =>
                                                      _confirmingDeleteAccount =
                                                          false),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),

                  // 6. Mục 2: Cài đặt Game (Âm thanh, Nhân vật & Khung hình)
                  if (_scope != _SettingsScope.appOnly) ...<Widget>[
                    SizedBox(height: mc.space12),
                    Container(
                      key: const ValueKey<String>('me-game-settings-section'),
                      child: CafeGameSettingsPanel(
                        settings: cafeSettings,
                        onChanged: vm.saveCafeSettings,
                        extraFooter: Text(
                          'Ví Xu Cafe: ${vm.cafeEconomy.cafeCoins} Xu · Tâm trạng: ${vm.cafeEconomy.currentEmotion.labelVi}',
                          key: const ValueKey<String>('me-cafe-economy-line'),
                          style: mc.captionStyle,
                        ),
                      ),
                    ),
                  ],

                  SizedBox(height: mc.space12),

                  // 7. Mục 3: Trợ giúp và hỗ trợ (Accordion kiểu FB)
                  Material(
                    color: mc.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(mc.radiusCard),
                      side: BorderSide(color: mc.outline),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: <Widget>[
                        ListTile(
                          leading: Icon(Icons.help_outline_rounded,
                              color: mc.primary),
                          title: Text('Trợ giúp và hỗ trợ',
                              style: mc.bodyStrongStyle),
                          subtitle: Text(
                            'Mẹo chuông màn hình khóa & khôi phục dữ liệu máy',
                            style: mc.captionStyle,
                          ),
                          trailing: Icon(
                            _expandHelp
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                          ),
                          onTap: () =>
                              setState(() => _expandHelp = !_expandHelp),
                        ),
                        if (_expandHelp)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              mc.space16,
                              0,
                              mc.space16,
                              mc.space16,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const Divider(),
                                Text(
                                  '• Chuông báo thức tự động bảo đảm âm lượng >= 70% để không bị quá nhỏ khi khóa máy.\n• Bỏ lỡ 1 ngày chỉ đưa chuỗi hiện tại về 0, không bao giờ trừ điểm hay danh hiệu đã đạt.',
                                  style: mc.captionStyle,
                                ),
                                SizedBox(height: mc.space12),
                                MindClockButton(
                                  key: const ValueKey<String>('me-reset-local'),
                                  label: 'Đặt lại dữ liệu trên thiết bị này',
                                  icon: MindClockIconKind.trash,
                                  variant: MindClockButtonVariant.subtle,
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    widget.onResetGuestData();
                                  },
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return Material(
      color: mc.surface,
      borderRadius: BorderRadius.circular(mc.radiusCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(mc.radiusCard),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(mc.space12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(mc.radiusCard),
            border: Border.all(color: mc.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, color: mc.primary, size: 24),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: mc.bodyStrongStyle.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
