import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/app_loader.dart';
import '../../data/models/group_financial_event_model.dart';
import '../../data/models/group_journal_event_model.dart';
import '../../data/models/group_model.dart';
import '../providers/group_journal_provider.dart';
import '../providers/group_journal_state.dart';

class GroupSharedJournalPage extends ConsumerWidget {
  final String token;
  final GroupModel group;

  const GroupSharedJournalPage({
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

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  IconData _businessIcon(String type) {
    switch (type.trim().toUpperCase()) {
      case 'CONTRIBUTION_PAID':
      case 'CONTRIBUTION_PARTIAL':
      case 'CONTRIBUTION_CONFIRMED':
        return Icons.payments_outlined;
      case 'CONTRIBUTION_REJECTED':
      case 'CONTRIBUTION_CANCELLED':
        return Icons.cancel_outlined;
      case 'CYCLE_FULLY_FUNDED':
        return Icons.event_available_rounded;
      default:
        return Icons.history_rounded;
    }
  }

  Color _businessAccent(String type) {
    switch (type.trim().toUpperCase()) {
      case 'CONTRIBUTION_PAID':
      case 'CONTRIBUTION_CONFIRMED':
      case 'CYCLE_FULLY_FUNDED':
        return const Color(0xFF16C47F);
      case 'CONTRIBUTION_PARTIAL':
        return const Color(0xFF4DA3FF);
      case 'CONTRIBUTION_REJECTED':
      case 'CONTRIBUTION_CANCELLED':
        return const Color(0xFFE53935);
      default:
        return const Color(0xFF8DB4FF);
    }
  }

  IconData _financialIcon(String direction) {
    return direction.trim().toUpperCase() == 'IN'
        ? Icons.south_west_rounded
        : Icons.north_east_rounded;
  }

  Color _financialAccent(String direction) {
    return direction.trim().toUpperCase() == 'IN'
        ? const Color(0xFF16C47F)
        : const Color(0xFFE53935);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = GroupJournalParams(
      token: token,
      group: group,
    );

    final state = ref.watch(groupJournalProvider(params));
    final notifier = ref.read(groupJournalProvider(params).notifier);

    final isBusiness = state.activeTab == GroupJournalTab.business;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'Journal partagé',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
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
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                      children: [
                        _JournalHeader(
                          groupName: _safeText(group.name, fallback: 'Groupe'),
                          activeTab: state.activeTab,
                          onTabChanged: notifier.setTab,
                        ),
                        const SizedBox(height: 14),
                        if (isBusiness) ...[
                          if (state.businessItems.isEmpty)
                            const _EmptyJournalView(
                              title: 'Aucun événement métier',
                              subtitle:
                                  'Les cotisations, validations et étapes du cycle apparaîtront ici.',
                            )
                          else
                            ...state.businessItems.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _BusinessJournalTile(
                                  item: item,
                                  icon: _businessIcon(item.type),
                                  accent: _businessAccent(item.type),
                                  formattedDate: _formatDate(
                                    item.eventAt ?? item.createdAt,
                                  ),
                                ),
                              ),
                            ),
                          if (state.businessHasMore) ...[
                            const SizedBox(height: 4),
                            _LoadMoreButton(
                              loading: state.loadingMore,
                              onPressed: notifier.loadMoreBusiness,
                            ),
                          ],
                        ] else ...[
                          if (state.financialItems.isEmpty)
                            const _EmptyJournalView(
                              title: 'Aucun mouvement financier',
                              subtitle:
                                  'Les entrées et sorties du solde groupe apparaîtront ici.',
                            )
                          else
                            ...state.financialItems.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _FinancialJournalTile(
                                  item: item,
                                  icon: _financialIcon(item.direction),
                                  accent: _financialAccent(item.direction),
                                  formattedDate: _formatDate(
                                    item.eventAt ?? item.createdAt,
                                  ),
                                  formatAmount: _formatAmount,
                                ),
                              ),
                            ),
                          if (state.financialHasMore) ...[
                            const SizedBox(height: 4),
                            _LoadMoreButton(
                              loading: state.loadingMore,
                              onPressed: notifier.loadMoreFinancial,
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _JournalHeader extends StatelessWidget {
  final String groupName;
  final GroupJournalTab activeTab;
  final ValueChanged<GroupJournalTab> onTabChanged;

  const _JournalHeader({
    required this.groupName,
    required this.activeTab,
    required this.onTabChanged,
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
            'Journal métier et historique financier du groupe.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.84),
              fontSize: 11.6,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _TabButton(
                  label: 'Journal',
                  selected: activeTab == GroupJournalTab.business,
                  onTap: () => onTabChanged(GroupJournalTab.business),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TabButton(
                  label: 'Financier',
                  selected: activeTab == GroupJournalTab.financial,
                  onTap: () => onTabChanged(GroupJournalTab.financial),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.white : Colors.white.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? const Color(0xFF2745B8) : Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12.4,
            ),
          ),
        ),
      ),
    );
  }
}

class _BusinessJournalTile extends StatelessWidget {
  final GroupJournalEventModel item;
  final IconData icon;
  final Color accent;
  final String formattedDate;

  const _BusinessJournalTile({
    required this.item,
    required this.icon,
    required this.accent,
    required this.formattedDate,
  });

  String _safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  @override
  Widget build(BuildContext context) {
    final cycleId = _safeText(item.cycleId, fallback: '');

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(alpha: 0.18),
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
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _safeText(item.messageTitle, fallback: 'Événement'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _safeText(item.messageBody, fallback: 'Aucun détail'),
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
                    _MiniChip(label: formattedDate),
                    if (cycleId.isNotEmpty) _MiniChip(label: cycleId),
                    _MiniChip(label: item.type),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FinancialJournalTile extends StatelessWidget {
  final GroupFinancialEventModel item;
  final IconData icon;
  final Color accent;
  final String formattedDate;
  final String Function(int value) formatAmount;

  const _FinancialJournalTile({
    required this.item,
    required this.icon,
    required this.accent,
    required this.formattedDate,
    required this.formatAmount,
  });

  String _safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  @override
  Widget build(BuildContext context) {
    final reference = _safeText(item.reference, fallback: '');

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(alpha: 0.18),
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
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _safeText(item.label, fallback: 'Mouvement'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description.trim().isEmpty
                      ? '${formatAmount(item.amount)} ${item.currency}'
                      : item.description,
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
                    _MiniChip(label: formattedDate),
                    _MiniChip(
                        label: '${formatAmount(item.amount)} ${item.currency}'),
                    if (reference.isNotEmpty) _MiniChip(label: reference),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.runningBalanceLabel.trim().isEmpty
                      ? 'Solde après : ${formatAmount(item.balanceAfter)} ${item.currency}'
                      : item.runningBalanceLabel,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.62),
                    fontSize: 10.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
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

class _LoadMoreButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onPressed;

  const _LoadMoreButton({
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.10),
          ),
          minimumSize: const Size.fromHeight(44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          loading ? 'Chargement...' : 'Voir plus',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _EmptyJournalView extends StatelessWidget {
  final String title;
  final String subtitle;

  const _EmptyJournalView({
    required this.title,
    required this.subtitle,
  });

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
              Icons.history_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14.4,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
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
