import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/travel_group.dart';
import '../../state/app_controller.dart';

class MyGroupsScreen extends StatelessWidget {
  const MyGroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final groups = app.groups;

        return ChalooPage(
          bottomBar: BottomCta(
            child: PrimaryButton(
              label: 'Plan a new group',
              icon: Icons.group_add_rounded,
              onPressed: () => context.push(AppRoutes.buddyGroupCreate),
            ),
            note:
                'Groups help airpool and buddy companions plan the trip in one chat.',
          ),
          child: Column(
            children: [
              ChalooAppBar(
                title: 'My groups',
                subtitle:
                    '${groups.length} group${groups.length == 1 ? '' : 's'} planning together',
              ),
              Expanded(
                child: groups.isEmpty
                    ? EmptyState(
                        icon: Icons.groups_2_outlined,
                        title: 'No groups yet',
                        message:
                            'Create a group from your connected buddies or from a matched Airpool request.',
                        actionLabel: 'Find travel buddies',
                        onAction: () => context.push(AppRoutes.buddies),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        children: [
                          for (final group in groups) ...[
                            _GroupCard(group: group),
                            const SizedBox(height: 10),
                          ],
                          const SizedBox(height: 6),
                          const InfoBanner(
                            icon: Icons.forum_outlined,
                            message:
                                'Any member can open the group chat. Plans stay private to the group.',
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

class _GroupCard extends StatelessWidget {
  final TravelGroup group;

  const _GroupCard({required this.group});

  @override
  Widget build(BuildContext context) {
    final accent = group.kind == GroupKind.airpool
        ? AppColors.info
        : AppColors.orange;

    return ChalooCard(
      onTap: () => context.push(AppRoutes.groupDetails(group.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withValues(alpha: 0.28)),
                ),
                child: Icon(
                  group.kind == GroupKind.airpool
                      ? Icons.flight_takeoff_rounded
                      : Icons.groups_2_rounded,
                  size: 19,
                  color: accent,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.title.copyWith(fontSize: 14.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      group.kind.label,
                      style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              StatusBadge(label: group.id, color: AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.place_outlined,
                size: 13,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${group.source} → ${group.destination}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyStrong.copyWith(fontSize: 12.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 12,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                '${Formatters.dayMonth(group.travelDate)} • ${group.time}',
                style: AppTextStyles.caption.copyWith(fontSize: 10.5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              AvatarStack(
                names: [for (final member in group.members) member.name],
              ),
              const SizedBox(width: 8),
              Text(
                '${group.members.length} member${group.members.length == 1 ? '' : 's'}',
                style: AppTextStyles.caption.copyWith(fontSize: 10.5),
              ),
              const Spacer(),
              SizedBox(
                height: 36,
                child: PrimaryButton(
                  label: 'Group chat',
                  icon: Icons.chat_bubble_outline_rounded,
                  expand: false,
                  height: 36,
                  onPressed: () => context.push(
                    AppRoutes.conversation(group.conversationId),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class GroupMemberAvatar extends StatelessWidget {
  final GroupMember member;
  final double size;

  const GroupMemberAvatar({super.key, required this.member, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return ProfileAvatar(
      name: member.name,
      seed: member.avatarSeed,
      size: size,
    );
  }
}
