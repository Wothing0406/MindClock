import 'package:flutter/material.dart';

import '../core/theme/mindclock_theme.dart';
import '../core/widgets/mindclock_icon.dart';

enum MindClockToastTone {
  info,
  success,
  warning,
  error,
}

class MindClockToast {
  const MindClockToast._();

  static void show(
    BuildContext context,
    String message, {
    MindClockToastTone tone = MindClockToastTone.info,
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final ScaffoldMessengerState? messenger =
        ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final MindClockTheme mc = context.mc;

    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    final Color iconColor;
    final MindClockIconKind iconKind;

    switch (tone) {
      case MindClockToastTone.success:
        bgColor = mc.primarySoft;
        borderColor = mc.primary;
        textColor = mc.ink;
        iconColor = mc.primary;
        iconKind = MindClockIconKind.check;
      case MindClockToastTone.warning:
        bgColor = mc.sunriseSoft;
        borderColor = mc.sunrise;
        textColor = mc.ink;
        iconColor = mc.ink;
        iconKind = MindClockIconKind.warning;
      case MindClockToastTone.error:
        bgColor = mc.surface;
        borderColor = mc.error;
        textColor = mc.error;
        iconColor = mc.error;
        iconKind = MindClockIconKind.warning;
      case MindClockToastTone.info:
        bgColor = mc.surface;
        borderColor = mc.outline;
        textColor = mc.ink;
        iconColor = mc.primary;
        iconKind = MindClockIconKind.info;
    }

    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 2,
        duration: duration,
        backgroundColor: Colors.transparent,
        margin: EdgeInsets.fromLTRB(mc.space16, 0, mc.space16, mc.space16),
        padding: EdgeInsets.zero,
        content: Container(
          key: const ValueKey<String>('mindclock-toast-container'),
          padding: EdgeInsets.symmetric(
            horizontal: mc.space12,
            vertical: mc.space12,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(mc.radiusControl),
            border: Border.all(color: borderColor, width: 1.25),
          ),
          child: Row(
            children: <Widget>[
              MindClockIcon(iconKind, color: iconColor, size: 18),
              SizedBox(width: mc.space8),
              Expanded(
                child: Text(
                  message,
                  style: mc.captionStyle.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (actionLabel != null && onAction != null) ...<Widget>[
                SizedBox(width: mc.space8),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 36),
                    padding: EdgeInsets.symmetric(horizontal: mc.space8),
                    foregroundColor: mc.primary,
                  ),
                  onPressed: () {
                    messenger.hideCurrentSnackBar();
                    onAction();
                  },
                  child: Text(
                    actionLabel,
                    style: mc.chipLabelStyle.copyWith(color: mc.primary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

enum MindClockNotificationCategory {
  alarm('alarm', 'Báo thức'),
  study('study', 'Học tập'),
  group('group', 'Nhóm học'),
  achievement('achievement', 'Thành tích'),
  sleep('sleep', 'Giấc ngủ');

  const MindClockNotificationCategory(this.id, this.labelVi);
  final String id;
  final String labelVi;

  static MindClockNotificationCategory fromId(String? raw) {
    final String clean = (raw ?? '').trim().toLowerCase();
    for (final MindClockNotificationCategory c in values) {
      if (c.id == clean) return c;
    }
    return MindClockNotificationCategory.study;
  }
}

class MindClockNotificationItem {
  const MindClockNotificationItem({
    required this.id,
    required this.category,
    required this.titleVi,
    required this.bodyVi,
    required this.timeLabelVi,
    this.isRead = false,
    this.actionRoute,
  });

  final String id;
  final MindClockNotificationCategory category;
  final String titleVi;
  final String bodyVi;
  final String timeLabelVi;
  final bool isRead;
  final String? actionRoute;

  MindClockNotificationItem copyWith({bool? isRead}) {
    return MindClockNotificationItem(
      id: id,
      category: category,
      titleVi: titleVi,
      bodyVi: bodyVi,
      timeLabelVi: timeLabelVi,
      isRead: isRead ?? this.isRead,
      actionRoute: actionRoute,
    );
  }

  factory MindClockNotificationItem.fromJson(Map<String, dynamic> json) {
    return MindClockNotificationItem(
      id: (json['notificationId'] as String? ??
              json['id'] as String? ??
              '')
          .trim(),
      category: MindClockNotificationCategory.fromId(
        json['category'] as String?,
      ),
      titleVi: (json['titleVi'] as String? ?? 'Thông báo mới').trim(),
      bodyVi: (json['bodyVi'] as String? ?? '').trim(),
      timeLabelVi: (json['timeLabelVi'] as String? ?? 'Hôm nay').trim(),
      isRead: json['isRead'] as bool? ?? false,
      actionRoute: json['actionRoute'] as String?,
    );
  }
}

class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({
    super.key,
    required this.unreadCount,
    required this.onPressed,
    this.buttonKey,
  });

  final int unreadCount;
  final VoidCallback onPressed;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    return Semantics(
      button: true,
      label: unreadCount > 0
          ? 'Thông báo ($unreadCount chưa đọc)'
          : 'Thông báo',
      child: Material(
        color: mc.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mc.radiusControl),
          side: BorderSide(color: mc.outline),
        ),
        child: InkWell(
          key: buttonKey,
          borderRadius: BorderRadius.circular(mc.radiusControl),
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                MindClockIcon(
                  MindClockIconKind.bell,
                  size: 20,
                  color: mc.ink,
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 9,
                    top: 9,
                    child: Container(
                      key: const ValueKey<String>('notif-bell-unread-dot'),
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: mc.sunrise,
                        shape: BoxShape.circle,
                        border: Border.all(color: mc.surface, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NotificationCenterSheet extends StatefulWidget {
  const NotificationCenterSheet({
    super.key,
    required this.initialItems,
    this.isLoading = false,
    this.errorMessageVi,
    this.onRetry,
    this.onMarkRead,
    this.onMarkAllRead,
    this.onItemTap,
  });

  final List<MindClockNotificationItem> initialItems;
  final bool isLoading;
  final String? errorMessageVi;
  final VoidCallback? onRetry;
  final ValueChanged<String>? onMarkRead;
  final VoidCallback? onMarkAllRead;
  final ValueChanged<MindClockNotificationItem>? onItemTap;

  static Future<void> show(
    BuildContext context, {
    required List<MindClockNotificationItem> items,
    bool isLoading = false,
    String? errorMessageVi,
    VoidCallback? onRetry,
    ValueChanged<String>? onMarkRead,
    VoidCallback? onMarkAllRead,
    ValueChanged<MindClockNotificationItem>? onItemTap,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.mc.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.mc.radiusPaper),
        ),
      ),
      builder: (_) => NotificationCenterSheet(
        initialItems: items,
        isLoading: isLoading,
        errorMessageVi: errorMessageVi,
        onRetry: onRetry,
        onMarkRead: onMarkRead,
        onMarkAllRead: onMarkAllRead,
        onItemTap: onItemTap,
      ),
    );
  }

  @override
  State<NotificationCenterSheet> createState() =>
      _NotificationCenterSheetState();
}

class _NotificationCenterSheetState extends State<NotificationCenterSheet> {
  late List<MindClockNotificationItem> _items;

  @override
  void initState() {
    super.initState();
    _items = List<MindClockNotificationItem>.from(widget.initialItems);
  }

  int get _unreadCount => _items.where((i) => !i.isRead).length;

  void _handleMarkAll() {
    if (_unreadCount == 0) return;
    setState(() {
      _items = _items
          .map((MindClockNotificationItem i) => i.copyWith(isRead: true))
          .toList(growable: false);
    });
    widget.onMarkAllRead?.call();
  }

  void _handleTapItem(MindClockNotificationItem item) {
    if (!item.isRead) {
      setState(() {
        _items = _items
            .map(
              (MindClockNotificationItem cur) =>
                  cur.id == item.id ? cur.copyWith(isRead: true) : cur,
            )
            .toList(growable: false);
      });
      widget.onMarkRead?.call(item.id);
    }
    widget.onItemTap?.call(item);
  }

  (Color bg, Color border) _badgeColors(
    MindClockTheme mc,
    MindClockNotificationCategory category,
  ) {
    switch (category) {
      case MindClockNotificationCategory.alarm:
      case MindClockNotificationCategory.achievement:
        return (mc.sunriseSoft, mc.sunrise);
      case MindClockNotificationCategory.study:
      case MindClockNotificationCategory.group:
      case MindClockNotificationCategory.sleep:
        return (mc.primarySoft, mc.primary);
    }
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.72;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        key: const ValueKey<String>('notification-center-sheet'),
        padding: EdgeInsets.fromLTRB(
          mc.space16,
          mc.space12,
          mc.space16,
          mc.space20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: EdgeInsets.only(bottom: mc.space12),
                decoration: BoxDecoration(
                  color: mc.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Wrap(
              spacing: mc.space8,
              runSpacing: mc.space4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text('Thông báo', style: mc.sectionTitleStyle),
                    if (_unreadCount > 0) ...<Widget>[
                      SizedBox(width: mc.space8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: mc.sunriseSoft,
                          borderRadius: BorderRadius.circular(mc.radiusChip),
                          border: Border.all(color: mc.sunrise),
                        ),
                        child: Text(
                          '$_unreadCount mới',
                          style: mc.chipLabelStyle.copyWith(color: mc.ink),
                        ),
                      ),
                    ],
                  ],
                ),
                if (_items.isNotEmpty && _unreadCount > 0)
                  TextButton(
                    key: const ValueKey<String>('notif-mark-all-read-btn'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      foregroundColor: mc.primary,
                    ),
                    onPressed: _handleMarkAll,
                    child: const Text('Đọc tất cả'),
                  ),
              ],
            ),
            SizedBox(height: mc.space8),
            if (widget.isLoading)
              Padding(
                padding: EdgeInsets.symmetric(vertical: mc.space24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      CircularProgressIndicator(
                        color: mc.primary,
                        strokeWidth: 2.5,
                      ),
                      SizedBox(height: mc.space12),
                      Text(
                        'Đang tải thông báo...',
                        style: mc.captionStyle,
                      ),
                    ],
                  ),
                ),
              )
            else if (widget.errorMessageVi != null &&
                widget.errorMessageVi!.isNotEmpty)
              Container(
                key: const ValueKey<String>('notif-error-state'),
                width: double.infinity,
                padding: EdgeInsets.all(mc.space16),
                decoration: BoxDecoration(
                  color: mc.surface,
                  borderRadius: BorderRadius.circular(mc.radiusCard),
                  border: Border.all(color: mc.error),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        MindClockIcon(
                          MindClockIconKind.warning,
                          color: mc.error,
                          size: 18,
                        ),
                        SizedBox(width: mc.space8),
                        Expanded(
                          child: Text(
                            widget.errorMessageVi!,
                            style: mc.bodyStyle.copyWith(color: mc.error),
                          ),
                        ),
                      ],
                    ),
                    if (widget.onRetry != null) ...<Widget>[
                      SizedBox(height: mc.space12),
                      TextButton(
                        key: const ValueKey<String>('notif-retry-btn'),
                        onPressed: widget.onRetry,
                        child: Text(
                          'Thử lại',
                          style: mc.chipLabelStyle.copyWith(color: mc.primary),
                        ),
                      ),
                    ],
                  ],
                ),
              )
            else if (_items.isEmpty)
              Container(
                key: const ValueKey<String>('notif-empty-state'),
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: mc.space16,
                  vertical: mc.space24,
                ),
                decoration: BoxDecoration(
                  color: mc.surface,
                  borderRadius: BorderRadius.circular(mc.radiusCard),
                  border: Border.all(color: mc.outline),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    MindClockIcon(
                      MindClockIconKind.bell,
                      color: mc.inkMuted,
                      size: 28,
                    ),
                    SizedBox(height: mc.space8),
                    Text(
                      'Chưa có thông báo mới',
                      style: mc.bodyStrongStyle,
                    ),
                    SizedBox(height: mc.space4),
                    Text(
                      'Nhắc giờ học, báo thức và thành tích sẽ hiện ở đây.',
                      textAlign: TextAlign.center,
                      style: mc.captionStyle,
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => SizedBox(height: mc.space8),
                  itemBuilder: (BuildContext ctx, int idx) {
                    final MindClockNotificationItem item = _items[idx];
                    final (Color badgeBg, Color badgeBorder) =
                        _badgeColors(mc, item.category);
                    return Material(
                      color: item.isRead ? mc.surface : mc.primarySoft,
                      borderRadius: BorderRadius.circular(mc.radiusCard),
                      child: InkWell(
                        key: ValueKey<String>('notif-item-${item.id}'),
                        borderRadius: BorderRadius.circular(mc.radiusCard),
                        onTap: () => _handleTapItem(item),
                        child: Container(
                          padding: EdgeInsets.all(mc.space12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(mc.radiusCard),
                            border: Border.all(
                              color: item.isRead ? mc.outline : mc.primary,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeBg,
                                      borderRadius:
                                          BorderRadius.circular(mc.radiusChip),
                                      border: Border.all(color: badgeBorder),
                                    ),
                                    child: Text(
                                      item.category.labelVi,
                                      style: mc.chipLabelStyle
                                          .copyWith(fontSize: 11.5),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    item.timeLabelVi,
                                    style: mc.captionStyle
                                        .copyWith(fontSize: 12),
                                  ),
                                  if (!item.isRead) ...<Widget>[
                                    const SizedBox(width: 6),
                                    Container(
                                      key: ValueKey<String>(
                                        'notif-unread-dot-${item.id}',
                                      ),
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: mc.sunrise,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.titleVi,
                                style: mc.bodyStrongStyle
                                    .copyWith(fontSize: 15),
                              ),
                              if (item.bodyVi.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 2),
                                Text(
                                  item.bodyVi,
                                  style: mc.captionStyle
                                      .copyWith(color: mc.ink),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
