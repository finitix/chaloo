import 'travel_group.dart';

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime sentAt;
  bool read;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.sentAt,
    this.read = false,
  });
}

class Conversation {
  final String id;
  final String title;
  final String? peerId;
  final int avatarSeed;
  final bool isGroup;
  final List<GroupMember> members;
  final List<ChatMessage> messages;

  /// Last message supplied by the server in conversation summaries, used when
  /// the full message list has not been loaded into [messages] yet.
  ChatMessage? previewMessage;
  int unreadCount;
  bool blocked;

  Conversation({
    required this.id,
    required this.title,
    this.peerId,
    this.avatarSeed = 0,
    this.isGroup = false,
    this.members = const [],
    List<ChatMessage>? messages,
    this.previewMessage,
    this.unreadCount = 0,
    this.blocked = false,
  }) : messages = messages ?? [];

  ChatMessage? get lastMessage =>
      messages.isNotEmpty ? messages.last : previewMessage;
}
