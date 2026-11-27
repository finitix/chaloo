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
import '../../core/widgets/map_preview.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/buddy.dart';
import '../../state/app_controller.dart';
import '../community/widgets/community_widgets.dart';

class BuddyDetailsScreen extends StatelessWidget {
  final String buddyId;

  const BuddyDetailsScreen({super.key, required this.buddyId});

  void _message(BuildContext context, AppController app, TravelBuddy buddy) {
    final conversation = app.conversationWithBuddy(buddy);
    if (conversation == null) {
      showAppSnack(
        context,
        'Chat is still loading. Try again in a moment.',
        error: true,
      );
      return;
    }
    context.push(AppRoutes.conversation(conversation.id));
  }

  Future<void> _report(BuildContext context, TravelBuddy buddy) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Report ${buddy.name}?',
      message:
          'Sends this profile to the Chaloo moderation queue for review.',
      confirmLabel: 'Report',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    final app = context.read<AppController>();
    final result = await app.reportContent(
      targetType: 'buddy',
      targetRef: buddy.id,
      reason: 'Reported from buddy profile',
    );
    if (!context.mounted) return;
    showAppSnack(context, result.message, error: !result.ok);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final buddy = app.buddyById(buddyId);
        if (buddy == null) {
          return ChalooPage(
            child: Column(
              children: [
                const ChalooAppBar(title: 'Buddy profile'),
                Expanded(
                  child: EmptyState(
                    icon: Icons.person_off_rounded,
                    title: 'Buddy not found',
                    message: 'This travel buddy is no longer available.',
                    actionLabel: 'Browse buddies',
                    onAction: () => context.go(AppRoutes.buddies),
                  ),
                ),
              ],
            ),
          );
        }
        final connected = app.isBuddyConnected(buddy.id);

        return ChalooPage(
          bottomBar: BottomCta(
            child: connected
                ? PrimaryButton(
                    label: 'Message ${buddy.name.split(' ').first}',
                    icon: Icons.chat_bubble_outline_rounded,
                    onPressed: () => _message(context, app, buddy),
                  )
                : PrimaryButton(
                    label: 'Connect with ${buddy.name.split(' ').first}',
                    icon: Icons.person_add_alt_1_rounded,
                    onPressed: () async {
                      final result = await app.connectBuddy(buddy);
                      if (!context.mounted) return;
                      showAppSnack(
                        context,
                        result.message,
                        error: !result.ok,
                      );
                    },
                  ),
            note: connected
                ? 'Chats stay inside Chaloo.'
                : 'Connecting opens a private in-app chat.',
          ),
          child: Column(
            children: [
              ChalooAppBar(
                title: 'Buddy profile',
                actions: [
                  PopupMenuButton<String>(
                    color: AppColors.card,
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: AppColors.white,
                    ),
                    onSelected: (_) => _report(context, buddy),
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'report',
                        child: Text(
                          'Report profile',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    Center(
                      child: Column(
                        children: [
                          ProfileAvatar(
                            name: buddy.name,
                            seed: buddy.avatarSeed,
                            size: 92,
                            showRing: true,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            buddy.name,
                            style: AppTextStyles.h2.copyWith(fontSize: 22),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${buddy.age} years • ${buddy.passengers} traveller${buddy.passengers == 1 ? '' : 's'}',
                            style: AppTextStyles.caption,
                          ),
                          const SizedBox(height: 10),
                          CompatibilityBadge(score: buddy.compatibility),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    ChalooCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('About', style: AppTextStyles.h3),
                          const SizedBox(height: 7),
                          Text(
                            buddy.intro,
                            style: AppTextStyles.body.copyWith(fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          InterestTags(interests: buddy.interests),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text('Trip', style: AppTextStyles.h3),
                    const SizedBox(height: 10),
                    ChalooCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          MapPreview(
                            from: buddy.fromPoint,
                            to: buddy.toPoint,
                            height: 150,
                            fromLabel: buddy.from,
                            toLabel: buddy.to,
                          ),
                          const SizedBox(height: 14),
                          RouteSummary(from: buddy.from, to: buddy.to),
                          const SizedBox(height: 12),
                          const DashedDivider(),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _MiniInfo(
                                icon: Icons.event_rounded,
                                label: 'Date',
                                value: Formatters.dayMonth(buddy.date),
                              ),
                              _MiniInfo(
                                icon: Icons.schedule_rounded,
                                label: 'Time',
                                value: buddy.time,
                              ),
                              _MiniInfo(
                                icon: Icons.payments_outlined,
                                label: 'Budget',
                                value: Formatters.rupees(buddy.budget),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    ChalooCard(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: AppColors.orange,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Contact details stay private. Chat inside Chaloo and meet in a public place first.',
                              style: AppTextStyles.caption.copyWith(
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (connected) ...[
                      const SizedBox(height: 14),
                      const Row(
                        children: [
                          StatusBadge(
                            label: 'Connected',
                            color: AppColors.success,
                            icon: Icons.link_rounded,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'You can message each other in Chaloo.',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ],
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

class _MiniInfo extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MiniInfo({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 11, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                label.toUpperCase(),
                style: AppTextStyles.label.copyWith(fontSize: 8),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyStrong.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
