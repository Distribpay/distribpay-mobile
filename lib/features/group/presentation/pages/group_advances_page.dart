import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/features/profile/kyc/kyc_start_screen.dart';

import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/app_loader.dart';
import '../../data/models/group_model.dart';
import '../providers/group_advances_provider.dart';
import '../widgets/advance_card.dart';

class GroupAdvancesPage extends ConsumerStatefulWidget {
  final String token;
  final GroupModel group;

  const GroupAdvancesPage({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  ConsumerState<GroupAdvancesPage> createState() => _GroupAdvancesPageState();
}

class _GroupAdvancesPageState extends ConsumerState<GroupAdvancesPage> {
  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);

  static const Color _gold = Color(0xFFFFC94D);
  static const Color _green = Color(0xFF62E6A7);
  static const Color _red = Color(0xFFFF8D8D);
  static const Color _cyan = Color(0xFF67D4FF);

  GroupAdvancesParams get _params => GroupAdvancesParams(
        token: widget.token,
        group: widget.group,
      );

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(groupAdvancesProvider(_params).notifier).load(),
    );
  }

  String _safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  Color _statusColor(String value) {
    switch (value.trim().toUpperCase()) {
      case 'PENDING':
        return _gold;
      case 'APPROVED':
        return _cyan;
      case 'RELEASING':
        return const Color(0xFFB792FF);
      case 'RELEASED':
        return _green;
      case 'REJECTED':
      case 'CANCELLED':
      case 'EXPIRED':
        return _red;
      default:
        return Colors.white70;
    }
  }

  String _statusLabel(String value) {
    switch (value.trim().toUpperCase()) {
      case 'PENDING':
        return 'En attente';
      case 'APPROVED':
        return 'Approuvée';
      case 'RELEASING':
        return 'Libération';
      case 'RELEASED':
        return 'Libérée';
      case 'REJECTED':
        return 'Rejetée';
      case 'CANCELLED':
        return 'Annulée';
      case 'EXPIRED':
        return 'Expirée';
      default:
        return value.isEmpty ? '—' : value;
    }
  }

  String _requestTypeLabel(String value) {
    switch (value.trim().toUpperCase()) {
      case 'GROUP_WITHDRAWAL':
        return 'Retrait groupe';
      case 'TONTINE_PAYOUT':
        return 'Paiement tontine';
      case 'SPECIAL_ADVANCE':
        return 'Avance spéciale';
      default:
        return value.isEmpty ? '—' : value;
    }
  }

  String _releaseMethodLabel(String value) {
    switch (value.trim().toUpperCase()) {
      case 'DP_ACCOUNT':
        return 'Compte DistribPay';
      case 'MOBILE_MONEY':
        return 'Mobile Money';
      case 'CASH':
        return 'Cash';
      default:
        return value.isEmpty ? '—' : value;
    }
  }

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  Future<void> _openKycFlow() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const KycStartScreen(),
      ),
    );

    if (!mounted) return;
    await ref.read(groupAdvancesProvider(_params).notifier).load();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(groupAdvancesProvider(_params));
    final notifier = ref.read(groupAdvancesProvider(_params).notifier);
    final filteredAdvances = notifier.filteredAdvances;

    final groupName = _safeText(widget.group.name, fallback: 'Groupe');

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Avances · $groupName',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 19,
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
                  ? state.error == '__KYC_REQUIRED__'
                      ? _KycLockedView(
                          onOpenKyc: _openKycFlow,
                          onBack: () => Navigator.of(context).maybePop(),
                        )
                      : AppErrorView(
                          message: state.error!,
                          onRetry: () => ref
                              .read(groupAdvancesProvider(_params).notifier)
                              .load(),
                        )
                  : RefreshIndicator(
                      onRefresh: () => ref
                          .read(groupAdvancesProvider(_params).notifier)
                          .load(),
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                              child: _HeroAdvanceHeader(
                                groupName: groupName,
                                totalCount: state.advances.length,
                                pendingCount: notifier.pendingCount,
                                releasedCount: notifier.releasedCount,
                                totalRequestedAmount:
                                    notifier.totalRequestedAmount,
                                totalReleasedAmount:
                                    notifier.totalReleasedAmount,
                              ),
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                              child: _InfoStrip(
                                avgRequiredSignatures:
                                    notifier.avgRequiredSignatures,
                                approvedCount: notifier.approvedCount,
                              ),
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                              child: _FilterBar(
                                currentValue: state.statusFilter,
                                onSelected: (value) {
                                  ref
                                      .read(groupAdvancesProvider(_params)
                                          .notifier)
                                      .setStatusFilter(value);
                                },
                              ),
                            ),
                          ),
                          if (filteredAdvances.isEmpty)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(14, 14, 14, 24),
                                child: _EmptyAdvancesState(
                                  hasData: state.advances.isNotEmpty,
                                  currentFilter: state.statusFilter,
                                ),
                              ),
                            )
                          else ...[
                            SliverToBoxAdapter(
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(14, 14, 14, 0),
                                child: const _SectionTitle(
                                  title: 'Historique des avances',
                                  subtitle:
                                      'Suivez les retraits, validations et libérations du groupe.',
                                ),
                              ),
                            ),
                            SliverPadding(
                              padding:
                                  const EdgeInsets.fromLTRB(14, 12, 14, 22),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final advance = filteredAdvances[index];
                                    final status = notifier.statusOf(advance);
                                    final amount = notifier.amountOf(advance);
                                    final required =
                                        notifier.requiredSignaturesOf(advance);
                                    final approved =
                                        notifier.approvedSignaturesOf(advance);
                                    final requestType = _requestTypeLabel(
                                      notifier.requestTypeOf(advance),
                                    );
                                    final releaseMethod = _releaseMethodLabel(
                                      notifier.releaseMethodOf(advance),
                                    );

                                    return Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: Column(
                                        children: [
                                          _AdvanceMetaPreview(
                                            statusLabel: _statusLabel(status),
                                            statusColor: _statusColor(status),
                                            requestType: requestType,
                                            releaseMethod: releaseMethod,
                                            amountLabel:
                                                '${_formatAmount(amount)} FCFA',
                                            approvedCount: approved,
                                            requiredCount: required,
                                          ),
                                          const SizedBox(height: 8),
                                          AdvanceCard(
                                            advance: advance,
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  childCount: filteredAdvances.length,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
        ),
      ),
    );
  }
}

