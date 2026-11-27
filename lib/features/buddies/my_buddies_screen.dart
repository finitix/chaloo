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
import '../../data/models/buddy.dart';
import '../../state/app_controller.dart';

class MyBuddiesScreen extends StatelessWidget {
  const MyBuddiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final buddies = app.connectedBuddies;

        return ChalooPage(
          bottomBar: buddies.isEmpty
              ? null
              : BottomCta(
                  child: PrimaryButton(
                    label: 'Create a travel group',
                    icon: Icons.group_add_rounded,
                    onPressed: () =>
                        context.push(AppRoutes.buddyGroupCreate),
                  ),
                  note:
                      'Pick connected buddies, set a route and plan together in a group chat.',
                ),
          child: Column(
            children: [
              ChalooAppBar(
                title: 'My buddies',
                subtitle: '${buddies.length} connected',
                actions: [
                  CircleIconButton(
                    icon: Icons.person_search_rounded,
                    filled: true,
                    tooltip: 'Find buddies',
                    onPressed: () => context.push(AppRoutes.buddies),
                  ),
                ],
              ),
              Expanded(
                child: buddies.isEmpty
                    ? EmptyState(
                        icon: Icons.people_outline_rounded,
                        title: 'No buddies yet',
                        message:
                            'Connect with travellers heading your way. You can then chat and plan the trip together.',
                        actionLabel: 'Find travel buddies',
                        onAction: () => context.push(AppRoutes.buddies),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                        children: [
                          for (final buddy in buddies) ...[
                            _ConnectedBuddyCard(buddy: buddy, app: app),
                            const SizedBox(height: 10),
                          ],
                          const SizedBox(height: 6),
                          const InfoBanner(
                            icon: Icons.group_outlined,
                            message:
                                'Create a group when you want to plan one ride together. Group members can chat and book a shared cab.',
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

class _ConnectedBuddyCard extends StatelessWidget {
  final TravelBuddy buddy;
  final AppController app;

  const _ConnectedBuddyCard({required this.buddy, required this.app});

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      onTap: () => context.push(AppRoutes.buddyDetails(buddy.id)),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ProfileAvatar(
            name: buddy.name,
            seed: buddy.avatarSeed,
            size: 46,
            showRing: true,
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
                        buddy.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyStrong.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    const StatusBadge(
                      label: 'Buddy',
                      color: AppColors.success,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${buddy.from} → ${buddy.to}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                ),
                Text(
                  '${Formatters.dayMonth(buddy.date)} • ${buddy.time}',
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          CircleIconButton(
            icon: Icons.chat_bubble_outline_rounded,
            filled: true,
            tooltip: 'Message',
            onPressed: () {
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
            },
          ),
        ],
      ),
    );
  }
}
