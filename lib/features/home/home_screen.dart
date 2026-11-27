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
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/buddy.dart';
import '../../state/app_controller.dart';
import '../../state/session_controller.dart';
import '../community/widgets/community_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _connect(
    BuildContext context,
    AppController app,
    TravelBuddy buddy,
  ) async {
    final result = await app.connectBuddy(buddy);
    if (!context.mounted) return;
    showAppSnack(context, result.message, error: !result.ok);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final session = context.watch<SessionController>();
    final profile = session.profile;
    final first = profile == null
        ? 'Traveller'
        : Formatters.firstName(profile.fullName);
    final unread = app.unreadNotifications;
    final buddies = app.buddies.take(3).toList();
    final airpoolCount = app.airpoolRequests
        .where((request) => !request.isMine(app.meId))
        .length;

    return ChalooPage(
      glow: true,
      child: RefreshIndicator(
        onRefresh: () => app.refreshCommunity(silent: true),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Row(
              children: [
                Image.asset(
                  'assets/images/chaloo_wordmark.png',
                  width: 92,
                  fit: BoxFit.contain,
                  semanticLabel: 'Chaloo',
                ),
                const Spacer(),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _HeaderIcon(
                      icon: Icons.notifications_none_rounded,
                      onTap: () => context.push(AppRoutes.notifications),
                    ),
                    if (unread > 0)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          constraints: const BoxConstraints(minWidth: 17),
                          decoration: BoxDecoration(
                            gradient: AppColors.orangeGradient,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.background,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            unread > 9 ? '9+' : '$unread',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 9,
                              height: 1.2,
                              color: AppColors.black,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () => context.go(AppRoutes.profile),
                  child: ProfileAvatar(
                    name: profile?.fullName ?? 'Traveller',
                    seed: profile?.avatarSeed ?? 0,
                    size: 42,
                    showRing: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              'Hello, $first',
              style: AppTextStyles.h1.copyWith(fontSize: 30),
            ),
            const SizedBox(height: 6),
            Text(
              'Find travellers heading your way, live.',
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            if (session.isDemoSession) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  const StatusBadge(
                    label: 'DEMO ACCOUNT',
                    color: AppColors.warning,
                    icon: Icons.science_outlined,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Community posts use the cloud with a hashed demo identity.',
                      style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                    ),
                  ),
                ],
              ),
            ],
            if (!app.cloudAvailable || app.communityError != null) ...[
              const SizedBox(height: 14),
              _CloudNotice(
                message: !app.cloudAvailable
                    ? 'Cloud is not configured in this build. Community features need the Supabase keys.'
                    : app.communityError!,
                onRetry: () => app.refreshCommunity(),
              ),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: _ServiceCard(
                    title: 'Airpool',
                    subtitle: airpoolCount == 0
                        ? 'Share airport cabs'
                        : '$airpoolCount looking to share',
                    icon: Icons.flight_takeoff_rounded,
                    highlighted: true,
                    onTap: () => context.push(AppRoutes.airpool),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _ServiceCard(
                    title: 'Travel Buddies',
                    subtitle: app.buddies.isEmpty
                        ? 'Post your trip'
                        : '${app.buddies.length} travellers',
                    icon: Icons.people_alt_rounded,
                    onTap: () => context.push(AppRoutes.buddies),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Row(
              children: [
                Expanded(
                  child: _ServiceCard(
                    title: 'Train Friends',
                    subtitle: app.trainFriends.isEmpty
                        ? 'Find companions'
                        : '${app.trainFriends.length} on trains',
                    icon: Icons.train_rounded,
                    onTap: () => context.push(AppRoutes.train),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _ServiceCard(
                    title: 'Cash Exchange',
                    subtitle: app.nearbyExchangeRequests.isEmpty
                        ? 'Cash ↔ online'
                        : '${app.nearbyExchangeRequests.length} open',
                    icon: Icons.currency_rupee_rounded,
                    onTap: () => context.push(AppRoutes.exchange),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            ChalooCard(
              onTap: () => context.push(AppRoutes.chats),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.orange.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 19,
                      color: AppColors.orange,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Chats',
                          style: AppTextStyles.bodyStrong.copyWith(
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          app.unreadMessageCount == 0
                              ? 'Your conversations with co-travellers'
                              : '${app.unreadMessageCount} unread message${app.unreadMessageCount == 1 ? '' : 's'}',
                          style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
            SectionHeader(
              title: 'Nearby travel buddies',
              subtitle: 'People heading the same way right now',
              actionLabel: 'See all',
              onAction: () => context.push(AppRoutes.buddies),
              padding: const EdgeInsets.fromLTRB(0, 26, 0, 12),
            ),
            if (buddies.isEmpty)
              ChalooCard(
                onTap: () => context.push(AppRoutes.buddyPost),
                borderColor: AppColors.orange.withValues(alpha: 0.3),
                gradient: const LinearGradient(
                  colors: [Color(0xFF1D1409), AppColors.card],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.orange.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.add_road_rounded,
                        color: AppColors.orange,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Post your trip', style: AppTextStyles.h3),
                          const SizedBox(height: 3),
                          Text(
                            'Share your route and let travel buddies find you.',
                            style: AppTextStyles.caption.copyWith(fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 19,
                      color: AppColors.orange,
                    ),
                  ],
                ),
              )
            else
              for (final buddy in buddies) ...[
                _BuddyPreview(
                  buddy: buddy,
                  app: app,
                  onConnect: () => _connect(context, app, buddy),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 20, color: AppColors.white),
        ),
      ),
    );
  }
}

class _CloudNotice extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _CloudNotice({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 17,
            color: AppColors.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.caption.copyWith(fontSize: 11),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _BuddyPreview extends StatelessWidget {
  final TravelBuddy buddy;
  final AppController app;
  final VoidCallback onConnect;

  const _BuddyPreview({
    required this.buddy,
    required this.app,
    required this.onConnect,
  });

  @override
  Widget build(BuildContext context) {
    final connected = app.isBuddyConnected(buddy.id);
    return ChalooCard(
      onTap: () => context.push(AppRoutes.buddyDetails(buddy.id)),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ProfileAvatar(
            name: buddy.name,
            seed: buddy.avatarSeed,
            size: 42,
            showRing: connected,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${buddy.name}, ${buddy.age}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CompatibilityBadge(score: buddy.compatibility, compact: true),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${buddy.from} → ${buddy.to}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  '${Formatters.dayMonth(buddy.date)} • ${buddy.time} • ${Formatters.rupees(buddy.budget)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (connected)
            IconButton(
              onPressed: () {
                final conversation =
                    app.conversationWithBuddy(buddy);
                if (conversation != null) {
                  context.push(AppRoutes.conversation(conversation.id));
                } else {
                  context.push(AppRoutes.buddies);
                }
              },
              tooltip: 'Message',
              icon: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 19,
                color: AppColors.orange,
              ),
            )
          else
            SizedBox(
              height: 36,
              child: PrimaryButton(
                label: 'Connect',
                icon: Icons.person_add_alt_1_rounded,
                expand: false,
                height: 36,
                onPressed: onConnect,
              ),
            ),
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final bool highlighted;

  const _ServiceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = highlighted ? AppColors.black : AppColors.white;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        decoration: BoxDecoration(
          gradient: highlighted ? AppColors.orangeGradient : null,
          color: highlighted ? null : AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: highlighted ? Colors.transparent : AppColors.border,
          ),
          boxShadow: highlighted
              ? [
                  BoxShadow(
                    color: AppColors.orange.withValues(alpha: 0.18),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: highlighted
                            ? AppColors.black.withValues(alpha: 0.12)
                            : AppColors.orange.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        icon,
                        size: 19,
                        color: highlighted ? AppColors.black : AppColors.orange,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.north_east_rounded,
                      size: 16,
                      color: highlighted
                          ? AppColors.black.withValues(alpha: 0.55)
                          : AppColors.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: AppTextStyles.bodyStrong.copyWith(
                    fontSize: 14.5,
                    color: foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 10.5,
                    color: highlighted
                        ? AppColors.black.withValues(alpha: 0.65)
                        : AppColors.textMuted,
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
