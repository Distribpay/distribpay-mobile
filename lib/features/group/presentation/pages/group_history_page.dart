import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/shared/widgets/app_error_view.dart';
import 'package:distribpay/shared/widgets/app_loader.dart';

import '../../data/models/group_financial_event_model.dart';
import '../../data/models/group_journal_event_model.dart';
import '../../data/models/group_model.dart';
import '../providers/group_journal_provider.dart';
import '../providers/group_journal_state.dart';

class GroupHistoryPage extends ConsumerStatefulWidget {
  final String token;
  final GroupModel group;

  const GroupHistoryPage({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  ConsumerState<GroupHistoryPage> createState() => _GroupHistoryPageState();
}

class _GroupHistoryPageState extends ConsumerState<GroupHistoryPage> {
  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);

  GroupJournalParams get _params => GroupJournalParams(
        token: widget.token,
        group: widget.group,
      );

  String _dayLabel(DateTime? value) {
    if (value == null) return 'Date inconnue';
    final d = value.day.toString().padLeft(2, '0');
    final m = value.month.toString().padLeft(2, '0');
    final y = value.year.toString();
    return '$d/$m/$y';
  }

  String _timeLabel(DateTime? value) {
    if (value == null) return '--:--';
    final h = value.hour.toString().padLeft(2, '0');
    final min = value.minute.toString().padLeft(2, '0');
    return '$h:$min';
  }

  String _formatAmount(num value) {
    final raw = value.toInt().toString();
    return raw.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]} ',
    );
  }

  String _safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _businessEventLabel(String type) {
    switch (type.trim().toUpperCase()) {
      case 'CONTRIBUTION_PAID':
        return 'Cotisation soldée';
      case 'CONTRIBUTION_PARTIAL':
        return 'Paiement partiel';
      case 'CONTRIBUTION_CONFIRMED':
        return 'Cotisation confirmée';
      case 'CONTRIBUTION_REJECTED':
        return 'Cotisation rejetée';
      case 'CONTRIBUTION_CANCELLED':
        return 'Cotisation annulée';
      case 'CYCLE_FULLY_FUNDED':
        return 'Cycle soldé';
      default:
        return 'Événement groupe';
    }
  }

  String _businessEventCategory(String type) {
    switch (type.trim().toUpperCase()) {
      case 'CONTRIBUTION_PAID':
      case 'CONTRIBUTION_PARTIAL':
      case 'CONTRIBUTION_CONFIRMED':
      case 'CONTRIBUTION_REJECTED':
      case 'CONTRIBUTION_CANCELLED':
        return 'Cotisation';
      case 'CYCLE_FULLY_FUNDED':
        return 'Cycle';
      default:
        return 'Journal';
    }
  }

  String _historyDirectionLabel(String direction) {
    return direction.trim().toUpperCase() == 'IN' ? 'Entrée' : 'Sortie';
  }

  IconData _businessIcon(String type) {
    switch (type.trim().toUpperCase()) {
      case 'CONTRIBUTION_PAID':
      case 'CONTRIBUTION_CONFIRMED':
        return Icons.check_circle_rounded;
      case 'CONTRIBUTION_PARTIAL':
        return Icons.payments_outlined;
      case 'CONTRIBUTION_REJECTED':
        return Icons.cancel_rounded;
      case 'CONTRIBUTION_CANCELLED':
        return Icons.block_rounded;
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
        return const Color(0xFF4A7BFF);
      case 'CONTRIBUTION_REJECTED':
      case 'CONTRIBUTION_CANCELLED':
        return const Color(0xFFE53935);
      default:
        return const Color(0xFF8DB4FF);
    }
  }

  IconData _historyIcon(String direction) {
    return direction.trim().toUpperCase() == 'IN'
        ? Icons.south_west_rounded
        : Icons.north_east_rounded;
  }

  Color _historyAccent(String direction) {
    return direction.trim().toUpperCase() == 'IN'
        ? const Color(0xFF16C47F)
        : const Color(0xFFE53935);
  }

  Map<String, List<GroupJournalEventModel>> _groupBusinessByDay(
    List<GroupJournalEventModel> items,
  ) {
    final out = <String, List<GroupJournalEventModel>>{};

    for (final item in items) {
      final key = _dayLabel(item.eventAt ?? item.createdAt);
      out.putIfAbsent(key, () => <GroupJournalEventModel>[]);
      out[key]!.add(item);
    }

    for (final entry in out.entries) {
      entry.value.sort((a, b) {
        final aTime = (a.eventAt ?? a.createdAt)?.millisecondsSinceEpoch ?? 0;
        final bTime = (b.eventAt ?? b.createdAt)?.millisecondsSinceEpoch ?? 0;
        return bTime.compareTo(aTime);
      });
    }

    return out;
  }

  Map<String, List<GroupFinancialEventModel>> _groupHistoryByDay(
    List<GroupFinancialEventModel> items,
  ) {
    final out = <String, List<GroupFinancialEventModel>>{};

    for (final item in items) {
      final key = _dayLabel(item.eventAt ?? item.createdAt);
      out.putIfAbsent(key, () => <GroupFinancialEventModel>[]);
      out[key]!.add(item);
    }

    for (final entry in out.entries) {
      entry.value.sort((a, b) {
        final aTime = (a.eventAt ?? a.createdAt)?.millisecondsSinceEpoch ?? 0;
        final bTime = (b.eventAt ?? b.createdAt)?.millisecondsSinceEpoch ?? 0;
        return bTime.compareTo(aTime);
      });
    }

    return out;
  }

  Widget _buildHeroHeader(GroupJournalTab activeTab) {
    final isJournal = activeTab == GroupJournalTab.business;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isJournal
              ? const [
                  Color(0xFF14214B),
                  Color(0xFF2745B8),
                  Color(0xFF6A84FF),
                ]
              : const [
                  Color(0xFF113127),
                  Color(0xFF156A52),
                  Color(0xFF1FA97A),
                ],
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 22,
            offset: const Offset(0, 10),
            color:
                (isJournal ? const Color(0xFF4A7BFF) : const Color(0xFF16C47F))
                    .withValues(alpha: 0.16),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 48,
            width: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.15),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.18),
              ),
            ),
            child: Icon(
              isJournal
                  ? Icons.auto_stories_rounded
                  : Icons.account_balance_wallet_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isJournal ? 'Journal partagé' : 'Historique du groupe',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16.2,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  isJournal
                      ? 'Chronologie métier du groupe : cotisations, validations, cycles et événements clés.'
                      : 'Flux simplifié des entrées et sorties du groupe, avec montants et solde après opération.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.84),
                    fontSize: 11.2,
                    height: 1.34,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(
    GroupJournalTab activeTab,
    GroupJournalNotifier notifier,
  ) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 14,
            offset: const Offset(0, 6),
            color: Colors.black.withValues(alpha: 0.12),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _HistoryTabButton(
              label: 'Journal',
              selected: activeTab == GroupJournalTab.business,
              onTap: () => notifier.setTab(GroupJournalTab.business),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _HistoryTabButton(
              label: 'Historique',
              selected: activeTab == GroupJournalTab.financial,
              onTap: () => notifier.setTab(GroupJournalTab.financial),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessTimeline(List<GroupJournalEventModel> items) {
    final grouped = _groupBusinessByDay(items);
    final orderedDays = grouped.keys.toList();

    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: orderedDays.length,
      itemBuilder: (context, index) {
        final day = orderedDays[index];
        final entries = grouped[day] ?? const [];

        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DateHeader(label: day),
              const SizedBox(height: 12),
              ...List.generate(entries.length, (entryIndex) {
                final item = entries[entryIndex];
                final accent = _businessAccent(item.type);
                final cycleId = _safeText(item.cycleId, fallback: '');
                final effectiveTitle = item.messageTitle.trim().isNotEmpty
                    ? item.messageTitle
                    : _businessEventLabel(item.type);
                final effectiveMessage = item.messageBody.trim().isNotEmpty
                    ? item.messageBody
                    : _businessEventLabel(item.type);

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: entryIndex == entries.length - 1 ? 0 : 14,
                  ),
                  child: _BusinessTimelineCard(
                    accent: accent,
                    icon: _businessIcon(item.type),
                    category: _businessEventCategory(item.type),
                    timeLabel: _timeLabel(item.eventAt ?? item.createdAt),
                    title: effectiveTitle,
                    message: effectiveMessage,
                    cycleId: cycleId,
                    showConnector: entryIndex != entries.length - 1,
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistoryTimeline(List<GroupFinancialEventModel> items) {
    final grouped = _groupHistoryByDay(items);
    final orderedDays = grouped.keys.toList();

    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: orderedDays.length,
      itemBuilder: (context, index) {
        final day = orderedDays[index];
        final entries = grouped[day] ?? const [];

        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DateHeader(label: day),
              const SizedBox(height: 12),
              ...List.generate(entries.length, (entryIndex) {
                final item = entries[entryIndex];
                final accent = _historyAccent(item.direction);
                final directionLabel = _historyDirectionLabel(item.direction);
                final amountLabel =
                    '${_formatAmount(item.amount)} ${_safeText(item.currency, fallback: 'XOF')}';
                final actorName = _safeText(
                  (item.actorSnapshot ?? const {})['fullName']?.toString(),
                  fallback: '',
                );
                final beneficiaryName = _safeText(
                  (item.beneficiarySnapshot ?? const {})['fullName']
                      ?.toString(),
                  fallback: '',
                );

                String summary;
                if (actorName.isNotEmpty &&
                    item.direction.toUpperCase() == 'IN') {
                  summary = '$actorName • +$amountLabel';
                } else if (beneficiaryName.isNotEmpty &&
                    item.direction.toUpperCase() == 'OUT') {
                  summary = '$beneficiaryName • -$amountLabel';
                } else {
                  summary = amountLabel;
                }

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: entryIndex == entries.length - 1 ? 0 : 14,
                  ),
                  child: _HistoryTimelineCard(
                    accent: accent,
                    icon: _historyIcon(item.direction),
                    directionLabel: directionLabel,
                    timeLabel: _timeLabel(item.eventAt ?? item.createdAt),
                    title: item.label.trim().isNotEmpty
                        ? item.label
                        : 'Mouvement du groupe',
                    summary: summary,
                    balanceLabel: item.runningBalanceLabel.trim().isNotEmpty
                        ? item.runningBalanceLabel
                        : 'Solde groupe : ${_formatAmount(item.balanceAfter)} ${item.currency}',
                    amountLabel: amountLabel,
                    reference: _safeText(item.reference, fallback: ''),
                    showConnector: entryIndex != entries.length - 1,
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(GroupJournalTab activeTab) {
    final isJournal = activeTab == GroupJournalTab.business;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 62,
            width: 62,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.05),
            ),
            child: Icon(
              isJournal
                  ? Icons.history_rounded
                  : Icons.account_balance_wallet_outlined,
              color: Colors.white.withValues(alpha: 0.76),
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isJournal
                ? 'Aucun événement partagé'
                : 'Aucun mouvement dans l’historique',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14.6,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isJournal
                ? 'Les activités importantes du groupe apparaîtront ici dès qu’un événement sera publié.'
                : 'Les entrées et sorties du groupe apparaîtront ici dès qu’une opération financière sera enregistrée.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontSize: 11.5,
              height: 1.34,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(groupJournalProvider(_params));
    final notifier = ref.read(groupJournalProvider(_params).notifier);

    final activeTab = state.activeTab;
    final isJournal = activeTab == GroupJournalTab.business;

    final hasItems = isJournal
        ? state.businessItems.isNotEmpty
        : state.financialItems.isNotEmpty;

    final hasMore = isJournal ? state.businessHasMore : state.financialHasMore;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: Text(
          isJournal ? 'Journal partagé' : 'Historique',
          style: const TextStyle(
            fontSize: 17.2,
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
        child: SafeArea(
          top: false,
          child: state.loading
              ? const AppLoader()
              : state.error != null
                  ? AppErrorView(
                      message: state.error!,
                      onRetry: () => ref
                          .read(groupJournalProvider(_params).notifier)
                          .load(),
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref
                          .read(groupJournalProvider(_params).notifier)
                          .refresh(),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        children: [
                          _buildHeroHeader(activeTab),
                          const SizedBox(height: 14),
                          _buildTabBar(activeTab, notifier),
                          const SizedBox(height: 16),
                          if (!hasItems)
                            _buildEmptyState(activeTab)
                          else ...[
                            if (isJournal)
                              _buildBusinessTimeline(state.businessItems)
                            else
                              _buildHistoryTimeline(state.financialItems),
                            if (hasMore) ...[
                              const SizedBox(height: 6),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: state.loadingMore
                                      ? null
                                      : () {
                                          if (isJournal) {
                                            notifier.loadMoreBusiness();
                                          } else {
                                            notifier.loadMoreFinancial();
                                          }
                                        },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.10),
                                    ),
                                    minimumSize: const Size.fromHeight(46),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: Text(
                                    state.loadingMore
                                        ? 'Chargement...'
                                        : 'Voir plus',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
        ),
      ),
    );
  }
}

class _HistoryTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _HistoryTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: selected
            ? const LinearGradient(
                colors: [
                  Color(0xFFF8FAFF),
                  Color(0xFFEFF3FF),
                ],
              )
            : null,
        color: selected ? null : Colors.white.withValues(alpha: 0.04),
        boxShadow: selected
            ? [
                BoxShadow(
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 46,
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? const Color(0xFF2C46C5) : Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12.8,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DateHeader extends StatelessWidget {
  final String label;

  const _DateHeader({
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.2,
      ),
    );
  }
}

class _BusinessTimelineCard extends StatelessWidget {
  final Color accent;
  final IconData icon;
  final String category;
  final String timeLabel;
  final String title;
  final String message;
  final String cycleId;
  final bool showConnector;

  const _BusinessTimelineCard({
    required this.accent,
    required this.icon,
    required this.category,
    required this.timeLabel,
    required this.title,
    required this.message,
    required this.cycleId,
    required this.showConnector,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 46,
            child: Column(
              children: [
                Container(
                  height: 42,
                  width: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.16),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                        color: accent.withValues(alpha: 0.14),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    color: accent,
                    size: 20,
                  ),
                ),
                if (showConnector)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(top: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            accent.withValues(alpha: 0.22),
                            Colors.white.withValues(alpha: 0.03),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
              decoration: BoxDecoration(
                color: const Color(0xFF131C26),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: accent.withValues(alpha: 0.14),
                ),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                    color: Colors.black.withValues(alpha: 0.12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          category,
                          style: TextStyle(
                            color: accent,
                            fontSize: 10.8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        timeLabel,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.58),
                          fontSize: 10.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.1,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    message,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.74),
                      fontSize: 11.8,
                      height: 1.34,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (cycleId.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        cycleId,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.84),
                          fontSize: 10.6,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTimelineCard extends StatelessWidget {
  final Color accent;
  final IconData icon;
  final String directionLabel;
  final String timeLabel;
  final String title;
  final String summary;
  final String balanceLabel;
  final String amountLabel;
  final String reference;
  final bool showConnector;

  const _HistoryTimelineCard({
    required this.accent,
    required this.icon,
    required this.directionLabel,
    required this.timeLabel,
    required this.title,
    required this.summary,
    required this.balanceLabel,
    required this.amountLabel,
    required this.reference,
    required this.showConnector,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 46,
            child: Column(
              children: [
                Container(
                  height: 42,
                  width: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.16),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                        color: accent.withValues(alpha: 0.14),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    color: accent,
                    size: 20,
                  ),
                ),
                if (showConnector)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(top: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            accent.withValues(alpha: 0.22),
                            Colors.white.withValues(alpha: 0.03),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
              decoration: BoxDecoration(
                color: const Color(0xFF131C26),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: accent.withValues(alpha: 0.14),
                ),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                    color: Colors.black.withValues(alpha: 0.12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          directionLabel,
                          style: TextStyle(
                            color: accent,
                            fontSize: 10.8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        timeLabel,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.58),
                          fontSize: 10.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.1,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    summary,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 11.8,
                      height: 1.34,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _MetaPill(
                        label: amountLabel,
                        background: accent.withValues(alpha: 0.12),
                        color: accent,
                      ),
                      if (reference.isNotEmpty)
                        _MetaPill(
                          label: reference,
                          background: Colors.white.withValues(alpha: 0.06),
                          color: Colors.white,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    balanceLabel,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.68),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final Color background;
  final Color color;

  const _MetaPill({
    required this.label,
    required this.background,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.8,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}
