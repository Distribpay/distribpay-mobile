import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/chat_message.dart';
import '../models/chat_thread.dart';
import '../services/messages_api_service.dart';
import 'package:distribpay/features/messages/message_cta_opener.dart';

class ChatScreen extends StatefulWidget {
  final ChatThread thread;

  const ChatScreen({super.key, required this.thread});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const Color _bgTop = Color(0xFF0F1822);
  static const Color _bgBottom = Color(0xFF1A2631);
  static const Color _bgSolid = Color(0xFF131D27);

  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _loading = true;
  bool _sending = false;
  bool _markingAsRead = false;
  List<ChatMessage> _messages = [];

  bool get _isReadonlyThread {
    return widget.thread.type == ChatThreadType.alerts ||
        widget.thread.type == ChatThreadType.security;
  }

  bool get _hasUnreadIncomingMessages {
    return _messages.any((m) => !m.isMe && !m.isRead);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    try {
      if (!silent && mounted) {
        setState(() {
          _loading = true;
        });
      }

      final data = await MessagesApiService.fetchMessages(widget.thread.id);
      if (!mounted) return;

      final visibleMessages = data.where((m) => !m.isExpired).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

      setState(() {
        _messages = visibleMessages;
        _loading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });

      await _markCurrentThreadAsReadIfNeeded();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Impossible de charger les messages : ${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    }
  }

  Future<void> _markCurrentThreadAsReadIfNeeded() async {
    if (_markingAsRead) return;
    if (!_hasUnreadIncomingMessages) return;

    _markingAsRead = true;
    try {
      await MessagesApiService.markThreadAsRead(widget.thread.id);

      if (!mounted) return;

      setState(() {
        _messages = _messages
            .map(
              (m) => m.isMe
                  ? m
                  : ChatMessage(
                      id: m.id,
                      threadId: m.threadId,
                      text: m.text,
                      isMe: m.isMe,
                      createdAt: m.createdAt,
                      isRead: true,
                      isSystem: m.isSystem,
                      category: m.category,
                      ctaLabel: m.ctaLabel,
                      ctaAction: m.ctaAction,
                      imageUrl: m.imageUrl,
                      linkUrl: m.linkUrl,
                      expiresAt: m.expiresAt,
                      meta: m.meta,
                    ),
            )
            .toList();
      });
    } catch (_) {
      // Ne pas bloquer l’UI si le mark-as-read échoue
    } finally {
      _markingAsRead = false;
    }
  }

  Future<void> _send() async {
    if (_isReadonlyThread) return;
    if (_sending) return;

    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _sending = true;
    });

    try {
      final sentMessage = await MessagesApiService.sendSupportMessage(
        text: text,
      );

      if (!mounted) return;

      setState(() {
        _messages = [..._messages, sentMessage];
        _controller.clear();
        _sending = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _sending = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Impossible d’envoyer le message : ${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    }
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;

    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent + 120,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  String _fmt(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  IconData _threadIcon() {
    switch (widget.thread.type) {
      case ChatThreadType.alerts:
        return Icons.campaign_rounded;
      case ChatThreadType.security:
        return Icons.shield_outlined;
      case ChatThreadType.support:
        return Icons.support_agent_rounded;
      case ChatThreadType.regular:
        return Icons.chat_bubble_outline_rounded;
    }
  }

  List<Color> _threadGradient() {
    switch (widget.thread.type) {
      case ChatThreadType.alerts:
        return const [Color(0xFFFFB020), Color(0xFFFF7A18)];
      case ChatThreadType.security:
        return const [Color(0xFF22C55E), Color(0xFF15803D)];
      case ChatThreadType.support:
        return const [Color(0xFF5F9CFF), Color(0xFF8D5CFF)];
      case ChatThreadType.regular:
        return const [Color(0xFF304252), Color(0xFF1C2732)];
    }
  }

  String _subtitleForThread() {
    switch (widget.thread.type) {
      case ChatThreadType.alerts:
        return 'Annonces, nouveautés, informations compte';
      case ChatThreadType.security:
        return 'Sécurité, appareil, protection du compte';
      case ChatThreadType.support:
        return 'Assistance, réponses, support client';
      case ChatThreadType.regular:
        return 'Conversation';
    }
  }

  Color _categoryColor(String? category) {
    switch ((category ?? '').toUpperCase()) {
      case 'KYC':
        return const Color(0xFF4DA3FF);
      case 'SECURITY':
        return const Color(0xFF22C55E);
      case 'ANNOUNCE':
      case 'ANNOUNCEMENT':
        return const Color(0xFFFFB020);
      default:
        return const Color(0xFF7C5CFF);
    }
  }

  IconData _categoryIcon(String? category) {
    switch ((category ?? '').toUpperCase()) {
      case 'KYC':
        return Icons.verified_user_outlined;
      case 'SECURITY':
        return Icons.shield_outlined;
      case 'ANNOUNCE':
      case 'ANNOUNCEMENT':
        return Icons.campaign_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  String _categoryLabel(String? category) {
    switch ((category ?? '').toUpperCase()) {
      case 'KYC':
        return 'KYC';
      case 'SECURITY':
        return 'Sécurité';
      case 'ANNOUNCE':
      case 'ANNOUNCEMENT':
        return 'Annonce';
      default:
        return 'Système';
    }
  }

  Future<void> _openExternalLink(String rawUrl) async {
    final value = rawUrl.trim();
    if (value.isEmpty) return;

    Uri? uri = Uri.tryParse(value);

    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lien invalide')),
      );
      return;
    }

    if (!uri.hasScheme) {
      uri = Uri.tryParse('https://$value');
    }

    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lien invalide')),
      );
      return;
    }

    final ok = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir le lien')),
      );
    }
  }