class _HeroAdvanceHeader extends StatelessWidget {
  final String groupName;
  final int totalCount;
  final int pendingCount;
  final int releasedCount;
  final int totalRequestedAmount;
  final int totalReleasedAmount;

  const _HeroAdvanceHeader({
    required this.groupName,
    required this.totalCount,
    required this.pendingCount,
    required this.releasedCount,
    required this.totalRequestedAmount,
    required this.totalReleasedAmount,
  });

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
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
            color: const Color(0xFF4A7BFF).withValues(alpha: 0.22),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      groupName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18.2,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Retraits sécurisés, validations OTP et suivi des libérations.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontSize: 11.8,
                        height: 1.32,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HeroStatMini(
                  label: 'Demandes',
                  value: '$totalCount',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroStatMini(
                  label: 'En attente',
                  value: '$pendingCount',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroStatMini(
                  label: 'Libérées',
                  value: '$releasedCount',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: Colors.white.withValues(alpha: 0.11),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _HeroAmountBlock(
                    label: 'Montant demandé',
                    value: '${_formatAmount(totalRequestedAmount)} FCFA',
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
                Expanded(
                  child: _HeroAmountBlock(
                    label: 'Montant libéré',
                    value: '${_formatAmount(totalReleasedAmount)} FCFA',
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

class _HeroStatMini extends StatelessWidget {
  final String label;
  final String value;

  const _HeroStatMini({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 10.6,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroAmountBlock extends StatelessWidget {
  final String label;
  final String value;

  const _HeroAmountBlock({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.74),
              fontSize: 10.8,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.4,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoStrip extends StatelessWidget {
  final int avgRequiredSignatures;
  final int approvedCount;

  const _InfoStrip({
    required this.avgRequiredSignatures,
    required this.approvedCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF111C2C),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _InfoMiniTile(
              icon: Icons.verified_user_outlined,
              label: 'Quorum moyen',
              value: avgRequiredSignatures <= 0
                  ? '—'
                  : '$avgRequiredSignatures signature(s)',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _InfoMiniTile(
              icon: Icons.check_circle_outline_rounded,
              label: 'Validations',
              value: '$approvedCount approuvée(s)',
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoMiniTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoMiniTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 38,
          width: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.05),
          ),
          child: Icon(
            icon,
            color: Colors.white.withValues(alpha: 0.86),
            size: 19,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.60),
                  fontSize: 10.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterBar extends StatelessWidget {
  final String currentValue;
  final ValueChanged<String> onSelected;

  const _FilterBar({
    required this.currentValue,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _FilterChipButton(
          label: 'Toutes',
          active: currentValue == 'ALL',
          onTap: () => onSelected('ALL'),
        ),
        _FilterChipButton(
          label: 'En attente',
          active: currentValue == 'PENDING',
          onTap: () => onSelected('PENDING'),
        ),
        _FilterChipButton(
          label: 'Approuvées',
          active: currentValue == 'APPROVED',
          onTap: () => onSelected('APPROVED'),
        ),
        _FilterChipButton(
          label: 'Libérées',
          active: currentValue == 'RELEASED',
          onTap: () => onSelected('RELEASED'),
        ),
        _FilterChipButton(
          label: 'Rejetées',
          active: currentValue == 'REJECTED',
          onTap: () => onSelected('REJECTED'),
        ),
      ],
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
    const activeColor = Color(0xFF4A7BFF);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active
                ? activeColor.withValues(alpha: 0.16)
                : const Color(0xFF111C2C),
            border: Border.all(
              color: active
                  ? activeColor.withValues(alpha: 0.34)
                  : Colors.white.withValues(alpha: 0.05),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: active
                    ? const Color(0xFFDCE7FF)
                    : Colors.white.withValues(alpha: 0.70),
                fontSize: 11.1,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({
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
            fontSize: 18,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.66),
            fontSize: 12,
            height: 1.32,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _AdvanceMetaPreview extends StatelessWidget {
  final String statusLabel;
  final Color statusColor;
  final String requestType;
  final String releaseMethod;
  final String amountLabel;
  final int approvedCount;
  final int requiredCount;

  const _AdvanceMetaPreview({
    required this.statusLabel,
    required this.statusColor,
    required this.requestType,
    required this.releaseMethod,
    required this.amountLabel,
    required this.approvedCount,
    required this.requiredCount,
  });

  @override
  Widget build(BuildContext context) {
    final progressText = requiredCount > 0
        ? '$approvedCount/$requiredCount validations'
        : '$approvedCount validation(s)';

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF111C2C),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        children: [
          _MetaPill(
            text: statusLabel,
            color: statusColor,
          ),
          _MetaPill(
            text: requestType,
            color: const Color(0xFF7AB8FF),
          ),
          _MetaPill(
            text: releaseMethod,
            color: const Color(0xFFB49CFF),
          ),
          _MetaPill(
            text: amountLabel,
            color: const Color(0xFF62E6A7),
          ),
          _MetaPill(
            text: progressText,
            color: const Color(0xFFFFC94D),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String text;
  final Color color;

  const _MetaPill({
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: color.withValues(alpha: 0.12),
        border: Border.all(
          color: color.withValues(alpha: 0.22),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 9.8,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}

class _EmptyAdvancesState extends StatelessWidget {
  final bool hasData;
  final String currentFilter;

  const _EmptyAdvancesState({
    required this.hasData,
    required this.currentFilter,
  });

  String get _title {
    if (hasData && currentFilter != 'ALL') {
      return 'Aucune avance pour ce filtre';
    }
    return 'Aucune avance trouvée';
  }

  String get _subtitle {
    if (hasData && currentFilter != 'ALL') {
      return 'Essayez un autre filtre pour afficher d’autres demandes du groupe.';
    }

    return 'Les demandes de retrait du groupe apparaîtront ici avec leur statut, leur mode de libération et les validations nécessaires.';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
      decoration: BoxDecoration(
        color: const Color(0xFF111C2C),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 16,
            offset: const Offset(0, 8),
            color: Colors.black.withValues(alpha: 0.14),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 64,
            width: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF4A7BFF).withValues(alpha: 0.24),
                  const Color(0xFF6F5BFF).withValues(alpha: 0.18),
                ],
              ),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: Colors.white,
              size: 29,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16.4,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.70),
              fontSize: 12,
              height: 1.36,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
            child: const Column(
              children: [
                _EmptyHintTile(
                  icon: Icons.shield_outlined,
                  title: 'Validation multi-signature',
                  subtitle:
                      'Les avances sont protégées par plusieurs validations OTP.',
                ),
                SizedBox(height: 10),
                _EmptyHintTile(
                  icon: Icons.history_toggle_off_rounded,
                  title: 'Historique centralisé',
                  subtitle:
                      'Chaque demande validée, rejetée ou libérée sera visible ici.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHintTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyHintTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 42,
          width: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.05),
          ),
          child: Icon(
            icon,
            color: Colors.white.withValues(alpha: 0.88),
            size: 21,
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
                  fontSize: 12.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.68),
                  fontSize: 11.1,
                  height: 1.28,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _KycLockedView extends StatelessWidget {
  final VoidCallback onOpenKyc;
  final VoidCallback onBack;

  const _KycLockedView({
    required this.onOpenKyc,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF111C2C),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: 16,
                offset: const Offset(0, 8),
                color: Colors.black.withValues(alpha: 0.18),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 58,
                width: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFFC94D).withValues(alpha: 0.15),
                ),
                child: const Icon(
                  Icons.verified_user_rounded,
                  color: Color(0xFFFFC94D),
                  size: 28,
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'Vérification requise',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Votre compte doit être vérifié avant d’accéder aux avances du groupe et aux opérations sensibles.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 12,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF4A7BFF), Color(0xFF6F5BFF)],
                    ),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                        color: const Color(0xFF4A7BFF).withValues(alpha: 0.18),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: onOpenKyc,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    icon: const Icon(Icons.shield_outlined, size: 18),
                    label: const Text(
                      'Commencer le KYC',
                      style: TextStyle(
                        fontSize: 13.4,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton(
                  onPressed: onBack,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Retour',
                    style: TextStyle(
                      fontSize: 12.8,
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
