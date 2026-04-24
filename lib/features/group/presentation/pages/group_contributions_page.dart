import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/features/profile/kyc/kyc_start_screen.dart';

import '../../../../shared/widgets/app_empty_view.dart';
import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/app_loader.dart';
import '../../data/models/group_contribution_model.dart';
import '../../data/models/group_cycle_model.dart';
import '../../data/models/group_model.dart';
import '../providers/group_contributions_provider.dart';
import '../providers/group_contribution_overview_provider.dart';
import '../providers/group_cycles_provider.dart';

class GroupContributionsPage extends ConsumerWidget {
  final String token;
  final GroupModel group;
  final GroupCycleModel cycle;

  const GroupContributionsPage({
    super.key,
    required this.token,
    required this.group,
    required this.cycle,
  });

  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);
  static const Color _cardSoft = Color(0xFF111A28);
  static const Color _primary = Color(0xFF4A58FF);
  static const Color _blue = Color(0xFF4DA3FF);
  static const Color _green = Color(0xFF16C47F);
  static const Color _gold = Color(0xFFFFB020);
  static const Color _red = Color(0xFFE53935);
  static const Color _grey = Color(0xFF8E8E93);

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

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final yyyy = date.year.toString();
    return '$dd/$mm/$yyyy';
  }

  String _prettyCycleStatus(String status) {
    switch (status.toUpperCase()) {
      case 'OPEN':
        return 'Ouvert';
      case 'READY':
        return 'Prêt';
      case 'RELEASING':
        return 'Décaissement';
      case 'RELEASED':
        return 'Décaissé';
      case 'CANCELLED':
        return 'Annulé';
      case 'CLOSED':
        return 'Clôturé';
      case 'FAILED':
        return 'Échec';
      default:
        return status;
    }
  }

  Color _cycleStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'OPEN':
        return _blue;
      case 'READY':
        return _green;
      case 'RELEASING':
        return _gold;
      case 'RELEASED':
        return _grey;
      case 'CANCELLED':
      case 'CLOSED':
      case 'FAILED':
        return _red;
      default:
        return const Color(0xFF7C5CFF);
    }
  }

  Future<void> _openKycFlow(
    BuildContext context,
    WidgetRef ref,
    String cycleId,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const KycStartScreen(),
      ),
    );

    await ref
        .read(
          groupContributionsProvider(
            GroupContributionsParams(
              token: token,
              groupId: group.groupId,
              cycleId: cycleId,
              myRole: group.myRole,
            ),
          ).notifier,
        )
        .load();
  }

  Widget _buildTabChip(
    GroupContributionsNotifier notifier,
    String key,
    String label,
    String selectedTab,
  ) {
    final active = selectedTab == key;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => notifier.setTab(key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: active ? _primary.withValues(alpha: 0.18) : _cardSoft,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active
                  ? _primary.withValues(alpha: 0.36)
                  : Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color:
                  active ? Colors.white : Colors.white.withValues(alpha: 0.76),
              fontWeight: FontWeight.w600,
              fontSize: 11.2,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _payNow(
    BuildContext context,
    WidgetRef ref,
    GroupContributionsNotifier notifier, {
    required int payableAmount,
  }) async {
    final confirmedPin = await _showPayContributionDialog(
      context,
      payableAmount: payableAmount,
    );

    if (confirmedPin == null || confirmedPin.trim().isEmpty) return;

    try {
      await notifier.payMyContribution(
        pin: confirmedPin,
        amount: payableAmount,
      );

      await notifier.refresh();

      await Future.wait([
        ref
            .read(
              groupContributionOverviewProvider(
                GroupContributionOverviewParams(
                  token: token,
                  groupId: group.groupId,
                ),
              ).notifier,
            )
            .load(),
        ref
            .read(
              groupCyclesProvider(
                GroupCyclesParams(
                  token: token,
                  groupId: group.groupId,
                ),
              ).notifier,
            )
            .load(),
      ]);

      if (!context.mounted) return;

      final acknowledged = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF131C26),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFF16C47F).withValues(alpha: 0.28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF16C47F).withValues(alpha: 0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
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
                      color: const Color(0xFF16C47F).withValues(alpha: 0.14),
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Color(0xFF16C47F),
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Cotisation enregistrée',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Votre paiement de ${_formatAmount(payableAmount)} FCFA pour le cycle #${cycle.cycleNumber} a bien été pris en compte.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.76),
                      fontSize: 12.2,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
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
                        'Compris',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

      if (!context.mounted) return;

      if (acknowledged == true) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!context.mounted) return;

      final message = notifier.cleanError(e);

      if (message == '__KYC_REQUIRED__') {
        await _openKycFlow(context, ref, cycle.cycleId);
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _releaseFunds(
    BuildContext context,
    WidgetRef ref,
    GroupContributionsNotifier notifier,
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
      await notifier.releaseCurrentCycle();

      await Future.wait([
        ref
            .read(
              groupContributionOverviewProvider(
                GroupContributionOverviewParams(
                  token: token,
                  groupId: group.groupId,
                ),
              ).notifier,
            )
            .load(),
        ref
            .read(
              groupCyclesProvider(
                GroupCyclesParams(
                  token: token,
                  groupId: group.groupId,
                ),
              ).notifier,
            )
            .load(),
      ]);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Les fonds du cycle #${cycle.cycleNumber} ont été débloqués avec succès.',
          ),
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!context.mounted) return;

      final message = notifier.cleanError(e);

      if (message == '__KYC_REQUIRED__') {
        await _openKycFlow(context, ref, cycle.cycleId);
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<String?> _showPayContributionDialog(
    BuildContext context, {
    required int payableAmount,
  }) async {
    final pinController = TextEditingController();
    bool obscure = true;

    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;

            return Dialog(
              backgroundColor: const Color(0xFF131C26),
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              child: AnimatedPadding(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(bottom: bottomInset),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Confirmer le paiement',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Vous allez payer votre cotisation en cours.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.06),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Montant',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.56),
                                  fontSize: 10.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_formatAmount(payableAmount)} FCFA',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Cycle',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.56),
                                  fontSize: 10.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Cycle #${cycle.cycleNumber}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: pinController,
                          obscureText: obscure,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: 'Code PIN',
                            labelStyle: TextStyle(
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.04),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: 0.10),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFF4A58FF),
                              ),
                            ),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setLocalState(() {
                                  obscure = !obscure;
                                });
                              },
                              icon: Icon(
                                obscure
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: Colors.white.withValues(alpha: 0.72),
                              ),
                            ),
                          ),
                          onSubmitted: (value) {
                            final pin = value.trim();
                            if (pin.isNotEmpty) {
                              Navigator.of(dialogContext).pop(pin);
                            }
                          },
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: () =>
                                    Navigator.of(dialogContext).pop(),
                                child: Text(
                                  'Annuler',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  final pin = pinController.text.trim();
                                  if (pin.isEmpty) return;
                                  Navigator.of(dialogContext).pop(pin);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF3042C9),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  minimumSize: const Size.fromHeight(46),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Confirmer',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = GroupContributionsParams(
      token: token,
      groupId: group.groupId,
      cycleId: cycle.cycleId,
      myRole: group.myRole,
    );

    final state = ref.watch(groupContributionsProvider(params));
    final notifier = ref.read(groupContributionsProvider(params).notifier);

    final resolvedCycle = state.cycle ?? cycle;
    final items = notifier.visibleItems();

    final overviewParams = GroupContributionOverviewParams(
      token: token,
      groupId: group.groupId,
    );

    final overviewState =
        ref.watch(groupContributionOverviewProvider(overviewParams));

    final myContribution = overviewState.overview?.myContribution;
    final rawPaidAmount = myContribution?.paidAmount ?? 0;
    final rawExpectedAmount = myContribution?.expectedAmount ?? 0;
    final rawRemainingAmount = myContribution?.remainingAmount ?? 0;
    final fallbackContributionAmount =
        myContribution?.contribution?.amount ?? 0;

    final myPaidAmount =
        rawPaidAmount > 0 ? rawPaidAmount : fallbackContributionAmount;

    final myExpectedAmount = rawExpectedAmount > 0
        ? rawExpectedAmount
        : resolvedCycle.contributionAmount;

    final myRemainingAmount = myContribution == null
        ? resolvedCycle.contributionAmount
        : (rawRemainingAmount > 0
            ? rawRemainingAmount
            : ((myExpectedAmount - myPaidAmount) < 0
                ? 0
                : (myExpectedAmount - myPaidAmount)));

    final hasAlreadyPaidSomething = myPaidAmount > 0 && myRemainingAmount > 0;

    final displayedAmount = myRemainingAmount > 0
        ? myRemainingAmount
        : resolvedCycle.contributionAmount;

    final isFullyPaid = myRemainingAmount <= 0;

    final canPayNow = !state.paying &&
        !isFullyPaid &&
        _safeNullableText(resolvedCycle.status, fallback: '').toUpperCase() ==
            'OPEN';

    final payButtonLabel = isFullyPaid
        ? 'Cotisation soldée'
        : hasAlreadyPaidSomething
            ? 'Solder ma cotisation'
            : 'Payer ma cotisation';

    final cycleStatusUpper =
        _safeNullableText(resolvedCycle.status, fallback: '').toUpperCase();

    final canReleaseNow =
        notifier.canReleaseFundsByRole && cycleStatusUpper == 'READY';

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'Gestion des cotisations',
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

              Widget child;

              if (state.loading) {
                child = const AppLoader();
              } else if (state.error != null) {
                child = state.error == '__KYC_REQUIRED__'
                    ? _KycLockedView(
                        onOpenKyc: () =>
                            _openKycFlow(context, ref, resolvedCycle.cycleId),
                        onBack: () => Navigator.of(context).maybePop(),
                      )
                    : AppErrorView(
                        message: state.error!,
                        onRetry: notifier.load,
                      );
              } else {
                child = RefreshIndicator(
                  onRefresh: notifier.refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      _CycleDetailHeaderCard(
                        groupName: _safeNullableText(
                          group.name,
                          fallback: 'Groupe',
                        ),
                        cycleNumber: resolvedCycle.cycleNumber,
                        amount: displayedAmount,
                        dueDate: resolvedCycle.closeAt,
                        paid: notifier.hasPaidMine,
                        paying: state.paying,
                        payButtonLabel: payButtonLabel,
                        onPay: canPayNow
                            ? () => _payNow(
                                  context,
                                  ref,
                                  notifier,
                                  payableAmount: myRemainingAmount,
                                )
                            : null,
                        status: _prettyCycleStatus(
                          _safeNullableText(
                            resolvedCycle.status,
                            fallback: '',
                          ),
                        ),
                        statusColor: _cycleStatusColor(
                          _safeNullableText(
                            resolvedCycle.status,
                            fallback: '',
                          ),
                        ),
                        beneficiary: _safeNullableText(
                          resolvedCycle.beneficiaryName,
                          fallback: 'Non défini',
                        ),
                        collected:
                            _formatAmount(resolvedCycle.totalCollectedAmount),
                        expected:
                            _formatAmount(resolvedCycle.totalExpectedAmount),
                        openAt: _formatDate(resolvedCycle.openAt),
                        closeAt: _formatDate(resolvedCycle.closeAt),
                      ),
                      if (canReleaseNow) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: state.loading
                                ? null
                                : () => _releaseFunds(
                                      context,
                                      ref,
                                      notifier,
                                    ),
                            icon: const Icon(Icons.lock_open_rounded),
                            label: const Text(
                              'Débloquer les fonds',
                              style: TextStyle(
                                fontSize: 13.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF16C47F),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const _BlockHeader(
                        title: 'Cotisations',
                        subtitle:
                            'Suivez vos échéances et l’état de paiement du cycle en cours.',
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _buildTabChip(
                              notifier,
                              'PENDING',
                              'En attente',
                              state.selectedTab,
                            ),
                            _buildTabChip(
                              notifier,
                              'SUMMARY',
                              'Récapitulatif',
                              state.selectedTab,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 28),
                          child: AppEmptyView(
                            message: state.selectedTab == 'PENDING'
                                ? 'Aucune cotisation en attente.'
                                : 'Aucune cotisation disponible.',
                          ),
                        )
                      else
                        Column(
                          children: items.map((item) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _ContributionListTile(
                                item: item,
                                formatAmount: _formatAmount,
                                formatDate: _formatDate,
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                );
              }

              return Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: contentWidth,
                  child: child,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ContributionListTile extends StatelessWidget {
  final GroupContributionModel item;
  final String Function(int value) formatAmount;
  final String Function(DateTime? value) formatDate;

  const _ContributionListTile({
    required this.item,
    required this.formatAmount,
    required this.formatDate,
  });

  Color _statusColor(String status) {
    switch (status.trim().toUpperCase()) {
      case 'CONFIRMED':
      case 'PAID':
        return const Color(0xFF16C47F);
      case 'PENDING':
        return const Color(0xFFFFB020);
      case 'REJECTED':
      case 'CANCELLED':
        return const Color(0xFFE53935);
      default:
        return const Color(0xFF8E8E93);
    }
  }

  IconData _statusIcon(String status) {
    switch (status.trim().toUpperCase()) {
      case 'CONFIRMED':
      case 'PAID':
        return Icons.check_box_rounded;
      case 'PENDING':
        return Icons.check_box_outline_blank_rounded;
      case 'REJECTED':
      case 'CANCELLED':
        return Icons.disabled_by_default_rounded;
      default:
        return Icons.check_box_outline_blank_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = item.status.trim().toUpperCase();
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 52,
            width: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.14),
            ),
            child: Text(
              formatDate(item.dueDate) == '-'
                  ? '--'
                  : formatDate(item.dueDate).substring(0, 2),
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.cycleLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.2,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatAmount(item.amount)} ${item.currency}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.86),
                    fontSize: 12.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.memberName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.62),
                    fontSize: 11.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Échéance : ${formatDate(item.dueDate)}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.52),
                    fontSize: 10.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Icon(
              _statusIcon(status),
              color: color,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }
}

class _CycleDetailHeaderCard extends StatelessWidget {
  final String groupName;
  final int cycleNumber;
  final int amount;
  final DateTime? dueDate;
  final bool paid;
  final bool paying;
  final String payButtonLabel;
  final VoidCallback? onPay;
  final String status;
  final Color statusColor;
  final String beneficiary;
  final String collected;
  final String expected;
  final String openAt;
  final String closeAt;

  const _CycleDetailHeaderCard({
    required this.groupName,
    required this.cycleNumber,
    required this.amount,
    required this.dueDate,
    required this.paid,
    required this.paying,
    required this.payButtonLabel,
    required this.onPay,
    required this.status,
    required this.statusColor,
    required this.beneficiary,
    required this.collected,
    required this.expected,
    required this.openAt,
    required this.closeAt,
  });

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final yyyy = date.year.toString();
    return '$dd/$mm/$yyyy';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            groupName,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.70),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Cycle #$cycleNumber',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.24),
                  ),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                'Échéance : ${_formatDate(dueDate)}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.68),
                  fontSize: 11.2,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DetailInfoTile(
                  label: 'Cotisation',
                  value: '${_formatAmount(amount)} FCFA',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DetailInfoTile(
                  label: 'Bénéficiaire',
                  value: beneficiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _DetailInfoTile(
                  label: 'Collecté',
                  value: '$collected FCFA',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DetailInfoTile(
                  label: 'Objectif',
                  value: '$expected FCFA',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _DetailInfoTile(
                  label: 'Ouverture',
                  value: openAt,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DetailInfoTile(
                  label: 'Clôture',
                  value: closeAt,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onPay,
              icon: paying
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      paid
                          ? Icons.check_circle_rounded
                          : Icons.account_balance_wallet_rounded,
                      size: 18,
                    ),
              label: Text(
                paying ? 'Paiement en cours...' : payButtonLabel,
                style: const TextStyle(
                  fontSize: 13.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    paid ? const Color(0xFF2F3A52) : const Color(0xFF3042C9),
                disabledBackgroundColor: const Color(0xFF2F3A52),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white70,
                elevation: 0,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}

class _DetailInfoTile extends StatelessWidget {
  final String label;
  final String value;

  const _DetailInfoTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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

class _BlockHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _BlockHeader({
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
            fontSize: 15,
            fontWeight: FontWeight.w800,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.68),
            fontSize: 11.2,
            height: 1.35,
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
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF131C26),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
            boxShadow: const [
              BoxShadow(
                blurRadius: 14,
                offset: Offset(0, 6),
                color: Color(0x18000000),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 54,
                width: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFFB020).withValues(alpha: 0.14),
                ),
                child: const Icon(
                  Icons.verified_user_rounded,
                  color: Color(0xFFFFB020),
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Vérification requise',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Votre compte doit être vérifié avant d’accéder aux cotisations de ce groupe.',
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
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: onOpenKyc,
                  icon: const Icon(Icons.shield_outlined, size: 18),
                  label: const Text(
                    'Commencer le KYC',
                    style: TextStyle(
                      fontSize: 13.2,
                      fontWeight: FontWeight.w700,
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
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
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
