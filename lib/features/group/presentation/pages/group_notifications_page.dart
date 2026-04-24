import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/shared/widgets/app_error_view.dart';
import 'package:distribpay/shared/widgets/app_loader.dart';
import '../providers/group_notification_redirect_helper.dart';
import '../../data/models/group_model.dart';
import '../../data/models/group_notification_model.dart';
import '../providers/group_notifications_provider.dart';

class GroupNotificationsPage extends ConsumerWidget {
  final String token;
  final GroupModel group;

  const GroupNotificationsPage({
    super.key,
    required this.token,
    required this.group,
  });

  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);

  String _safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final yyyy = date.year.toString();
    final hh = date.hour.toString().padLeft(2, '0');
    final min = date.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yyyy à $hh:$min';
  }

  IconData _iconOf(GroupNotificationModel item) {
    switch (item.type.trim().toUpperCase()) {
      case 'GROUP_CONTRIBUTION_DECLARED':
        return Icons.payments_outlined;
      case 'GROUP_CONTRIBUTION_CONFIRMED':
        return Icons.task_alt_rounded;
      case 'GROUP_CONTRIBUTION_REJECTED':
        return Icons.cancel_rounded;
      case 'GROUP_CYCLE_READY':
        return Icons.event_available_rounded;
      case 'GROUP_CYCLE_RELEASED_BENEFICIARY':
      case 'GROUP_CYCLE_RELEASED_ADMIN':
        return Icons.account_balance_wallet_outlined;
      case 'GROUP_ADVANCE_RELEASED':
        return Icons.savings_outlined;
      case 'GROUP_WITHDRAWAL_CODE_SENT':
        return Icons.password_rounded;
      case 'GROUP_WITHDRAWAL_REJECTED':
        return Icons.block_rounded;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  Color _accentOf(GroupNotificationModel item) {
    switch (item.type.trim().toUpperCase()) {
      case 'GROUP_CONTRIBUTION_CONFIRMED':
      case 'GROUP_CYCLE_READY':
      case 'GROUP_CYCLE_RELEASED_BENEFICIARY':
      case 'GROUP_CYCLE_RELEASED_ADMIN':
      case 'GROUP_ADVANCE_RELEASED':
        return const Color(0xFF16C47F);
      case 'GROUP_CONTRIBUTION_REJECTED':
      case 'GROUP_WITHDRAWAL_REJECTED':
        return const Color(0xFFE53935);
      case 'GROUP_WITHDRAWAL_CODE_SENT':
        return const Color(0xFFFFB020);
      default:
        return const Color(0xFF4DA3FF);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = GroupNotificationsParams(
      token: token,
      group: group,
    );

    final state = ref.watch(groupNotificationsProvider(params));
    final notifier = ref.read(groupNotificationsProvider(params).notifier);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'Notifications du groupe',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          if (state.items.any((item) => !item.read))
            TextButton(
              onPressed: state.markingAll ? null : notifier.markAllAsRead,
              child: Text(
                state.markingAll ? '...' : 'Tout lire',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bgTop, _bgBottom],
          ),
        ),
        child: state.loading
            ? const AppLoader()
            : state.error != null
                ? AppErrorView(
                    message: state.error!,
                    onRetry: notifier.load,
                  )
                : RefreshIndicator(
                    onRefresh: notifier.refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                      children: [
                        _HeaderCard(
                          groupName: _safeText(group.name, fallback: 'Groupe'),
                          unreadCount: state.unreadCount,
                          onlyUnread: state.onlyUnread,
                          onToggleOnlyUnread: (value) {
                            notifier.setOnlyUnread(value);
                          },
                        ),
                        const SizedBox(height: 14),
                        if (state.items.isEmpty)
                          const _EmptyView()
                        else
                          ...state.items.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _NotificationTile(
                                item: item,
                                icon: _iconOf(item),
                                accent: _accentOf(item),
                                createdAt: _formatDate(item.createdAt),
                                onTap: () async {
                                  if (!item.read) {
                                    await notifier.markAsRead(item.id);
                                  }

                                  if (!context.mounted) return;

                                  await GroupNotificationRedirectHelper
                                      .openFromNotification(
                                    context: context,
                                    token: token,
                                    notification: item,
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

class _HeaderCard extends StatelessWidget {
  final String groupName;
  final int unreadCount;
  final bool onlyUnread;
  final ValueChanged<bool> onToggleOnlyUnread;

  const _HeaderCard({
    required this.groupName,
    required this.unreadCount,
    required this.onlyUnread,
    required this.onToggleOnlyUnread,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF14214B),
            Color(0xFF2745B8),
            Color(0xFF6A84FF),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            groupName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$unreadCount notification(s) non lue(s)',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.84),
              fontSize: 11.6,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Checkbox(
                value: onlyUnread,
                onChanged: (value) => onToggleOnlyUnread(value == true),
                activeColor: Colors.white,
                checkColor: const Color(0xFF2745B8),
                side: BorderSide(
                  color: Colors.white.withValues(alpha: 0.70),
                ),
              ),
              const Expanded(
                child: Text(
                  'Afficher uniquement les non lues',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.4,
                    fontWeight: FontWeight.w600,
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

class _NotificationTile extends StatelessWidget {
  final GroupNotificationModel item;
  final IconData icon;
  final Color accent;
  final String createdAt;
  final VoidCallback onTap;

  const _NotificationTile({
    required this.item,
    required this.icon,
    required this.accent,
    required this.createdAt,
    required this.onTap,
  });

  String _safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  @override
  Widget build(BuildContext context) {
    final unread = !item.read;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFF131C26),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: unread
                  ? accent.withValues(alpha: 0.30)
                  : Colors.white.withValues(alpha: 0.05),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 42,
                width: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.14),
                ),
                child: Icon(
                  icon,
                  color: accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _safeText(item.title, fallback: 'Notification'),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.2,
                              fontWeight:
                                  unread ? FontWeight.w800 : FontWeight.w700,
                            ),
                          ),
                        ),
                        if (unread)
                          Container(
                            height: 9,
                            width: 9,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: accent,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _safeText(item.message, fallback: 'Aucun détail'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.74),
                        fontSize: 11.4,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _MiniChip(label: createdAt),
                        if (_safeText(item.cycleId, fallback: '').isNotEmpty)
                          _MiniChip(label: _safeText(item.cycleId)),
                        if (_safeText(item.advanceId, fallback: '').isNotEmpty)
                          _MiniChip(label: _safeText(item.advanceId)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String label;

  const _MiniChip({
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.78),
          fontSize: 10.3,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.05),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Aucune notification',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14.4,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Les événements de ce groupe apparaîtront ici.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.70),
              fontSize: 11.6,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
