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
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/connection_status.dart';
import '../../data/models/train.dart';
import '../../state/app_controller.dart';
import '../community/widgets/community_widgets.dart';

class TrainFriendDetailsScreen extends StatelessWidget {
  final String friendId;

  const TrainFriendDetailsScreen({super.key, required this.friendId});

  void _message(BuildContext context, AppController app, TrainFriend friend) {
    final conversation = app.conversationWithTrainFriend(friend);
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

  Future<void> _report(BuildContext context, TrainFriend friend) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Report ${friend.name}?',
      message: 'Sends this profile to the Chaloo moderation queue for review.',
      confirmLabel: 'Report',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    final app = context.read<AppController>();
    final result = await app.reportContent(
      targetType: 'train_friend',
      targetRef: friend.id,
      reason: 'Reported from train friend profile',
    );
    if (!context.mounted) return;
    showAppSnack(context, result.message, error: !result.ok);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final friend = app.trainFriendById(friendId);
        if (friend == null) {
          return ChalooPage(
            child: Column(
              children: [
                const ChalooAppBar(title: 'Train friend'),
                Expanded(
                  child: EmptyState(
                    icon: Icons.person_off_outlined,
                    title: 'Profile not found',
                    message: 'This traveller may have been removed.',
                    actionLabel: 'Back to train friends',
                    onAction: () => context.go(AppRoutes.train),
                  ),
                ),
              ],
            ),
          );
        }

        final status = app.trainFriendStatus(friend.id);
        final connected = status == ConnectionStatus.connected;
        final compatibility = app.trainProfile == null
            ? friend.compatibility
            : app.trainCompatibility(friend);

        return ChalooPage(
          bottomBar: BottomCta(
            child: connected
                ? PrimaryButton(
                    label: 'Message on Chaloo',
                    icon: Icons.chat_bubble_outline_rounded,
                    onPressed: () => _message(context, app, friend),
                  )
                : PrimaryButton(
                    label: 'Connect',
                    icon: Icons.person_add_alt_1_rounded,
                    onPressed: () async {
                      final result = await app.requestTrainFriend(friend);
                      if (!context.mounted) return;
                      showAppSnack(
                        context,
                        result.message,
                        error: !result.ok,
                      );
                    },
                  ),
            note:
                'Connecting opens a private chat. Phone numbers and seats stay hidden.',
          ),
          child: Column(
            children: [
              ChalooAppBar(
                title: friend.name,
                subtitle: 'Train friend',
                actions: [
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: AppColors.textSecondary,
                    ),
                    color: AppColors.card,
                    onSelected: (value) {
                      if (value == 'report') _report(context, friend);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'report',
                        child: Text('Report profile'),
                      ),
                    ],
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                  children: [
                    Center(
                      child: Column(
                        children: [
                          ProfileAvatar(
                            name: friend.name,
                            seed: friend.avatarSeed,
                            size: 88,
                            showRing: connected,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                friend.name,
                                style: AppTextStyles.h2.copyWith(fontSize: 21),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${friend.age}',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          CompatibilityBadge(score: compatibility),
                          if (connected) ...[
                            const SizedBox(height: 8),
                            const StatusBadge(
                              label: 'Connected on Chaloo',
                              color: AppColors.success,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    ChalooCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.orange.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.train_rounded,
                                  size: 19,
                                  color: AppColors.orange,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      friend.trainName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodyStrong.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'Train ${friend.trainNumber}',
                                      style: AppTextStyles.caption.copyWith(
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TagPill(
                                label: friend.language,
                                icon: Icons.translate_rounded,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          RouteSummary(
                            from: friend.boarding,
                            to: friend.destination,
                            trailing: Formatters.dayMonth(friend.journeyDate),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    ChalooCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('About', style: AppTextStyles.h3.copyWith(fontSize: 15)),
                          const SizedBox(height: 8),
                          Text(
                            friend.intro.isEmpty
                                ? 'No intro added.'
                                : friend.intro,
                            style: AppTextStyles.body.copyWith(height: 1.55),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'INTERESTS',
                            style: AppTextStyles.label.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          InterestTags(interests: friend.interests, limit: 10),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const InfoBanner(
                      icon: Icons.shield_outlined,
                      message:
                          'Chaloo does not verify tickets, seats or identity. Never share OTPs, banking details or your exact coach publicly.',
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: GhostButton(
                        label: 'Report this profile',
                        icon: Icons.flag_outlined,
                        color: AppColors.textMuted,
                        onPressed: () => _report(context, friend),
                      ),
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
