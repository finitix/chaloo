import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/inputs.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../data/models/chat.dart';
import '../../state/app_controller.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final conversations = app.conversations.where((conversation) {
          if (_query.trim().isEmpty) return true;
          final last = conversation.lastMessage?.text.toLowerCase() ?? '';
          return conversation.title.toLowerCase().contains(_query) ||
              last.contains(_query);
        }).toList();

        return ChalooPage(
          child: Column(
            children: [
              ChalooAppBar(
                title: 'Messages',
                subtitle: '${app.unreadMessageCount} unread',
                actions: [
                  if (app.unreadMessageCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.orange,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${app.unreadMessageCount}',
                        style: AppTextStyles.captionStrong.copyWith(
                          color: AppColors.black,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
                child: SearchInput(
                  controller: _search,
                  hint: 'Search by name or message',
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                ),
              ),
              Expanded(
                child: conversations.isEmpty
                    ? EmptyState(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: _query.isEmpty
                            ? 'No conversations yet'
                            : 'No matches',
                        message: _query.isEmpty
                            ? 'Connect with a travel buddy, Airpool traveller or train friend to start chatting.'
                            : 'Try a different name or message.',
                        actionLabel:
                            _query.isEmpty ? 'Explore Chaloo' : null,
                        onAction: _query.isEmpty
                            ? () => context.go(AppRoutes.explore)
                            : null,
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        children: [
                          ChalooCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            child: Column(
                              children: [
                                for (var i = 0;
                                    i < conversations.length;
                                    i++) ...[
                                  _ConversationTile(
                                    conversation: conversations[i],
                                    onTap: () => context.push(
                                      AppRoutes.conversation(
                                        conversations[i].id,
                                      ),
                                    ),
                                  ),
                                  if (i != conversations.length - 1)
                                    const Divider(
                                      height: 1,
                                      color: AppColors.border,
                                    ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          const InfoBanner(
                            icon: Icons.shield_outlined,
                            message:
                                'Phone numbers are not shown by default. Keep seat and exchange details inside Chaloo.',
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

class _ConversationTile extends StatelessWidget {
  final Conversation conversation;
  final VoidCallback onTap;

  const _ConversationTile({required this.conversation, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final meId = context.watch<AppController>().meId;
    final last = conversation.lastMessage;
    final unread = conversation.unreadCount > 0;
    final preview = last == null
        ? 'Start the conversation'
        : last.senderId == meId
            ? 'You: ${last.text}'
            : last.text;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            ProfileAvatar(
              name: conversation.title,
              seed: conversation.avatarSeed,
              size: 46,
              showRing: conversation.isGroup,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversation.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.title.copyWith(
                            fontSize: 14,
                            fontWeight:
                                unread ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                      ),
                      if (conversation.blocked) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.block_rounded,
                          size: 12,
                          color: AppColors.error,
                        ),
                      ],
                      if (last != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          Formatters.relative(last.sentAt),
                          style: AppTextStyles.caption.copyWith(fontSize: 9.5),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (conversation.isGroup) ...[
                        const Icon(
                          Icons.group_outlined,
                          size: 11,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 11.5,
                            color: unread
                                ? AppColors.textSecondary
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                      if (unread) ...[
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(minWidth: 19),
                          height: 19,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            color: AppColors.orange,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${conversation.unreadCount}',
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 9.5,
                              color: AppColors.black,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