  Future<void> _onTapMessageCta(ChatMessage message) async {
    final ctaAction = (message.ctaAction ?? '').trim();
    final linkUrl = (message.linkUrl ?? '').trim();
    final category = (message.category ?? '').toUpperCase();

    final meta = message.meta;
    final metaMap = (meta is Map)
        ? Map<String, dynamic>.from(meta as Map)
        : <String, dynamic>{};

    final ctaType =
        (metaMap['ctaType'] ?? metaMap['cta_type'] ?? metaMap['type'] ?? '')
            .toString()
            .trim();

    final resolvedAction = ctaAction.isNotEmpty
        ? ctaAction
        : (metaMap['ctaAction'] ??
                metaMap['cta_action'] ??
                metaMap['action'] ??
                '')
            .toString()
            .trim();

    final title = (metaMap['title'] ?? '').toString().toLowerCase();
    final body = message.text.trim().toLowerCase();
    final combined = '$title $body ${resolvedAction.toLowerCase()}';

    if (linkUrl.isNotEmpty) {
      await _openExternalLink(linkUrl);
      return;
    }

    final isVaultNotification = combined.contains('blocage') ||
        combined.contains('déblocage') ||
        combined.contains('deblocage') ||
        combined.contains('coffre') ||
        combined.contains('fonds sécurisés') ||
        combined.contains('fonds securises') ||
        combined.contains('vault');

    if (resolvedAction.isNotEmpty || ctaType.isNotEmpty) {
      await MessageCtaOpener.open(
        context,
        ctaType: ctaType,
        ctaAction: resolvedAction,
      );
      return;
    }

    if (isVaultNotification) {
      await MessageCtaOpener.open(
        context,
        ctaType: 'INTERNAL_ROUTE',
        ctaAction: '/vault',
      );
      return;
    }

    if (category == 'KYC') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Redirection KYC à brancher ensuite')),
      );
      return;
    }

    if (category == 'SECURITY') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Parcours sécurité à brancher ensuite')),
      );
      return;
    }

    if (category == 'ANNOUNCE' || category == 'ANNOUNCEMENT') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Détail de l’annonce à brancher ensuite')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Action à brancher ensuite')),
    );
  }

  Uint8List? _tryDecodeDataImage(String value) {
    final raw = value.trim();
    if (!raw.startsWith('data:image/')) return null;

    final commaIndex = raw.indexOf(',');
    if (commaIndex <= 0 || commaIndex >= raw.length - 1) return null;

    final payload = raw.substring(commaIndex + 1);

    try {
      return base64Decode(payload);
    } catch (_) {
      return null;
    }
  }

  Widget _buildMessageImage(ChatMessage message) {
    final source = (message.imageUrl ?? '').trim();
    if (source.isEmpty) {
      return const SizedBox.shrink();
    }

    final bytes = _tryDecodeDataImage(source);

    if (bytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Image.memory(
            bytes,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) {
              return _buildImageFallback();
            },
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Image.network(
          source,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) {
            return _buildImageFallback();
          },
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return Container(
              color: Colors.white.withValues(alpha: 0.05),
              alignment: Alignment.center,
              child: const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildImageFallback() {
    return Container(
      color: Colors.white.withValues(alpha: 0.05),
      alignment: Alignment.center,
      child: Text(
        'Image indisponible',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.70),
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildSystemMessageBubble(ChatMessage m) {
    final accent = _categoryColor(m.category);
    final hasAction = m.hasCta || m.hasLink;
    final hasImage = m.hasImage;
    final hasLink = m.hasLink;
    final text = m.text.trim().isEmpty ? 'Message système' : m.text.trim();

    final buttonLabel = (m.ctaLabel ?? '').trim().isNotEmpty
        ? m.ctaLabel!.trim()
        : (hasLink ? 'Ouvrir le lien' : 'Ouvrir');

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 310),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF21314A), Color(0xFF172331)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.24)),
          boxShadow: [
            BoxShadow(
              blurRadius: 12,
              offset: const Offset(0, 6),
              color: Colors.black.withValues(alpha: 0.16),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: accent.withValues(alpha: 0.28)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _categoryIcon(m.category),
                        size: 14,
                        color: accent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _categoryLabel(m.category),
                        style: TextStyle(
                          color: accent,
                          fontSize: 10.8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (!m.isRead)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF4DA3FF),
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.1,
                height: 1.42,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (hasImage) ...[
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: hasLink ? () => _onTapMessageCta(m) : null,
                child: _buildMessageImage(m),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (hasAction)
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => _onTapMessageCta(m),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.26),
                        ),
                      ),
                      child: Text(
                        buttonLabel,
                        style: TextStyle(
                          color: accent,
                          fontSize: 11.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                if (hasAction) const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _fmt(m.createdAt),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.66),
                      fontSize: 10.3,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserMessageBubble(ChatMessage m) {
    final isMe = m.isMe;
    final text = m.text.trim().isEmpty ? '...' : m.text.trim();

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          gradient: isMe
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF5F9CFF), Color(0xFF8D5CFF)],
                )
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF223240), Color(0xFF18242F)],
                ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              blurRadius: 12,
              offset: const Offset(0, 6),
              color: Colors.black.withValues(alpha: 0.15),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.2,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _fmt(m.createdAt),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 10.2,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage m) {
    if (m.isSystem) {
      return _buildSystemMessageBubble(m);
    }
    return _buildUserMessageBubble(m);
  }

  Widget _buildComposer() {
    if (_isReadonlyThread) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF223240), Color(0xFF18242F)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              boxShadow: [
                BoxShadow(
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                  color: Colors.black.withValues(alpha: 0.15),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  color: Colors.white.withValues(alpha: 0.74),
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Conversation en lecture seule',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF223240), Color(0xFF18242F)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                      color: Colors.black.withValues(alpha: 0.15),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _controller,
                  enabled: !_sending,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText:
                        _sending ? 'Envoi en cours...' : 'Écrire un message...',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.42),
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
            ),
            const SizedBox(width: 10),
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: _sending ? null : _send,
              child: Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF5F9CFF), Color(0xFF8D5CFF)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 14,
                      offset: const Offset(0, 8),
                      color: const Color(0xFF8D5CFF).withValues(alpha: 0.22),
                    ),
                  ],
                ),
                child: _sending
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF18242F),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 54,
                width: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
                child: Icon(
                  _threadIcon(),
                  color: Colors.white.withValues(alpha: 0.86),
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Aucun message disponible',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Les messages de cette conversation apparaîtront ici.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.64),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final threadGradient = _threadGradient();

    return Scaffold(
      backgroundColor: _bgSolid,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bgTop, _bgBottom],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF223240), Color(0xFF18242F)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 14,
                      offset: const Offset(0, 8),
                      color: Colors.black.withValues(alpha: 0.18),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.05),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: threadGradient,
                        ),
                      ),
                      child: Icon(_threadIcon(), color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.thread.title.trim().isEmpty
                                ? 'Conversation'
                                : widget.thread.title.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _subtitleForThread(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.62),
                              fontWeight: FontWeight.w500,
                              fontSize: 11.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? ListView(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                        children: const [
                          _ChatBubbleSkeleton(isMe: false),
                          SizedBox(height: 10),
                          _ChatBubbleSkeleton(isMe: true),
                          SizedBox(height: 10),
                          _ChatBubbleSkeleton(isMe: false),
                          SizedBox(height: 10),
                          _ChatBubbleSkeleton(isMe: true),
                        ],
                      )
                    : _messages.isEmpty
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            onRefresh: () => _load(silent: true),
                            child: ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                14,
                                16,
                                12,
                              ),
                              itemCount: _messages.length,
                              itemBuilder: (context, index) {
                                final m = _messages[index];
                                return _buildMessageBubble(m);
                              },
                            ),
                          ),
              ),
              _buildComposer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatBubbleSkeleton extends StatefulWidget {
  final bool isMe;

  const _ChatBubbleSkeleton({required this.isMe});

  @override
  State<_ChatBubbleSkeleton> createState() => _ChatBubbleSkeletonState();
}

class _ChatBubbleSkeletonState extends State<_ChatBubbleSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: widget.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) {
          return Container(
            width: 210,
            height: 62,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-1.0 + (_controller.value * 2), 0),
                end: Alignment(1.0 + (_controller.value * 2), 0),
                colors: const [
                  Color(0xFF223240),
                  Color(0xFF2A3A48),
                  Color(0xFF223240),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
          );
        },
      ),
    );
  }
}
