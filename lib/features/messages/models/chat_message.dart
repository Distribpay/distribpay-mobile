class ChatMessage {
  final String id;
  final String threadId;
  final String text;
  final bool isMe;
  final DateTime createdAt;
  final bool isRead;

  final bool isSystem;
  final String? category;
  final String? ctaLabel;
  final String? ctaAction;
  final String? imageUrl;
  final String? linkUrl;
  final DateTime? expiresAt;
  final Map<String, dynamic>? meta;

  const ChatMessage({
    required this.id,
    required this.threadId,
    required this.text,
    required this.isMe,
    required this.createdAt,
    this.isRead = true,
    this.isSystem = false,
    this.category,
    this.ctaLabel,
    this.ctaAction,
    this.imageUrl,
    this.linkUrl,
    this.expiresAt,
    this.meta,
  });

  bool get isExpired {
    final expiry = expiresAt;
    if (expiry == null) return false;
    return DateTime.now().isAfter(expiry);
  }

  String? get resolvedImageUrl {
    final direct = imageUrl?.trim();
    if (direct != null && direct.isNotEmpty) return direct;

    final map = meta;
    if (map == null) return null;

    final candidates = [
      map['imageUrl'],
      map['image_url'],
      map['image'],
      map['mediaUrl'],
      map['media_url'],
      map['imageBase64'],
      map['image_base64'],
    ];

    for (final value in candidates) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }

    return null;
  }

  String? get resolvedLinkUrl {
    final direct = linkUrl?.trim();
    if (direct != null && direct.isNotEmpty) return direct;

    final map = meta;
    if (map == null) return null;

    final candidates = [
      map['linkUrl'],
      map['link_url'],
      map['url'],
      map['href'],
      map['website'],
      map['externalUrl'],
      map['external_url'],
    ];

    for (final value in candidates) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }

    return null;
  }

  bool get hasCta {
    return (ctaLabel?.trim().isNotEmpty ?? false) ||
        (ctaAction?.trim().isNotEmpty ?? false) ||
        (resolvedLinkUrl?.trim().isNotEmpty ?? false);
  }

  bool get hasImage {
    return resolvedImageUrl?.trim().isNotEmpty ?? false;
  }

  bool get hasLink {
    return resolvedLinkUrl?.trim().isNotEmpty ?? false;
  }
}
