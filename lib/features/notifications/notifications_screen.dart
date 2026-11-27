import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/inputs.dart';
import '../../data/models/app_notification.dart';
import '../../state/app_controller.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _unreadOnly = false;

  void _open(AppController app, AppNotification notification) {
    app.markNotificationRead(notification.id);
    final target = notification.targetId;
    switch (notification.kind) {
      case NotificationKind.airpool:
        if (target != null && app.airpoolById(target) != null) {
          context.push(AppRoutes.airpoolDetails(target));
        } else {
          context.push(AppRoutes.airpool);
        }
      case NotificationKind.buddy:
        if (target != null && app.buddyById(target) != null) {
          context.push(AppRoutes.buddyDetails(target));
        } else {
          context.push(AppRoutes.buddies);
        }
      case NotificationKind.train:
        if (target != null && app.trainFriendById(target) != null) {
          context.push(AppRoutes.trainFriendDetails(target));
        } else {
          context.push(AppRoutes.train);
        }
      case NotificationKind.exchange:
        if (target != null && app.exchangeById(target) != null) {
          context.push(AppRoutes.exchangeDetails(target));
        } else {
          context.push(AppRoutes.exchange);
        }
      case NotificationKind.chat:
        if (target != null && app.conversationById(target) != null) {
          context.push(AppRoutes.conversation(target));
        } else {
          context.push(AppRoutes.chats);
        }
      case NotificationKind.system:
        context.push(AppRoutes.about);
    }
  }

  Future<void> _clear(AppController app) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Clear notifications?',
      message:
          'This clears the list on this device. New community activity will still appear here.',
      confirmLabel: 'Clear all',
      danger: true,
    );
    if (!confirmed) return;
    app.clearNotifications();
    showAppSnack(context, 'Notifications cleared.');
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final notifications = app.notifications
            .where((notification) => !_unreadOnly || !notification.read)
            .toList();

        return ChalooPage(
          child: Column(
            children: [
              ChalooAppBar(
                title: 'Notifications',
                subtitle: app.unreadNotifications == 0
                    ? 'You are all caught up'
                    : '${app.unreadNotifications} unread',
                actions: [
                  if (app.notifications.isNotEmpty) ...[
                    CircleIconButton(
                      icon: Icons.done_all_rounded,
                      filled: true,
                      tooltip: 'Mark all read',
                      onPressed: app.unreadNotifications == 0
                          ? null
                          : () {
                              app.markAllNotificationsRead();
                              showAppSnack(context, 'All notifications marked read.');
                            },
                    ),
                    const SizedBox(width: 8),
                    CircleIconButton(
                      icon: Icons.delete_outline_rounded,
                      filled: true,
                      tooltip: 'Clear all',
                      onPressed: () => _clear(app),
                    ),
                  ],
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: ChoicePills<String>(
                        options: const ['All', 'Unread'],
                        selected: _unreadOnly ? 'Unread' : 'All',
                        labelFor: (value) => value,
                        onSelected: (value) =>
                            setState(() => _unreadOnly = value == 'Unread'),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: notifications.isEmpty
                    ? EmptyState(
                        icon: Icons.notifications_none_rounded,
                        title: _unreadOnly
                            ? 'No unread notifications'
                            : 'No notifications yet',
                        message: _unreadOnly
                            ? 'New community and chat updates will show here.'
                            : 'Airpool matches, buddy connections, train friends, exchanges and chat messages will appear here.',
                        actionLabel: _unreadOnly ? 'Show all' : null,
                        onAction: _unreadOnly
                            ? () => setState(() => _unreadOnly = false)
                            : null,
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                        children: [
                          for (final notification in notifications) ...[
                            _NotificationCard(
                              notification: notification,
                              onTap: () => _open(app, notification),
                            ),
                            const SizedBox(height: 9),
                          ],
                          const SizedBox(height: 6),
                          const InfoBanner(
                            icon: Icons.notifications_active_outlined,
                            message:
                                'Notifications appear while the app is open, based on live community and chat activity. No push service is connected yet.',
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (notification.kind) {
      NotificationKind.airpool => (Icons.flight_takeoff_rounded, AppColors.info),
      NotificationKind.buddy => (Icons.people_alt_rounded, AppColors.orange),
      NotificationKind.train => (Icons.train_rounded, AppColors.info),
      NotificationKind.exchange => (
          Icons.currency_exchange_rounded,
          AppColors.success,
        ),
      NotificationKind.chat => (
          Icons.chat_bubble_outline_rounded,
          AppColors.orange,
        ),
      NotificationKind.system => (Icons.info_outline_rounded, AppColors.textMuted),
    };

    return ChalooCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      color: notification.read ? AppColors.card : AppColors.cardElevated,
      borderColor: notification.read
          ? AppColors.border
          : AppColors.orange.withValues(alpha: 0.26),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: color.withValues(alpha: 0.24)),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        notification.title,
                        style: AppTextStyles.bodyStrong.copyWith(
                          fontSize: 13,
                          fontWeight: notification.read
                              ? FontWeight.w500
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                    if (!notification.read) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.only(top: 4),
                        decoration: const BoxDecoration(
                          color: AppColors.orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  notification.body,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 11,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  Formatters.relative(notification.createdAt),
                  style: AppTextStyles.caption.copyWith(fontSize: 9.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
