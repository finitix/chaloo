import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../data/models/chat.dart';
import '../../state/app_controller.dart';

class ChatScreen extends StatefulWidget {
  final String conversationId;

  const ChatScreen({super.key, required this.conversationId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();
  AppController? _app;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _app = context.read<AppController>();
      _app!.openConversation(widget.conversationId);
    });
  }

  @override
  void dispose() {
    _app?.closeConversation(widget.conversationId);
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool _isMine(ChatMessage message, AppController app) =>
      message.senderId == app.meId || message.senderId == 'me';

  Future<void> _send(AppController app) async {
    final message = _text.text.trim();
    if (message.isEmpty || _sending) return;
    setState(() => _sending = true);
    final result = await app.sendMessage(widget.conversationId, message);
    if (!mounted) return;
    setState(() => _sending = false);
    if (!result.ok) {
      showAppSnack(context, result.message, error: true);
      return;
    }
    _text.clear();
    _focus.requestFocus();
  }

  Future<void> _toggleBlock(
    AppController app,
    Conversation conversation,
  ) async {
    final blocking = !conversation.blocked;
    final confirmed = await showConfirmDialog(
      context,
      title: blocking ? 'Block this chat?' : 'Unblock this chat?',
      message: blocking
          ? 'You will not be able to send messages until you unblock. This only affects this conversation.'
          : 'Messages will be allowed again in this conversation.',
      confirmLabel: blocking ? 'Block' : 'Unblock',
      danger: blocking,
    );
    if (!confirmed || !mounted) return;
    final result = await app.setConversationBlocked(conversation.id, blocking);
    if (!mounted) return;
    showAppSnack(context, result.message, error: !result.ok);
  }

  Future<void> _report(AppController app, Conversation conversation) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Report this conversation?',
      message: 'Sends this conversation to the Chaloo moderation queue.',
      confirmLabel: 'Report',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    final result = await app.reportConversation(conversation);
    if (!mounted) return;
    showAppSnack(context, result.message, error: !result.ok);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final conversation = app.conversationById(widget.conversationId);
        if (conversation == null) {
          final loading = app.communityLoading ||
              app.isConversationLoading(widget.conversationId);
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(title: const Text('Chat')),
            body: loading
                ? const Center(child: CircularProgressIndicator())
                : const EmptyState(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Conversation not found',
                    message: 'This chat is no longer available.',
                  ),
          );
        }

        final messages = conversation.messages.reversed.toList();
        final refreshing = messages.isEmpty &&
            app.isConversationLoading(widget.conversationId);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: _ChatAppBar(
            conversation: conversation,
            app: app,
            onBlock: () => _toggleBlock(app, conversation),
            onReport: () => _report(app, conversation),
          ),
          body: Column(
            children: [
              Expanded(
                child: refreshing
                    ? const Center(child: CircularProgressIndicator())
                    : messages.isEmpty
                        ? const EmptyState(
                            icon: Icons.waving_hand_outlined,
                            title: 'Say hello',
                            message:
                                'Start the conversation. Keep plans inside Chaloo.',
                          )
                        : ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        itemCount: messages.length + 1,
                        itemBuilder: (context, index) {
                          if (index == messages.length) {
                            return const _ChatSafetyNote();
                          }
                          final message = messages[index];
                          return _MessageBubble(
                            message: message,
                            mine: _isMine(message, app),
                            showSender: conversation.isGroup,
                          );
                        },
                      ),
              ),
              if (conversation.blocked)
                _BlockedBar(
                  onUnblock: () => _toggleBlock(app, conversation),
                )
              else
                _Composer(
                  controller: _text,
                  focusNode: _focus,
                  onSend: () => _send(app),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Conversation conversation;
  final AppController app;
  final VoidCallback onBlock;
  final VoidCallback onReport;

  const _ChatAppBar({
    required this.conversation,
    required this.app,
    required this.onBlock,
    required this.onReport,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: const BoxDecoration(
          color: AppColors.background,
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: AppColors.white,
              ),
              tooltip: 'Back',
            ),
            ProfileAvatar(
              name: conversation.title,
              seed: conversation.avatarSeed,
              size: 38,
              showRing: conversation.isGroup,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.title.copyWith(fontSize: 15),
                  ),
                  Text(
                    conversation.isGroup
                        ? '${conversation.members.length} members • group chat'
                        : conversation.blocked
                            ? 'Blocked'
                            : 'Chat stays inside Chaloo',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              color: AppColors.card,
              icon: const Icon(
                Icons.more_vert_rounded,
                color: AppColors.white,
              ),
              onSelected: (value) {
                if (value == 'block') onBlock();
                if (value == 'report') onReport();
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'block',
                  child: Text(
                    conversation.blocked ? 'Unblock chat' : 'Block chat',
                  ),
                ),
                const PopupMenuItem(
                  value: 'report',
                  child: Text(
                    'Report conversation',
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;
  final bool showSender;

  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.showSender,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.78,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(13, 9, 13, 8),
            decoration: BoxDecoration(
              gradient: mine ? AppColors.orangeGradient : null,
              color: mine ? null : AppColors.card,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(mine ? 16 : 5),
                bottomRight: Radius.circular(mine ? 5 : 16),
              ),
              border: mine ? null : Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!mine && showSender) ...[
                  Text(
                    message.senderName,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 10,
                      color: AppColors.orange,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                ],
                Text(
                  message.text,
                  style: AppTextStyles.bodyStrong.copyWith(
                    fontSize: 13.5,
                    height: 1.4,
                    color: mine ? AppColors.black : AppColors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  Formatters.time(message.sentAt),
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 9,
                    color: mine
                        ? AppColors.black.withValues(alpha: 0.55)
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

class _ChatSafetyNote extends StatelessWidget {
  const _ChatSafetyNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.card.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.shield_outlined,
              size: 15,
              color: AppColors.orange,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Keep plans inside Chaloo. Never share OTPs, UPI PINs, card details or banking passwords. Phone numbers and seat details are never shown by default.',
                style: AppTextStyles.caption.copyWith(fontSize: 10, height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;

  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  style: AppTextStyles.bodyStrong.copyWith(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Message',
                    filled: true,
                    fillColor: AppColors.card,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.orange),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final enabled = value.text.trim().isNotEmpty;
                  return Material(
                    color: enabled ? AppColors.orange : AppColors.card,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: enabled ? onSend : null,
                      child: SizedBox(
                        width: 46,
                        height: 46,
                        child: Icon(
                          Icons.send_rounded,
                          size: 19,
                          color:
                              enabled ? AppColors.black : AppColors.textMuted,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlockedBar extends StatelessWidget {
  final VoidCallback onUnblock;

  const _BlockedBar({required this.onUnblock});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              const Icon(
                Icons.block_rounded,
                size: 17,
                color: AppColors.error,
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'You blocked this conversation. Messages are paused.',
                  style: AppTextStyles.caption,
                ),
              ),
              TextButton(
                onPressed: onUnblock,
                child: Text(
                  'Unblock',
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: AppColors.orange,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
