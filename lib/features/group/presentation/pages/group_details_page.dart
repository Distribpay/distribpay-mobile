import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/group_model.dart';
import '../../data/models/group_journal_event_model.dart';
import '../providers/group_details_data_provider.dart' as group_data;
import '../providers/group_journal_preview_provider.dart';
import 'group_contributions_overview_page.dart';
import 'group_cycles_page.dart';
import 'group_history_page.dart';
import 'group_members_page.dart';
import 'group_settings_page.dart';

class GroupDetailsPage extends ConsumerStatefulWidget {
  final String token;
  final GroupModel group;

  const GroupDetailsPage({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  ConsumerState<GroupDetailsPage> createState() => _GroupDetailsPageState();
}

class _GroupDetailsPageState extends ConsumerState<GroupDetailsPage>
    with WidgetsBindingObserver {
  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);

  late GroupModel _group;
  bool _isRefreshingData = false;

  group_data.GroupDetailsParams get _detailsParams =>
      group_data.GroupDetailsParams(
        token: widget.token,
        groupId: _group.groupId,
      );

  @override
  void initState() {
    super.initState();
    _group = widget.group;
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _refreshGroupDetails();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;

    // Désactivé pour éviter les refresh agressifs au moindre retour app.
  }

  Future<void> _refreshGroupDetails() async {
    if (_isRefreshingData) return;
    _isRefreshingData = true;

    try {
      final previousPreviewParams = GroupJournalPreviewParams(
        token: widget.token,
        group: _group,
      );

      ref.invalidate(group_data.groupDetailsProvider(_detailsParams));
      ref.invalidate(groupJournalPreviewProvider(previousPreviewParams));

      final GroupModel freshGroup = await ref.refresh(
        group_data.groupDetailsProvider(_detailsParams).future,
      );

      final freshPreviewParams = GroupJournalPreviewParams(
        token: widget.token,
        group: freshGroup,
      );

      if (!mounted) return;

      setState(() {
        _group = freshGroup;
      });

      ref.invalidate(groupJournalPreviewProvider(freshPreviewParams));
    } finally {
      _isRefreshingData = false;
    }
  }

  String _safeText(String value, {String fallback = '-'}) {
    final v = value.trim();
    return v.isEmpty ? fallback : v;
  }

  String _safeNullableText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _prettyType(String value) {
    switch (value.trim().toUpperCase()) {
      case 'TONTINE':
        return 'Tontine';
      case 'COLLECTIVE':
        return 'Collectif';
      default:
        return value;
    }
  }

  String _prettyStatus(String value) {
    switch (value.trim().toUpperCase()) {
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
        return value;
    }
  }

  Color _statusColor(String value) {
    switch (value.trim().toUpperCase()) {
      case 'ACTIVE':
        return const Color(0xFF16C47F);
      case 'FILLING':
        return const Color(0xFFFFB020);
      case 'DRAFT':
        return const Color(0xFF9E9E9E);
      case 'SUSPENDED':
        return const Color(0xFFE53935);
      case 'CLOSED':
      case 'ARCHIVED':
        return const Color(0xFF7A7A7A);
      default:
        return const Color(0xFF7C5CFF);
    }
  }

  String _formatAmount(num value) {
    final raw = value.toInt().toString();
    return raw.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]} ',
    );
  }

  Future<void> _openCycles(BuildContext context, GroupModel group) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupCyclesPage(
          token: widget.token,
          group: group,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true || result is GroupModel) {
      await _refreshGroupDetails();
    }
  }

  Future<void> _openMembers(BuildContext context, GroupModel group) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupMembersPage(
          token: widget.token,
          group: group,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true || result is GroupModel) {
      await _refreshGroupDetails();
    }
  }

  Future<void> _openContributions(
    BuildContext context,
    GroupModel group,
  ) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupContributionsOverviewPage(
          token: widget.token,
          group: group,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true || result is GroupModel) {
      await _refreshGroupDetails();
    }
  }

  Future<void> _openHistory(BuildContext context, GroupModel group) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupHistoryPage(
          token: widget.token,
          group: group,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true || result is GroupModel) {
      await _refreshGroupDetails();
    }
  }

  void _openRules(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Le règlement du groupe et les conditions DistribPay seront branchés ensuite.',
        ),
      ),
    );
  }

  Future<void> _openGroupSettings(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupSettingsPage(
          token: widget.token,
          group: _group,
        ),
      ),
    );

    if (!mounted) return;

    await _refreshGroupDetails();
  }

  @override
  Widget build(BuildContext context) {
    final groupDetailsAsync = ref.watch(
      group_data.groupDetailsProvider(_detailsParams),
    );

    final displayedGroup = groupDetailsAsync.asData?.value ?? _group;

    final groupName = _safeText(displayedGroup.name, fallback: 'Groupe');
    final description = _safeNullableText(
      displayedGroup.description,
      fallback: 'Espace commun du groupe.',
    );

    final rawStatus = _safeNullableText(displayedGroup.status);
    final rawRole = _safeNullableText(displayedGroup.myRole);
    final rawType = _safeNullableText(displayedGroup.type);

    final status = _prettyStatus(rawStatus);
    final type = _prettyType(rawType);
    final statusColor = _statusColor(rawStatus);

    final membersCount = displayedGroup.memberCount;
    final maxMembers = displayedGroup.maxMembers;
    final membersValue = '$membersCount/$maxMembers';

    final remainingSeats = (maxMembers - membersCount).clamp(0, 999999);

    final memberProgress =
        maxMembers > 0 ? (membersCount / maxMembers).clamp(0.0, 1.0) : 0.0;
    final memberProgressPercent = (memberProgress * 100).round();

    final cycleExpected = displayedGroup.currentCycleExpectedAmount;
    final cycleCollected = displayedGroup.currentCycleCollectedAmount;

    final cycleProgress = cycleExpected > 0
        ? (cycleCollected / cycleExpected).clamp(0.0, 1.0)
        : 0.0;
    final cycleProgressPercent = (cycleProgress * 100).round();

    final contributionAmount = _formatAmount(displayedGroup.contributionAmount);
    final totalBalance = _formatAmount(displayedGroup.totalBalance);
    final collectedCycle =
        _formatAmount(displayedGroup.currentCycleCollectedAmount);

    final isFilling = rawStatus.toUpperCase() == 'FILLING';
    final isDraft = rawStatus.toUpperCase() == 'DRAFT';
    final showSetupCard = isFilling || isDraft;
    final canOpenSettings = rawRole.toUpperCase() == 'ADMIN' ||
        rawRole.toUpperCase() == 'SECRETARY' ||
        rawRole.toUpperCase() == 'SUB_SECRETARY' ||
        rawRole.toUpperCase() == 'MEMBER';

    return Scaffold(
      backgroundColor: _bg,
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final contentWidth =
                  constraints.maxWidth > 430 ? 430.0 : constraints.maxWidth;

              return Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: contentWidth,
                  child: RefreshIndicator(
                    onRefresh: _refreshGroupDetails,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                      children: [
                        _TopHeader(
                          onBack: () => Navigator.of(context).maybePop(),
                          showSettings: canOpenSettings,
                          onSettings: () => _openGroupSettings(context),
                        ),
                        const SizedBox(height: 14),
                        _HeroOverviewCard(
                          title: groupName,
                          subtitle: description,
                          balanceValue: '$totalBalance FCFA',
                          status: status,
                          statusColor: statusColor,
                          onMembersTap: () =>
                              _openMembers(context, displayedGroup),
                          onCyclesTap: () =>
                              _openCycles(context, displayedGroup),
                          onContributionsTap: () =>
                              _openContributions(context, displayedGroup),
                        ),
                        if (showSetupCard) ...[
                          const SizedBox(height: 14),
                          _SetupStateCard(
                            title: isDraft
                                ? 'Groupe en brouillon'
                                : 'Groupe en remplissage',
                            subtitle: isDraft
                                ? 'Finalisez les paramètres avant le lancement.'
                                : 'Le cycle démarre dès que le nombre requis de membres est atteint.',
                            badgeLabel: status,
                            badgeColor: statusColor,
                            progressPercent: memberProgressPercent,
                            remainingSeats: remainingSeats,
                            onTapMembers: () =>
                                _openMembers(context, displayedGroup),
                            onTapCycles: () =>
                                _openCycles(context, displayedGroup),
                          ),
                        ],
                        const SizedBox(height: 14),
                        _FinancialSnapshotCard(
                          contributionValue: '$contributionAmount FCFA',
                          cycleCollectedValue: '$collectedCycle FCFA',
                          progressPercent: cycleProgressPercent,
                          membersValue: membersValue,
                        ),
                        const SizedBox(height: 14),
                        _GroupJournalPreviewSection(
                          token: widget.token,
                          group: displayedGroup,
                          onTapHistory: () =>
                              _openHistory(context, displayedGroup),
                        ),
                        const SizedBox(height: 14),
                        _RulesShortcutCard(
                          groupType: type,
                          onTap: () => _openRules(context),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TopHeader extends StatelessWidget {
  final VoidCallback onBack;
  final bool showSettings;
  final VoidCallback onSettings;

  const _TopHeader({
    required this.onBack,
    required this.showSettings,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _HeaderIconButton(
          icon: Icons.arrow_back_rounded,
          onTap: onBack,
        ),
        const Spacer(),
        if (showSettings)
          _HeaderIconButton(
            icon: Icons.settings_rounded,
            onTap: onSettings,
          ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.06),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        splashColor: Colors.white.withValues(alpha: 0.08),
        highlightColor: Colors.white.withValues(alpha: 0.03),
        child: SizedBox(
          height: 42,
          width: 42,
          child: Icon(
            icon,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }
}

class _HeroOverviewCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String balanceValue;
  final String status;
  final Color statusColor;
  final VoidCallback onMembersTap;
  final VoidCallback onCyclesTap;
  final VoidCallback onContributionsTap;

  const _HeroOverviewCard({
    required this.title,
    required this.subtitle,
    required this.balanceValue,
    required this.status,
    required this.statusColor,
    required this.onMembersTap,
    required this.onCyclesTap,
    required this.onContributionsTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF14214B),
            Color(0xFF2745B8),
            Color(0xFF6A84FF),
          ],
        ),
        boxShadow: const [
          BoxShadow(
            blurRadius: 18,
            offset: Offset(0, 8),
            color: Color(0x22000000),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 56,
            width: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.18),
              ),
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.80),
              fontSize: 11.2,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            balanceValue,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Solde du groupe',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.70),
              fontSize: 10.6,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 9),
          _StatusPill(
            label: status,
            color: statusColor,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HeroActionButton(
                  icon: Icons.groups_2_outlined,
                  label: 'Membres',
                  onTap: onMembersTap,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroActionButton(
                  icon: Icons.autorenew_rounded,
                  label: 'Cycles',
                  onTap: onCyclesTap,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroActionButton(
                  icon: Icons.payments_outlined,
                  label: 'Cotiser',
                  onTap: onContributionsTap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HeroActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: Colors.white.withValues(alpha: 0.08),
        highlightColor: Colors.white.withValues(alpha: 0.03),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: Colors.white,
                size: 16,
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SetupStateCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badgeLabel;
  final Color badgeColor;
  final int progressPercent;
  final int remainingSeats;
  final VoidCallback onTapMembers;
  final VoidCallback onTapCycles;

  const _SetupStateCard({
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.badgeColor,
    required this.progressPercent,
    required this.remainingSeats,
    required this.onTapMembers,
    required this.onTapCycles,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: badgeColor.withValues(alpha: 0.24),
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 42,
                width: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: badgeColor.withValues(alpha: 0.14),
                ),
                child: Icon(
                  Icons.hourglass_bottom_rounded,
                  color: badgeColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.3,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.68),
                        fontSize: 10.9,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusPill(
                label: badgeLabel,
                color: badgeColor,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SoftMetricBox(
                  label: 'Progression',
                  value: '$progressPercent %',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SoftMetricBox(
                  label: 'Places restantes',
                  value: '$remainingSeats',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onTapMembers,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text(
                    'Gérer les membres',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: onTapCycles,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: badgeColor,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text(
                    'Voir les cycles',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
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

class _SoftMetricBox extends StatelessWidget {
  final String label;
  final String value;

  const _SoftMetricBox({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 10.1,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _FinancialSnapshotCard extends StatelessWidget {
  final String contributionValue;
  final String cycleCollectedValue;
  final int progressPercent;
  final String membersValue;

  const _FinancialSnapshotCard({
    required this.contributionValue,
    required this.cycleCollectedValue,
    required this.progressPercent,
    required this.membersValue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _FinancialTile(
                  label: 'Cotisation',
                  value: contributionValue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FinancialTile(
                  label: 'Membres',
                  value: membersValue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _FinancialTile(
                  label: 'Collecté cycle',
                  value: cycleCollectedValue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FinancialTile(
                  label: 'Avancement',
                  value: '$progressPercent%',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FinancialTile extends StatelessWidget {
  final String label;
  final String value;

  const _FinancialTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.56),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.8,
              fontWeight: FontWeight.w700,
              height: 1.18,
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupJournalPreviewSection extends ConsumerWidget {
  final String token;
  final GroupModel group;
  final VoidCallback onTapHistory;

  const _GroupJournalPreviewSection({
    required this.token,
    required this.group,
    required this.onTapHistory,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(
      groupJournalPreviewProvider(
        GroupJournalPreviewParams(
          token: token,
          group: group,
        ),
      ),
    );

    return state.when(
      loading: () => const _JournalPreviewCardSkeleton(),
      error: (_, __) => _JournalPreviewCard(
        items: const [],
        onTapHistory: onTapHistory,
      ),
      data: (items) => _JournalPreviewCard(
        items: items,
        onTapHistory: onTapHistory,
      ),
    );
  }
}

class _JournalPreviewCard extends StatelessWidget {
  final List<GroupJournalEventModel> items;
  final VoidCallback onTapHistory;

  const _JournalPreviewCard({
    required this.items,
    required this.onTapHistory,
  });

  String _labelForType(String type) {
    switch (type.trim().toUpperCase()) {
      case 'CYCLE_CREATED':
        return 'Cycle créé';
      case 'CYCLE_FULLY_FUNDED':
        return 'Cycle soldé';
      case 'CYCLE_RELEASED':
        return 'Décaissement effectué';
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
      default:
        return 'Événement groupe';
    }
  }

  IconData _iconForType(String type) {
    switch (type.trim().toUpperCase()) {
      case 'CYCLE_CREATED':
        return Icons.autorenew_rounded;
      case 'CYCLE_FULLY_FUNDED':
        return Icons.event_available_rounded;
      case 'CYCLE_RELEASED':
        return Icons.outbound_rounded;
      case 'CONTRIBUTION_PAID':
      case 'CONTRIBUTION_CONFIRMED':
        return Icons.check_circle_rounded;
      case 'CONTRIBUTION_PARTIAL':
        return Icons.payments_outlined;
      case 'CONTRIBUTION_REJECTED':
        return Icons.cancel_rounded;
      case 'CONTRIBUTION_CANCELLED':
        return Icons.block_rounded;
      default:
        return Icons.history_rounded;
    }
  }

  Color _colorForType(String type) {
    switch (type.trim().toUpperCase()) {
      case 'CYCLE_CREATED':
        return const Color(0xFF4A7BFF);
      case 'CYCLE_FULLY_FUNDED':
      case 'CONTRIBUTION_PAID':
      case 'CONTRIBUTION_CONFIRMED':
        return const Color(0xFF16C47F);
      case 'CYCLE_RELEASED':
        return const Color(0xFF7C5CFF);
      case 'CONTRIBUTION_PARTIAL':
        return const Color(0xFF4A7BFF);
      case 'CONTRIBUTION_REJECTED':
      case 'CONTRIBUTION_CANCELLED':
        return const Color(0xFFE53935);
      default:
        return const Color(0xFF6B8BFF);
    }
  }

  String _timeLabel(DateTime? value) {
    if (value == null) return '--:--';
    final h = value.hour.toString().padLeft(2, '0');
    final m = value.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final previewItems = items.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 18,
            offset: const Offset(0, 10),
            color: Colors.black.withValues(alpha: 0.16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 42,
                width: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF4A7BFF).withValues(alpha: 0.24),
                      const Color(0xFF6B5BFF).withValues(alpha: 0.18),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Journal partagé',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Aperçu des derniers événements métiers visibles par les membres.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontSize: 11.2,
              height: 1.34,
            ),
          ),
          const SizedBox(height: 14),
          if (previewItems.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Aucun événement récent pour le moment.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.70),
                  fontSize: 11.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            ...List.generate(previewItems.length, (index) {
              final item = previewItems[index];
              final color = _colorForType(item.type);
              final title = item.messageTitle.trim().isNotEmpty
                  ? item.messageTitle
                  : _labelForType(item.type);
              final body = item.messageBody.trim().isNotEmpty
                  ? item.messageBody
                  : _labelForType(item.type);

              return Container(
                margin: EdgeInsets.only(
                  bottom: index == previewItems.length - 1 ? 0 : 10,
                ),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF182230),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: color.withValues(alpha: 0.10),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 38,
                      width: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withValues(alpha: 0.14),
                      ),
                      child: Icon(
                        _iconForType(item.type),
                        size: 18,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.70),
                              fontSize: 11.1,
                              fontWeight: FontWeight.w500,
                              height: 1.28,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _timeLabel(item.eventAt ?? item.createdAt),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.48),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF3E63FF), Color(0xFF2545E8)],
                ),
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                    color: const Color(0xFF3E63FF).withValues(alpha: 0.20),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: onTapHistory,
                icon: const Icon(Icons.menu_book_rounded, size: 18),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                label: const Text(
                  'Voir le journal complet',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.4,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JournalPreviewCardSkeleton extends StatelessWidget {
  const _JournalPreviewCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 18,
            width: 150,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 12,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 14),
          ...List.generate(
            3,
            (_) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF182230),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    height: 38,
                    width: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          height: 12,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 11,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ],
      ),
    );
  }
}

class _RulesShortcutCard extends StatelessWidget {
  final String groupType;
  final VoidCallback onTap;

  const _RulesShortcutCard({
    required this.groupType,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        splashColor: const Color(0xFFFFB020).withValues(alpha: 0.08),
        highlightColor: Colors.white.withValues(alpha: 0.02),
        child: Ink(
          decoration: BoxDecoration(
            color: const Color(0xFF131C26),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  height: 40,
                  width: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: const Color(0xFFFFB020).withValues(alpha: 0.14),
                  ),
                  child: const Icon(
                    Icons.gavel_rounded,
                    color: Color(0xFFFFB020),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Règlement & conditions',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Règles du groupe $groupType et conditions générales DistribPay.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.68),
                          fontSize: 10.9,
                          fontWeight: FontWeight.w500,
                          height: 1.28,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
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
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}
