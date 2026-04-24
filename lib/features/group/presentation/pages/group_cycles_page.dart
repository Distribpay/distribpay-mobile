// group_cycles_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/app_loader.dart';
import '../../data/models/group_cycle_model.dart';
import '../../data/models/group_model.dart';
import '../providers/group_contribution_overview_provider.dart';
import '../providers/group_cycles_provider.dart';
import '../providers/group_details_data_provider.dart' as group_data;
import '../providers/group_journal_preview_provider.dart';
import '../widgets/cycle_card.dart';
import 'group_contributions_overview_page.dart';
import 'group_contributions_page.dart';

class GroupCyclesPage extends ConsumerWidget {
  final String token;
  final GroupModel group;

  const GroupCyclesPage({
    super.key,
    required this.token,
    required this.group,
  });

  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);
  static const Color _primary = Color(0xFF4A58FF);
  static const Color _green = Color(0xFF16C47F);
  static const Color _gold = Color(0xFFFFB020);
  static const Color _red = Color(0xFFE53935);
  static const Color _grey = Color(0xFF8E8E93);

  String _safeText(String value, {String fallback = '-'}) {
    final v = value.trim();
    return v.isEmpty ? fallback : v;
  }

  String _safeNullableText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  String _prettyGroupStatus(String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return 'Actif';
      case 'FILLING':
        return 'Remplissage';
      case 'DRAFT':
        return 'Brouillon';
      case 'SUSPENDED':
        return 'Suspendu';
      case 'CLOSED':
        return 'Fermé';
      case 'ARCHIVED':
        return 'Archivé';
      default:
        return status;
    }
  }

  Color _groupStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return _green;
      case 'FILLING':
        return _gold;
      case 'DRAFT':
        return _grey;
      case 'SUSPENDED':
        return _red;
      case 'CLOSED':
      case 'ARCHIVED':
        return _grey;
      default:
        return _primary;
    }
  }

  bool _canShowReleaseButton({
    required GroupCycleModel cycle,
    required String? role,
  }) {
    final normalizedRole = _safeNullableText(role, fallback: '').toUpperCase();
    final canReleaseByRole =
        normalizedRole == 'ADMIN' || normalizedRole == 'SECRETARY';

    if (!canReleaseByRole) return false;

    final status = _safeNullableText(cycle.status, fallback: '').toUpperCase();
    return status == 'READY' || status == 'RELEASING';
  }

  void _invalidateParentGroupViews(WidgetRef ref) {
    ref.invalidate(
      group_data.groupDetailsProvider(
        group_data.GroupDetailsParams(
          token: token,
          groupId: group.groupId,
        ),
      ),
    );

    ref.invalidate(
      groupJournalPreviewProvider(
        GroupJournalPreviewParams(
          token: token,
          group: group,
        ),
      ),
    );
  }

  Future<void> _openContributions(
    BuildContext context,
    WidgetRef ref,
    GroupCycleModel cycle,
  ) async {
    final paid = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => GroupContributionsPage(
          token: token,
          group: group,
          cycle: cycle,
        ),
      ),
    );

    if (paid == true) {
      ref.invalidate(
        groupCyclesProvider(
          GroupCyclesParams(
            token: token,
            groupId: group.groupId,
          ),
        ),
      );

      ref.invalidate(
        groupContributionOverviewProvider(
          GroupContributionOverviewParams(
            token: token,
            groupId: group.groupId,
          ),
        ),
      );

      _invalidateParentGroupViews(ref);
    }
  }

  Future<void> _openContributionsOverview(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupContributionsOverviewPage(
          token: token,
          group: group,
        ),
      ),
    );
  }

  Future<void> _handleVerifyIdentity(BuildContext context) async {
    final navigator = Navigator.of(context);

    if (navigator.canPop()) {
      navigator.pop('open_kyc');
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Rendez-vous dans l’espace de vérification d’identité pour finaliser votre KYC.',
        ),
      ),
    );
  }

  Future<void> _releaseCycle(
    BuildContext context,
    WidgetRef ref,
    GroupCycleModel cycle,
    GroupCyclesNotifier notifier,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: const Color(0xFF131C26),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 54,
                  width: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF16C47F).withValues(alpha: 0.14),
                  ),
                  child: const Icon(
                    Icons.lock_open_rounded,
                    color: Color(0xFF16C47F),
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Débloquer les fonds',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Confirmez-vous le déblocage des fonds du cycle #${cycle.cycleNumber} ? Cette action déclenchera le décaissement vers le bénéficiaire.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.74),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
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
                        child: const Text('Annuler'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16C47F),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size.fromHeight(44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Débloquer',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed != true) return;

    try {
      await notifier.releaseCycle(cycleId: cycle.cycleId);

      ref.invalidate(
        groupCyclesProvider(
          GroupCyclesParams(
            token: token,
            groupId: group.groupId,
          ),
        ),
      );

      ref.invalidate(
        groupContributionOverviewProvider(
          GroupContributionOverviewParams(
            token: token,
            groupId: group.groupId,
          ),
        ),
      );

      _invalidateParentGroupViews(ref);

      await notifier.load();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Les fonds du cycle #${cycle.cycleNumber} ont été débloqués avec succès.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(notifier.cleanError(e)),
        ),
      );
    }
  }

  Future<void> _handleGoBack(BuildContext context) async {
    await Navigator.maybePop(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = GroupCyclesParams(
      token: token,
      groupId: group.groupId,
    );

    final state = ref.watch(groupCyclesProvider(params));
    final notifier = ref.read(groupCyclesProvider(params).notifier);

    final featuredCycle = notifier.featuredCycle();

    final filteredCycles = notifier.filteredCycles().where((cycle) {
      if (featuredCycle == null) return true;
      return cycle.cycleId != featuredCycle.cycleId;
    }).toList();

    final groupName = _safeText(group.name, fallback: 'Groupe');
    final groupStatusRaw = _safeText(group.status, fallback: '');
    final groupStatus = _prettyGroupStatus(groupStatusRaw);
    final groupStatusColor = _groupStatusColor(groupStatusRaw);

    final membersValue = '${group.memberCount} membres';
    final remainingSeats =
        (group.maxMembers - group.memberCount).clamp(0, 999999);

    final isFilling = groupStatusRaw.toUpperCase() == 'FILLING';
    final isDraft = groupStatusRaw.toUpperCase() == 'DRAFT';
    final myRole = _safeNullableText(group.myRole).toUpperCase();
    final isAdmin = myRole == 'ADMIN';

    final hasCycles = state.cycles.isNotEmpty;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Cycles',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final contentWidth =
                  constraints.maxWidth > 430 ? 430.0 : constraints.maxWidth;

              Widget bodyChild;

              if (state.loading) {
                bodyChild = const AppLoader();
              } else if (state.hasKycBlock) {
                bodyChild = RefreshIndicator(
                  onRefresh: notifier.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 22),
                    children: [
                      _KycBlockedCard(
                        onRetry: notifier.load,
                        onBack: () => _handleGoBack(context),
                        onVerifyIdentity: () => _handleVerifyIdentity(context),
                      ),
                    ],
                  ),
                );
              } else if (state.error != null) {
                bodyChild = AppErrorView(
                  message: state.error!,
                  onRetry: notifier.load,
                );
              } else {
                bodyChild = RefreshIndicator(
                  onRefresh: notifier.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 22),
                    children: [
                      if (featuredCycle != null)
                        _CyclesHeroCard(
                          groupName: groupName,
                          cycle: featuredCycle,
                          membersValue: membersValue,
                          formatAmount: _formatAmount,
                        )
                      else
                        _CyclesGroupStatusCard(
                          groupName: groupName,
                          groupStatus: groupStatus,
                          groupStatusColor: groupStatusColor,
                          membersValue: membersValue,
                        ),
                      if (featuredCycle != null) ...[
                        const SizedBox(height: 12),
                        _FeaturedCycleEntryCard(
                          cycle: featuredCycle,
                          onOpen: () => _openContributions(
                            context,
                            ref,
                            featuredCycle,
                          ),
                          showReleaseButton: _canShowReleaseButton(
                            cycle: featuredCycle,
                            role: myRole,
                          ),
                          releasing:
                              notifier.isReleasingCycle(featuredCycle.cycleId),
                          onRelease: _canShowReleaseButton(
                            cycle: featuredCycle,
                            role: myRole,
                          )
                              ? () => _releaseCycle(
                                    context,
                                    ref,
                                    featuredCycle,
                                    notifier,
                                  )
                              : null,
                        ),
                      ],
                      if (isAdmin && !hasCycles) ...[
                        const SizedBox(height: 14),
                        _PlanningEntryCard(
                          hasCycles: false,
                          onOpenContributionOverview: () =>
                              _openContributionsOverview(context),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const _CompactSectionTitle(
                        title: 'Historique des cycles',
                        subtitle:
                            'Filtres, anciens cycles et accès rapide aux détails.',
                      ),
                      const SizedBox(height: 8),
                      if (hasCycles) ...[
                        _StatsRow(
                          openCount: notifier.openCount(),
                          readyCount: notifier.readyCount(),
                          releasedCount: notifier.releasedCount(),
                        ),
                        const SizedBox(height: 12),
                        _CycleFilterBar(
                          currentValue: state.statusFilter,
                          onSelected: notifier.setStatusFilter,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (!hasCycles)
                        _EmptyCyclesBusinessCard(
                          remainingSeats: remainingSeats,
                          isFilling: isFilling,
                          isDraft: isDraft,
                          groupStatus: groupStatus,
                          groupStatusColor: groupStatusColor,
                        )
                      else if (filteredCycles.isEmpty)
                        const _EmptyFilteredCyclesCard()
                      else
                        ...filteredCycles.map(
                          (cycle) {
                            final showReleaseButton = _canShowReleaseButton(
                              cycle: cycle,
                              role: myRole,
                            );

                            final releasing =
                                notifier.isReleasingCycle(cycle.cycleId);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CycleListWrapper(
                                cycle: cycle,
                                onOpen: () => _openContributions(
                                  context,
                                  ref,
                                  cycle,
                                ),
                                showReleaseButton: showReleaseButton,
                                releasing: releasing,
                                onRelease: showReleaseButton
                                    ? () => _releaseCycle(
                                          context,
                                          ref,
                                          cycle,
                                          notifier,
                                        )
                                    : null,
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                );
              }

              return Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: contentWidth,
                  child: bodyChild,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CyclesHeroCard extends StatelessWidget {
  final String groupName;
  final GroupCycleModel cycle;
  final String membersValue;
  final String Function(int value) formatAmount;

  const _CyclesHeroCard({
    required this.groupName,
    required this.cycle,
    required this.membersValue,
    required this.formatAmount,
  });

  String _safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _prettyCycleStatus(String status) {
    switch (status.toUpperCase()) {
      case 'OPEN':
        return 'Actif';
      case 'READY':
        return 'Prêt';
      case 'RELEASING':
        return 'Décaissement';
      case 'RELEASED':
        return 'Décaissé';
      case 'CLOSED':
        return 'Clôturé';
      default:
        return status;
    }
  }

  Color _cycleStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'OPEN':
        return const Color(0xFF16C47F);
      case 'READY':
        return const Color(0xFF16C47F);
      case 'RELEASING':
        return const Color(0xFFFFB020);
      case 'RELEASED':
        return const Color(0xFF8E8E93);
      case 'CLOSED':
        return const Color(0xFF8E8E93);
      default:
        return const Color(0xFF4A58FF);
    }
  }

  int _asInt(num? value) => (value ?? 0).round();

  @override
  Widget build(BuildContext context) {
    final collected = _asInt(cycle.totalCollectedAmount);
    final expected = _asInt(cycle.totalExpectedAmount);
    final progress =
        expected > 0 ? (collected / expected).clamp(0.0, 1.0) : 0.0;
    final percent = (progress * 100).round();

    final rawStatus = _safeText(cycle.status, fallback: 'OPEN');
    final statusLabel = _prettyCycleStatus(rawStatus);
    final statusColor = _cycleStatusColor(rawStatus);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF102042),
            const Color(0xFF284CDB),
            const Color(0xFF6E60FF).withValues(alpha: 0.98),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 22,
            offset: const Offset(0, 10),
            color: const Color(0xFF4A7BFF).withValues(alpha: 0.18),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  groupName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _MiniStatusChip(
                label: statusLabel,
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              SizedBox(
                height: 104,
                width: 104,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      height: 104,
                      width: 104,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 9,
                        backgroundColor: Colors.white24,
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$percent%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'cycle',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 10.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatAmount(collected)} FCFA',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'collectés sur ${formatAmount(expected)} FCFA',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 10.8,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _SoftPill(label: membersValue),
                        _SoftPill(label: 'Cycle ${cycle.cycleNumber}'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeaturedCycleEntryCard extends StatelessWidget {
  final GroupCycleModel cycle;
  final VoidCallback onOpen;
  final bool showReleaseButton;
  final bool releasing;
  final VoidCallback? onRelease;

  const _FeaturedCycleEntryCard({
    required this.cycle,
    required this.onOpen,
    required this.showReleaseButton,
    required this.releasing,
    this.onRelease,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFF4A58FF).withValues(alpha: 0.22),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 18,
            offset: const Offset(0, 8),
            color: const Color(0xFF4A58FF).withValues(alpha: 0.10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text(
              'Cycle en cours mis en avant',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 11.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          CycleCard(
            cycle: cycle,
            onTap: onOpen,
            showReleaseButton: showReleaseButton,
            releasing: releasing,
            onRelease: onRelease,
          ),
        ],
      ),
    );
  }
}

class _CyclesGroupStatusCard extends StatelessWidget {
  final String groupName;
  final String groupStatus;
  final Color groupStatusColor;
  final String membersValue;

  const _CyclesGroupStatusCard({
    required this.groupName,
    required this.groupStatus,
    required this.groupStatusColor,
    required this.membersValue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0xFF131C26),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  groupName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _MiniStatusChip(
                label: groupStatus,
                color: groupStatusColor,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Aucun cycle actif pour le moment.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 12.2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SoftPill(label: membersValue),
              const _SoftPill(label: 'Aucun cycle actif'),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanningEntryCard extends StatelessWidget {
  final bool hasCycles;
  final VoidCallback onOpenContributionOverview;

  const _PlanningEntryCard({
    required this.hasCycles,
    required this.onOpenContributionOverview,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hasCycles
                ? 'Planifier / Configurer'
                : 'Configurer le premier cycle',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14.4,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            hasCycles
                ? 'La planification métier, l’ordre de ramassage et la gestion des cotisations se font dans Gestion des cotisations.'
                : 'Aucun cycle n’est encore lancé. Ouvrez Gestion des cotisations pour définir les dates, l’ordre de passage et le premier bénéficiaire.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontSize: 11.2,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onOpenContributionOverview,
              icon: const Icon(Icons.settings_suggest_rounded, size: 18),
              label: Text(
                hasCycles
                    ? 'Ouvrir Gestion des cotisations'
                    : 'Configurer maintenant',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.6,
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4A58FF),
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SoftPill extends StatelessWidget {
  final String label;

  const _SoftPill({
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.4,
          fontWeight: FontWeight.w600,
          height: 1,
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final int openCount;
  final int readyCount;
  final int releasedCount;

  const _StatsRow({
    required this.openCount,
    required this.readyCount,
    required this.releasedCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            label: 'Ouverts',
            value: '$openCount',
            color: const Color(0xFF4DA3FF),
            icon: Icons.sync_outlined,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatTile(
            label: 'Prêts',
            value: '$readyCount',
            color: const Color(0xFF16C47F),
            icon: Icons.check_circle_outline_rounded,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatTile(
            label: 'Décaissés',
            value: '$releasedCount',
            color: const Color(0xFF8E8E93),
            icon: Icons.account_balance_wallet_outlined,
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 32,
            width: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 17,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 10.0,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CycleFilterBar extends StatelessWidget {
  final String currentValue;
  final ValueChanged<String> onSelected;

  const _CycleFilterBar({
    required this.currentValue,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _FilterChipButton(
            label: 'Tous',
            active: currentValue == 'ALL',
            onTap: () => onSelected('ALL'),
          ),
          _FilterChipButton(
            label: 'Ouverts',
            active: currentValue == 'OPEN',
            onTap: () => onSelected('OPEN'),
          ),
          _FilterChipButton(
            label: 'Prêts',
            active: currentValue == 'READY',
            onTap: () => onSelected('READY'),
          ),
          _FilterChipButton(
            label: 'Décaissement',
            active: currentValue == 'RELEASING',
            onTap: () => onSelected('RELEASING'),
          ),
          _FilterChipButton(
            label: 'Décaissés',
            active: currentValue == 'RELEASED',
            onTap: () => onSelected('RELEASED'),
          ),
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF4A58FF);

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active
                ? activeColor.withValues(alpha: 0.18)
                : const Color(0xFF131C26),
            border: Border.all(
              color: active
                  ? activeColor.withValues(alpha: 0.36)
                  : Colors.white.withValues(alpha: 0.05),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: active
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.72),
                fontSize: 11.0,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniStatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniStatusChip({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: 0.24),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.2,
          fontWeight: FontWeight.w600,
          height: 1.0,
        ),
      ),
    );
  }
}

class _CompactSectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _CompactSectionTitle({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.60),
            fontSize: 10.8,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

class _KycBlockedCard extends StatelessWidget {
  final Future<void> Function() onVerifyIdentity;
  final Future<void> Function() onRetry;
  final Future<void> Function() onBack;

  const _KycBlockedCard({
    required this.onVerifyIdentity,
    required this.onRetry,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFFC94D);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 58,
            width: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.14),
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              color: accent,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Vérification d’identité requise',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Votre compte doit finaliser la vérification KYC pour accéder aux cycles du groupe.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: onVerifyIdentity,
              icon: const Icon(Icons.badge_outlined, size: 18),
              label: const Text(
                'Vérifier mon identité',
                style: TextStyle(
                  fontSize: 12.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4A58FF),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text(
                    'Réessayer',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back_rounded, size: 17),
                  label: const Text(
                    'Retour',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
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

class _EmptyCyclesBusinessCard extends StatelessWidget {
  final int remainingSeats;
  final bool isFilling;
  final bool isDraft;
  final String groupStatus;
  final Color groupStatusColor;

  const _EmptyCyclesBusinessCard({
    required this.remainingSeats,
    required this.isFilling,
    required this.isDraft,
    required this.groupStatus,
    required this.groupStatusColor,
  });

  @override
  Widget build(BuildContext context) {
    final title = isFilling
        ? 'Le groupe est encore en remplissage'
        : isDraft
            ? 'Le groupe n’est pas encore prêt'
            : 'Aucun cycle disponible';

    final subtitle = isFilling
        ? 'Les cycles démarreront dès que tous les membres requis auront rejoint le groupe.'
        : isDraft
            ? 'Le groupe doit être finalisé avant de pouvoir lancer ses cycles.'
            : 'Aucun cycle n’a encore été créé pour ce groupe.';

    final hint = isFilling
        ? 'Places restantes : $remainingSeats'
        : 'Statut actuel : $groupStatus';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 52,
            width: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: groupStatusColor.withValues(alpha: 0.14),
            ),
            child: Icon(
              isFilling
                  ? Icons.group_add_rounded
                  : Icons.hourglass_bottom_rounded,
              color: groupStatusColor,
              size: 24,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.66),
              fontSize: 11.2,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.04),
              ),
            ),
            child: Row(
              children: [
                _MiniStatusChip(
                  label: groupStatus,
                  color: groupStatusColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    hint,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.76),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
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

class _EmptyFilteredCyclesCard extends StatelessWidget {
  const _EmptyFilteredCyclesCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 54,
            width: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.05),
            ),
            child: const Icon(
              Icons.filter_alt_off_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Aucun cycle pour ce filtre',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 14.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Essayez un autre filtre pour afficher d’autres cycles du groupe.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.66),
              fontSize: 11.3,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _CycleListWrapper extends StatelessWidget {
  final GroupCycleModel cycle;
  final VoidCallback onOpen;
  final bool showReleaseButton;
  final bool releasing;
  final VoidCallback? onRelease;

  const _CycleListWrapper({
    required this.cycle,
    required this.onOpen,
    this.showReleaseButton = false,
    this.releasing = false,
    this.onRelease,
  });

  @override
  Widget build(BuildContext context) {
    return CycleCard(
      cycle: cycle,
      onTap: onOpen,
      showReleaseButton: showReleaseButton,
      releasing: releasing,
      onRelease: onRelease,
    );
  }
}
