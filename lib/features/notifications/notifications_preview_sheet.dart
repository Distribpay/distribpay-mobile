import 'package:flutter/material.dart';

import 'package:distribpay/features/notifications/notifications_api_service.dart';
import 'package:distribpay/features/notifications/notifications_screen.dart';

class NotificationsPreviewSheet extends StatefulWidget {
  final String token;
  final VoidCallback? onOpenAll;

  const NotificationsPreviewSheet({
    super.key,
    required this.token,
    this.onOpenAll,
  });

  @override
  State<NotificationsPreviewSheet> createState() =>
      _NotificationsPreviewSheetState();
}

class _NotificationsPreviewSheetState extends State<NotificationsPreviewSheet> {
  bool _loading = true;
  bool _markingAll = false;
  String? _error;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final items = await NotificationsApiService.fetchNotifications(
        token: widget.token,
        limit: 8,
      );

      if (!mounted) return;

      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = NotificationsApiService.getErrorMessage(e);
      });
    }
  }

  Future<void> _markAllAsRead() async {
    if (_markingAll) return;

    setState(() {
      _markingAll = true;
    });

    try {
      await NotificationsApiService.markAllAsRead(
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _items = _items.map((item) {
          final copy = Map<String, dynamic>.from(item);
          copy['read'] = true;
          return copy;
        }).toList();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Toutes les notifications sont marquées comme lues'),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de marquer toutes les notifications'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _markingAll = false;
        });
      }
    }
  }

  Future<void> _openFullScreen() async {
    Navigator.of(context).pop();

    if (widget.onOpenAll != null) {
      widget.onOpenAll!();
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationsScreen(token: widget.token),
      ),
    );
  }

  Future<void> _openItem(Map<String, dynamic> item) async {
    final id = '${item['id'] ?? ''}'.trim();
    final isRead = item['read'] == true;

    if (!isRead && id.isNotEmpty) {
      try {
        await NotificationsApiService.markAsRead(
          id,
          token: widget.token,
        );

        if (mounted) {
          setState(() {
            _items = _items.map((e) {
              final copy = Map<String, dynamic>.from(e);
              if ('${copy['id'] ?? ''}'.trim() == id) {
                copy['read'] = true;
              }
              return copy;
            }).toList();
          });
        }
      } catch (_) {}
    }

    if (!mounted) return;

    Navigator.of(context).pop();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationsScreen(token: widget.token),
      ),
    );
  }

  int get _unreadCount => _items.where((e) => e['read'] != true).length;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF17212B),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(24),
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
          ),
          boxShadow: [
            BoxShadow(
              blurRadius: 24,
              offset: const Offset(0, -6),
              color: Colors.black.withValues(alpha: 0.28),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Aperçu notifications',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (_items.isNotEmpty)
                    TextButton(
                      onPressed: _markingAll ? null : _markAllAsRead,
                      child: Text(
                        _markingAll ? '...' : 'Tout lire',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _unreadCount > 0
                      ? '$_unreadCount non lue${_unreadCount > 1 ? 's' : ''}'
                      : 'Toutes les notifications',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.62),
                    fontSize: 11.8,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: CircularProgressIndicator(),
                )
              else if (_error != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2833),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              else if (_items.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2833),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: const Text(
                    'Aucune notification',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _items.length > 5 ? 5 : _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      return _PreviewNotificationTile(
                        item: item,
                        onTap: () => _openItem(item),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _openFullScreen,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2B64D8),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Voir toutes les notifications',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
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

class _PreviewNotificationTile extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onTap;

  const _PreviewNotificationTile({
    required this.item,
    required this.onTap,
  });

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    } catch (_) {
      return '--:--';
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = '${item['title'] ?? 'Notification'}'.trim();
    final message = '${item['message'] ?? ''}'.trim();
    final createdAt = '${item['createdAt'] ?? ''}'.trim();
    final isRead = item['read'] == true;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isRead ? const Color(0xFF1E2833) : const Color(0xFF243240),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isRead
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFF4DA3FF).withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isRead
                    ? Colors.white.withValues(alpha: 0.20)
                    : const Color(0xFF4DA3FF),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.isEmpty ? 'Notification' : title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message.isEmpty ? 'Sans contenu' : message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.70),
                      fontSize: 11.2,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _formatDate(createdAt),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.52),
                fontSize: 10.6,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
