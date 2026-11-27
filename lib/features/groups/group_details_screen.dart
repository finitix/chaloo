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
import '../../core/widgets/map_preview.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/travel_group.dart';
import '../../state/app_controller.dart';
import 'my_groups_screen.dart';

class GroupDetailsScreen extends StatelessWidget {
  final String groupId;

  const GroupDetailsScreen({super.key, required this.groupId});

  void _openChat(BuildContext context, TravelGroup group) {
    context.push(AppRoutes.conversation(group.conversationId));
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final group = app.groupById(groupId);
        if (group == null) {
          return ChalooPage(
            child: Column(
              children: [
                const ChalooAppBar(title: 'Group'),
                Expanded(
                  child: EmptyState(
                    icon: Icons.group_off_outlined,
                    title: 'Group not found',
                    message: 'This group is no longer available.',
                    actionLabel: 'Back to my groups',
                    onAction: () => context.pushReplacement(AppRoutes.myGroups),
                  ),
                ),
              ],
            ),
          );
        }

        return ChalooPage(
          bottomBar: BottomCta(
            child: PrimaryButton(
              label: 'Open group chat',
              icon: Icons.chat_bubble_outline_rounded,
              onPressed: () => _openChat(context, group),
            ),
            note: 'Coordinate the plan in chat. Chaloo does not book or pay for cabs.',
          ),
          child: Column(
            children: [
              ChalooAppBar(
                title: group.name,
                subtitle: group.kind.label,
                actions: [
                  CircleIconButton(
                    icon: Icons.chat_bubble_outline_rounded,
                    filled: true,
                    tooltip: 'Group chat',
                    onPressed: () => _openChat(context, group),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                  children: [
                    MapPreview(
                      from: group.sourcePoint,
                      to: group.destinationPoint,
                      height: 178,
                      fromLabel: group.source,
                      toLabel: group.destination,
                    ),
                    const SizedBox(height: 14),
                    ChalooCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${group.source} → ${group.destination}',
                            style: AppTextStyles.title.copyWith(fontSize: 14),
                          ),
                          const SizedBox(height: 12),
                          LabelValueRow(
                            label: 'Group ID',
                            value: group.id,
                          ),
                          LabelValueRow(
                            label: 'Travel date',
                            value: Formatters.dayMonthYear(group.travelDate),
                          ),
                          LabelValueRow(label: 'Meeting time', value: group.time),
                          LabelValueRow(
                            label: 'Travellers',
                            value:
                                '${group.members.length} member${group.members.length == 1 ? '' : 's'}',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const SectionHeader(
                      title: 'Members',
                      padding: EdgeInsets.only(bottom: 10),
                    ),
                    ChalooCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      child: Column(
                        children: [
                          for (final member in group.members)
                            _MemberRow(
                              member: member,
                              isMe:
                                  member.id == 'me' || member.id == app.meId,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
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
                                  Icons.forum_rounded,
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
                                      'Plan together in chat',
                                      style: AppTextStyles.bodyStrong.copyWith(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Agree on the meeting point, timing and how you will travel.',
                                      style: AppTextStyles.caption.copyWith(
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          PrimaryButton(
                            label: 'Message the group',
                            icon: Icons.chat_bubble_outline_rounded,
                            height: 46,
                            onPressed: () => _openChat(context, group),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const InfoBanner(
                      icon: Icons.shield_outlined,
                      message:
                          'Group members can only contact each other inside Chaloo. Phone numbers and exact addresses are not shared automatically.',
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

class _MemberRow extends StatelessWidget {
  final GroupMember member;
  final bool isMe;

  const _MemberRow({required this.member, required this.isMe});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          GroupMemberAvatar(member: member, size: 38),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              member.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyStrong.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (isMe)
            const StatusBadge(label: 'You', color: AppColors.orange)
          else
            Text(
              'Member',
              style: AppTextStyles.caption.copyWith(fontSize: 10),
            ),
        ],
      ),
    );
  }
}
