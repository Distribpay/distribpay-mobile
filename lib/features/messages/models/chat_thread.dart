enum ChatThreadType {
  support,
  security,
  alerts,
  regular,
}

class ChatThread {
  final String id;
  final String title;
  final String lastMessage;
  final DateTime lastAt;
  final int unreadCount;
  final bool isSupport;
  final bool isOnline;
  final ChatThreadType type;

  final String? lastMessageCategory;
  final String? lastMessageType;
  final String? lastMessageCtaLabel;
  final bool lastMessageHasImage;
  final bool lastMessageHasLink;
  final bool lastMessageIsSystem;

  const ChatThread({
    required this.id,
    required this.title,
    required this.lastMessage,
    required this.lastAt,
    this.unreadCount = 0,
    this.isSupport = false,
    this.isOnline = false,
    this.type = ChatThreadType.regular,
    this.lastMessageCategory,
    this.lastMessageType,
    this.lastMessageCtaLabel,
    this.lastMessageHasImage = false,
    this.lastMessageHasLink = false,
    this.lastMessageIsSystem = false,
  });
}
