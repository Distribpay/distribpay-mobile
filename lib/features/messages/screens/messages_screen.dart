import 'package:flutter/material.dart';

import '../models/chat_thread.dart';
import '../services/messages_api_service.dart';
import 'chat_screen.dart';

enum MessageFilter {
  all,
  alerts,
  support,
}

class MessagesScreen extends StatefulWidget {
  final MessageFilter initialFilter;
  final String? autoOpenThreadTitle;

  const MessagesScreen({
    super.key,
    this.initialFilter = MessageFilter.all,
    this.autoOpenThreadTitle,
  });

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  static const Color _bgTop = Color(0xFF0F1822);
  static const Color _bgBottom = Color(0xFF1A2631);
  static const Color _bgSolid = Color(0xFF131D27);

  bool _loading = true;
  List<ChatThread> _threads = const [];
  late MessageFilter _selectedFilter;
  bool _didAutoOpen = false;
  String? _lastAutoOpenedTitle;

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter;
    _load();
  }

  @override
  void didUpdateWidget(covariant MessagesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    final filterChanged = oldWidget.initialFilter != widget.initialFilter;
    final titleChanged =
        oldWidget.autoOpenThreadTitle != widget.autoOpenThreadTitle;

    if (filterChanged) {
      _selectedFilter = widget.initialFilter;
    }

    if (titleChanged) {
      _didAutoOpen = false;
      _lastAutoOpenedTitle = null;
    }

    if (filterChanged && !titleChanged) {
      if (mounted) {
        setState(() {});
      }
      return;
    }

    if (titleChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await _load();
      });
    }
  }

  Future<void> _load() async {
    try {
      if (mounted) {
        setState(() {
          _loading = true;
        });
      }

      final data = await MessagesApiService.fetchThreads();
      if (!mounted) return;

      setState(() {
        _threads = data;
        _loading = false;
      });

      _tryAutoOpenThread();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Impossible de charger les conversations : ${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    }
  }

  void _tryAutoOpenThread() {
    if (_loading) return;

    final wantedTitle = widget.autoOpenThreadTitle?.trim();
    if (wantedTitle == null || wantedTitle.isEmpty) return;

    final normalizedWanted = wantedTitle.toLowerCase();

    if (_didAutoOpen && _lastAutoOpenedTitle == normalizedWanted) {
      return;
    }

    final match = _threads.where((e) {
      return e.title.trim().toLowerCase() == normalizedWanted;
    }).toList();

    if (match.isEmpty) return;

    _didAutoOpen = true;
    _lastAutoOpenedTitle = normalizedWanted;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatScreen(thread: match.first),
        ),
      );

      if (!mounted) return;
      await _load();
    });
  }

  String _fmtTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  bool _isAlertThread(ChatThread item) {
    if (item.type == ChatThreadType.alerts ||
        item.type == ChatThreadType.security) {
      return true;
    }

    final title = item.title.trim().toLowerCase();
    final last = item.lastMessage.trim().toLowerCase();
    final category = (item.lastMessageCategory ?? '').trim().toLowerCase();

    return title.contains('sécurité') ||
        title.contains('security') ||
        title.contains('kyc') ||
        title.contains('alerte') ||
        title.contains('annonce') ||
        title.contains('notification') ||
        last.contains('kyc') ||
        last.contains('sécurité') ||
        last.contains('security') ||
        last.contains('nouvel appareil') ||
        last.contains('vérification') ||
        last.contains('annonce') ||
        last.contains('alerte') ||
        category == 'kyc' ||
        category == 'security' ||
        category == 'announce' ||
        category == 'announcement';
  }

  List<ChatThread> get _filteredThreads {
    switch (_selectedFilter) {
      case MessageFilter.alerts:
        return _threads.where(_isAlertThread).toList();
      case MessageFilter.support:
        return _threads
            .where((e) => e.type == ChatThreadType.support || e.isSupport)
            .toList();
      case MessageFilter.all:
        return _threads;
    }
  }

  int get _alertsUnreadCount {
    return _threads
        .where(_isAlertThread)
        .fold<int>(0, (sum, item) => sum + item.unreadCount);
  }

  int get _supportUnreadCount {
    return _threads
        .where((e) => e.type == ChatThreadType.support || e.isSupport)
        .fold<int>(0, (sum, item) => sum + item.unreadCount);
  }

  int get _allUnreadCount {
    return _threads.fold<int>(0, (sum, item) => sum + item.unreadCount);
  }

  String _subtitleFromFilter() {
    switch (_selectedFilter) {
      case MessageFilter.alerts:
        return 'Sécurité, KYC, annonces, alertes compte';
      case MessageFilter.support:
        return 'Support, assistance, réponses';
      case MessageFilter.all:
        return 'Support, conversations, réponses';
    }
  }

  int _countForFilter(MessageFilter filter) {
    switch (filter) {
      case MessageFilter.alerts:
        return _alertsUnreadCount;
      case MessageFilter.support:
        return _supportUnreadCount;
      case MessageFilter.all:
        return _allUnreadCount;
    }
  }

  IconData _threadIcon(ChatThread item) {
    if (item.type == ChatThreadType.alerts) {
      return Icons.campaign_rounded;
    }
    if (item.type == ChatThreadType.security) {
      return Icons.shield_outlined;
    }
    if (item.type == ChatThreadType.support || item.isSupport) {
      return Icons.support_agent_rounded;
    }
    return Icons.chat_bubble_outline_rounded;
  }

  List<Color> _threadGradient(ChatThread item) {
    if (item.type == ChatThreadType.alerts) {
      return const [
        Color(0xFFFFB020),
        Color(0xFFFF7A18),
      ];
    }
    if (item.type == ChatThreadType.security) {
      return const [
        Color(0xFF22C55E),
        Color(0xFF15803D),
      ];
    }
    if (item.type == ChatThreadType.support || item.isSupport) {
      return const [
        Color(0xFF5F9CFF),
        Color(0xFF8D5CFF),
      ];
    }
    return const [
      Color(0xFF304252),
      Color(0xFF1C2732),
    ];
  }

  List<Color> _threadCardGradient(ChatThread item) {
    if (_isAlertThread(item)) {
      return const [
        Color(0xFF21314A),
        Color(0xFF172331),
      ];
    }
    return const [
      Color(0xFF223240),
      Color(0xFF18242F),
    ];
  }

  String _threadTypeLabel(ChatThread item) {
    if (item.type == ChatThreadType.alerts) return 'Annonce';
    if (item.type == ChatThreadType.security) return 'Sécurité';
    if (item.type == ChatThreadType.support || item.isSupport) {
      return 'Support';
    }
    return 'Message';
  }

  String _threadPreview(ChatThread item) {
    final raw = item.lastMessage.trim();

    if (raw.isEmpty) {
      if (item.lastMessageHasImage) {
        return 'Image envoyée';
      }
      if (item.lastMessageHasLink) {
        return 'Lien disponible';
      }
      if ((item.lastMessageCtaLabel ?? '').trim().isNotEmpty) {
        return 'Action disponible';
      }
      if (item.type == ChatThreadType.alerts) {
        return 'Nouvelle annonce disponible';
      }
      if (item.type == ChatThreadType.security) {
        return 'Nouvelle alerte sécurité';
      }
      if (item.type == ChatThreadType.support || item.isSupport) {
        return 'Aucun message';
      }
      return 'Aucun message';
    }

    final cleaned =
        raw.replaceAll('\n', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

    if (cleaned.isEmpty) return 'Aucun message';

    return cleaned;
  }

  List<_PreviewBadgeData> _threadBadges(ChatThread item) {
    final badges = <_PreviewBadgeData>[];

    if (item.lastMessageIsSystem) {
      badges.add(
        const _PreviewBadgeData(
          label: 'Système',
          icon: Icons.info_outline_rounded,
        ),
      );
    }

    if (item.lastMessageHasImage) {
      badges.add(
        const _PreviewBadgeData(
          label: 'Image',
          icon: Icons.image_outlined,
        ),
      );
    }

    if (item.lastMessageHasLink) {
      badges.add(
        const _PreviewBadgeData(
          label: 'Lien',
          icon: Icons.link_rounded,
        ),
      );
    }

    if ((item.lastMessageCtaLabel ?? '').trim().isNotEmpty) {
      badges.add(
        _PreviewBadgeData(
          label: item.lastMessageCtaLabel!.trim(),
          icon: Icons.ads_click_rounded,
        ),
      );
    }

    return badges;
  }

  Future<void> _openThread(ChatThread item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(thread: item),
      ),
    );

    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final visibleThreads = _filteredThreads;

    return Container(
      color: _bgSolid,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _bgTop,
              _bgBottom,
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.06),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                        boxShadow: [
                          BoxShadow(
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                            color: Colors.black.withValues(alpha: 0.18),
                          ),
                        ],
                      ),
                      child: Icon(
                        _selectedFilter == MessageFilter.alerts
                            ? Icons.notifications_active_rounded
                            : Icons.mail_rounded,
                        color: Colors.white.withValues(alpha: 0.92),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedFilter == MessageFilter.alerts
                                ? 'Centre d’alertes'
                                : 'Messagerie',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 22,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _subtitleFromFilter(),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white60,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _FilterChip(
                        label: 'Tout',
                        active: _selectedFilter == MessageFilter.all,
                        badge: _countForFilter(MessageFilter.all),
                        onTap: () {
                          setState(() {
                            _selectedFilter = MessageFilter.all;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FilterChip(
                        label: 'Alertes',
                        active: _selectedFilter == MessageFilter.alerts,
                        badge: _countForFilter(MessageFilter.alerts),
                        onTap: () {
                          setState(() {
                            _selectedFilter = MessageFilter.alerts;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FilterChip(
                        label: 'Support',
                        active: _selectedFilter == MessageFilter.support,
                        badge: _countForFilter(MessageFilter.support),
                        onTap: () {
                          setState(() {
                            _selectedFilter = MessageFilter.support;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? ListView(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
                        children: const [
                          _MessageThreadSkeleton(),
                          SizedBox(height: 10),
                          _MessageThreadSkeleton(),
                          SizedBox(height: 10),
                          _MessageThreadSkeleton(),
                          SizedBox(height: 10),
                          _MessageThreadSkeleton(),
                        ],
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: visibleThreads.isEmpty
                            ? ListView(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 24, 16, 110),
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF18242F),
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.08,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          height: 54,
                                          width: 54,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.white.withValues(
                                              alpha: 0.06,
                                            ),
                                          ),
                                          child: Icon(
                                            _selectedFilter ==
                                                    MessageFilter.alerts
                                                ? Icons
                                                    .notifications_none_rounded
                                                : Icons.mail_outline_rounded,
                                            color: Colors.white.withValues(
                                              alpha: 0.86,
                                            ),
                                            size: 26,
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        Text(
                                          _selectedFilter ==
                                                  MessageFilter.alerts
                                              ? 'Aucune alerte disponible'
                                              : 'Aucun message disponible',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15.2,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          _selectedFilter ==
                                                  MessageFilter.alerts
                                              ? 'Les nouvelles alertes, annonces et informations compte apparaîtront ici.'
                                              : 'Les conversations et réponses apparaîtront ici.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.64,
                                            ),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 14, 16, 110),
                                itemCount: visibleThreads.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final item = visibleThreads[index];
                                  final isAlert = _isAlertThread(item);
                                  final preview = _threadPreview(item);
                                  final badges = _threadBadges(item);

                                  return InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () => _openThread(item),
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: _threadCardGradient(item),
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: isAlert
                                              ? const Color(0xFF4DA3FF)
                                                  .withValues(alpha: 0.14)
                                              : Colors.white
                                                  .withValues(alpha: 0.08),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            blurRadius: 14,
                                            offset: const Offset(0, 8),
                                            color: Colors.black.withValues(
                                              alpha: 0.18,
                                            ),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            height: 50,
                                            width: 50,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: LinearGradient(
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                                colors: _threadGradient(item),
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  blurRadius: 12,
                                                  offset: const Offset(0, 5),
                                                  color: _threadGradient(item)
                                                      .last
                                                      .withValues(alpha: 0.18),
                                                ),
                                              ],
                                            ),
                                            child: Icon(
                                              _threadIcon(item),
                                              color: Colors.white,
                                              size: 22,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        item.title
                                                                .trim()
                                                                .isEmpty
                                                            ? 'Conversation'
                                                            : item.title.trim(),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 13.9,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      _fmtTime(item.lastAt),
                                                      style: TextStyle(
                                                        color: Colors.white
                                                            .withValues(
                                                          alpha: 0.50,
                                                        ),
                                                        fontSize: 11.3,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  preview,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color:
                                                        Colors.white.withValues(
                                                      alpha: 0.70,
                                                    ),
                                                    fontSize: 12.1,
                                                    fontWeight: FontWeight.w500,
                                                    height: 1.25,
                                                  ),
                                                ),
                                                const SizedBox(height: 7),
                                                Wrap(
                                                  spacing: 6,
                                                  runSpacing: 6,
                                                  children: [
                                                    _MiniThreadPill(
                                                      label: _threadTypeLabel(
                                                          item),
                                                    ),
                                                    ...badges.map(
                                                      (badge) =>
                                                          _MiniThreadPill(
                                                        label: badge.label,
                                                        icon: badge.icon,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              if (item.isOnline)
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration:
                                                      const BoxDecoration(
                                                    color: Color(0xFF4BE37C),
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              if (item.unreadCount > 0) ...[
                                                const SizedBox(height: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    gradient:
                                                        const LinearGradient(
                                                      begin: Alignment.topLeft,
                                                      end:
                                                          Alignment.bottomRight,
                                                      colors: [
                                                        Color(0xFF2B64D8),
                                                        Color(0xFF4DA3FF),
                                                      ],
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      999,
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        blurRadius: 10,
                                                        offset:
                                                            const Offset(0, 4),
                                                        color: const Color(
                                                          0xFF4DA3FF,
                                                        ).withValues(
                                                          alpha: 0.18,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  child: Text(
                                                    '${item.unreadCount}',
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 10.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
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

class _PreviewBadgeData {
  final String label;
  final IconData? icon;

  const _PreviewBadgeData({
    required this.label,
    this.icon,
  });
}

class _MiniThreadPill extends StatelessWidget {
  final String label;
  final IconData? icon;

  const _MiniThreadPill({
    required this.label,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 11,
              color: Colors.white.withValues(alpha: 0.72),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 9.8,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final int badge;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.active,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: active
              ? const Color(0xFF4DA3FF).withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.05),
          border: Border.all(
            color: active
                ? const Color(0xFF4DA3FF).withValues(alpha: 0.28)
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: active ? 0.96 : 0.82),
                  fontSize: 11.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (badge > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFF4DA3FF)
                      : Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$badge',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MessageThreadSkeleton extends StatefulWidget {
  const _MessageThreadSkeleton();

  @override
  State<_MessageThreadSkeleton> createState() => _MessageThreadSkeletonState();
}

class _MessageThreadSkeletonState extends State<_MessageThreadSkeleton>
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return Container(
          height: 82,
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
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
        );
      },
    );
  }
}
