import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/app_loader.dart';
import '../../data/models/group_contribution_overview_model.dart';
import '../../data/models/group_cycle_model.dart';
import '../../data/models/group_model.dart';
import '../../data/repositories/group_repository.dart';
import '../../data/services/group_api_service.dart';
import '../../domain/services/group_contribution_progress_resolver.dart';
import '../providers/group_contribution_overview_provider.dart';
import '../providers/group_cycles_provider.dart';
import 'group_contributions_page.dart';
import 'group_cycles_page.dart';

class GroupContributionsOverviewPage extends ConsumerStatefulWidget {
  final String token;
  final GroupModel group;

  const GroupContributionsOverviewPage({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  ConsumerState<GroupContributionsOverviewPage> createState() =>
      _GroupContributionsOverviewPageState();
}

class _GroupContributionsOverviewPageState
    extends ConsumerState<GroupContributionsOverviewPage>
    with WidgetsBindingObserver {
  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);
  static const Color _primary = Color(0xFF4A58FF);
  static const Color _blue = Color(0xFF4DA3FF);
  static const Color _green = Color(0xFF16C47F);
  static const Color _gold = Color(0xFFFFB020);
  static const Color _red = Color(0xFFE53935);
  static const Color _grey = Color(0xFF8E8E93);

  DateTime? _plannedStartDate;
  DateTime? _plannedEndDate;
  bool _autoMode = true;
  int _selectedFirstBeneficiaryIndex = 0;
  bool _didInitPlanner = false;

  String _adminCommissionType = 'FIXED';
  int _adminCommissionValue = 0;
  int _distribPayFeePercent = 1;

  List<GroupContributionOverviewMember> _plannerMembers = [];
  bool _isRefreshingData = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    final mode = widget.group.releaseMode?.trim().toUpperCase();
    _autoMode = mode != 'MANUAL';

    _adminCommissionType = 'FIXED';
    _adminCommissionValue = 0;
    _distribPayFeePercent = 1;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _reloadOverviewAndCycles();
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

    if (state == AppLifecycleState.resumed) {
      _reloadOverviewAndCycles();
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

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  String _formatDate(DateTime? value) {
    if (value == null) return '-';
    final d = value.day.toString().padLeft(2, '0');
    final m = value.month.toString().padLeft(2, '0');
    final y = value.year.toString();
    return '$d/$m/$y';
  }

  String _prettyCycleStatus(String status) {
    switch (status.trim().toUpperCase()) {
      case 'OPEN':
        return 'En cours';
      case 'READY':
        return 'Prêt';
      case 'RELEASING':
        return 'Décaissement';
      case 'RELEASED':
        return 'Terminé';
      case 'CLOSED':
        return 'Clôturé';
      case 'CANCELLED':
        return 'Annulé';
      case 'FAILED':
        return 'Échec';
      default:
        return status;
    }
  }

  String _prettyContributionState(String state) {
    switch (state.trim().toUpperCase()) {
      case 'PAID':
        return 'Payé';
      case 'PARTIAL':
        return 'Partiel';
      case 'UNPAID':
        return 'Non payé';
      case 'PENDING':
        return 'En attente';
      case 'LATE':
        return 'En retard';
      case 'NO_ACTIVE_CYCLE':
        return 'Aucun cycle';
      default:
        return state;
    }
  }

  String _prettyRole(String role) {
    switch (role.trim().toUpperCase()) {
      case 'ADMIN':
        return 'Admin';
      case 'SECRETARY':
        return 'Secrétaire';
      case 'SUB_SECRETARY':
        return 'Sous-secrétaire';
      case 'MEMBER':
        return 'Membre';
      default:
        return role;
    }
  }

  Color _statusColor(String status) {
    switch (status.trim().toUpperCase()) {
      case 'OPEN':
        return _blue;
      case 'READY':
        return _green;
      case 'RELEASING':
        return _gold;
      case 'RELEASED':
        return _grey;
      case 'CLOSED':
      case 'CANCELLED':
      case 'FAILED':
        return _red;
      default:
        return _primary;
    }
  }

  Color _contributionStateColor(String state) {
    switch (state.trim().toUpperCase()) {
      case 'PAID':
        return _green;
      case 'PARTIAL':
        return _blue;
      case 'UNPAID':
        return _grey;
      case 'PENDING':
        return _gold;
      case 'LATE':
        return _red;
      case 'NO_ACTIVE_CYCLE':
        return _grey;
      default:
        return _primary;
    }
  }

  void _showModernCenteredMessage(
    BuildContext context, {
    required String title,
    required String message,
    required bool isError,
  }) {
    final accent = isError ? const Color(0xFFE53935) : const Color(0xFF16C47F);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF131C26),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: accent.withValues(alpha: 0.28),
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.12),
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
                    color: accent.withValues(alpha: 0.14),
                  ),
                  child: Icon(
                    isError ? Icons.close_rounded : Icons.check_rounded,
                    color: accent,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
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
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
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
  }

  Future<void> _openCycleDetails(
    BuildContext context,
    List<GroupCycleModel> existingCycles,
    String cycleId,
  ) async {
    GroupCycleModel? matched;

    for (final cycle in existingCycles) {
      if (cycle.cycleId.trim().toUpperCase() == cycleId.trim().toUpperCase()) {
        matched = cycle;
        break;
      }
    }

    if (matched == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cycle introuvable dans la liste des cycles.'),
        ),
      );
      return;
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupContributionsPage(
          token: widget.token,
          group: widget.group,
          cycle: matched!,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _reloadOverviewAndCycles();
      return;
    }

    await _reloadOverviewAndCycles();
  }

  Future<void> _openCyclesPage(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupCyclesPage(
          token: widget.token,
          group: widget.group,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _reloadOverviewAndCycles();
      return;
    }

    await _reloadOverviewAndCycles();
  }

  Future<DateTime?> _pickDate(
    BuildContext context, {
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
  }) {
    return showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(firstDate)
          ? firstDate
          : (initialDate.isAfter(lastDate) ? lastDate : initialDate),
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Choisir une date',
      cancelText: 'Annuler',
      confirmText: 'Valider',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: _primary,
              surface: Color(0xFF131C26),
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: Color(0xFF131C26),
            ),
          ),
          child: child!,
        );
      },
    );
  }

  void _initPlannerIfNeeded(List<GroupContributionOverviewMember> members) {
    if (_didInitPlanner) return;

    _plannerMembers = List<GroupContributionOverviewMember>.from(members);

    final today = DateTime.now();
    _plannedStartDate ??= DateTime(today.year, today.month, today.day);
    _plannedEndDate ??= _plannedStartDate!.add(const Duration(days: 7));

    if (_plannerMembers.isNotEmpty) {
      final adminIndex = _plannerMembers.indexWhere(
        (m) => m.role.trim().toUpperCase() == 'ADMIN',
      );
      _selectedFirstBeneficiaryIndex = adminIndex >= 0 ? adminIndex : 0;
    } else {
      _selectedFirstBeneficiaryIndex = 0;
    }

    _didInitPlanner = true;
  }

  void _syncPlannerMembersIfNeeded(
    List<GroupContributionOverviewMember> members,
  ) {
    if (!_didInitPlanner) {
      _initPlannerIfNeeded(members);
      return;
    }

    if (_plannerMembers.isEmpty && members.isNotEmpty) {
      _plannerMembers
        ..clear()
        ..addAll(members);

      final adminIndex = _plannerMembers.indexWhere(
        (m) => m.role.trim().toUpperCase() == 'ADMIN',
      );
      _selectedFirstBeneficiaryIndex = adminIndex >= 0 ? adminIndex : 0;
      return;
    }

    final plannerIds = _plannerMembers.map((m) => m.userId).join('|');
    final incomingIds = members.map((m) => m.userId).join('|');

    if (plannerIds == incomingIds) {
      return;
    }

    _plannerMembers
      ..clear()
      ..addAll(members);

    if (_plannerMembers.isEmpty) {
      _selectedFirstBeneficiaryIndex = 0;
    } else if (_selectedFirstBeneficiaryIndex >= _plannerMembers.length) {
      _selectedFirstBeneficiaryIndex = 0;
    }
  }

  void _moveMemberUp(int index) {
    if (index <= 0 || index >= _plannerMembers.length) return;

    setState(() {
      final item = _plannerMembers.removeAt(index);
      _plannerMembers.insert(index - 1, item);

      if (_selectedFirstBeneficiaryIndex == index) {
        _selectedFirstBeneficiaryIndex = index - 1;
      } else if (_selectedFirstBeneficiaryIndex == index - 1) {
        _selectedFirstBeneficiaryIndex = index;
      }
    });
  }

  void _moveMemberDown(int index) {
    if (index < 0 || index >= _plannerMembers.length - 1) return;

    setState(() {
      final item = _plannerMembers.removeAt(index);
      _plannerMembers.insert(index + 1, item);

      if (_selectedFirstBeneficiaryIndex == index) {
        _selectedFirstBeneficiaryIndex = index + 1;
      } else if (_selectedFirstBeneficiaryIndex == index + 1) {
        _selectedFirstBeneficiaryIndex = index;
      }
    });
  }

  Future<void> _reloadOverviewAndCycles() async {
    if (_isRefreshingData) return;
    _isRefreshingData = true;

    try {
      final overviewParams = GroupContributionOverviewParams(
        token: widget.token,
        groupId: widget.group.groupId,
      );

      final cyclesParams = GroupCyclesParams(
        token: widget.token,
        groupId: widget.group.groupId,
      );

      ref.invalidate(groupContributionOverviewProvider(overviewParams));
      ref.invalidate(groupCyclesProvider(cyclesParams));

      if (!mounted) return;

      await Future.wait([
        ref
            .read(groupContributionOverviewProvider(overviewParams).notifier)
            .load(),
        ref.read(groupCyclesProvider(cyclesParams).notifier).load(),
      ]);
    } finally {
      _isRefreshingData = false;
    }
  }

  Future<void> _savePlannerConfiguration(
    BuildContext context,
    List<GroupContributionOverviewMember> members,
  ) async {
    if (_plannedStartDate == null || _plannedEndDate == null) {
      _showModernCenteredMessage(
        context,
        title: 'Configuration incomplète',
        message: 'Choisissez d’abord la date de début et la date de fin.',
        isError: true,
      );
      return;
    }

    if (!_plannedEndDate!.isAfter(_plannedStartDate!)) {
      _showModernCenteredMessage(
        context,
        title: 'Dates invalides',
        message: 'La date de fin doit être après la date de début.',
        isError: true,
      );
      return;
    }

    if (members.isEmpty) {
      _showModernCenteredMessage(
        context,
        title: 'Aucun membre',
        message: 'Aucun membre disponible pour définir l’ordre.',
        isError: true,
      );
      return;
    }

    final firstBeneficiary = members[_selectedFirstBeneficiaryIndex];
    final orderedUserIds = members.map((m) => m.userId).toList();

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      final repository = GroupRepository(GroupApiService());

      await repository.configureTontine(
        token: widget.token,
        groupId: widget.group.groupId,
        startDate: _plannedStartDate!,
        endDate: _plannedEndDate!,
        firstBeneficiaryUserId: firstBeneficiary.userId,
        beneficiaryOrderUserIds: orderedUserIds,
        releaseMode: _autoMode ? 'AUTO' : 'MANUAL',
        adminCommissionType: _adminCommissionType,
        adminCommissionValue: _adminCommissionValue,
        distribPayFeePercent: _distribPayFeePercent,
        scheduleConfigured: true,
      );

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      await _reloadOverviewAndCycles();

      if (!mounted) return;

      _showModernCenteredMessage(
        context,
        title: 'Configuration enregistrée',
        message:
            'Le premier cycle a été configuré avec succès. Les données ont été mises à jour.',
        isError: false,
      );
    } catch (e) {
      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      _showModernCenteredMessage(
        context,
        title: 'Échec de la sauvegarde',
        message: e.toString().replaceFirst('Exception: ', '').trim().isEmpty
            ? 'Impossible d’enregistrer la configuration du premier cycle.'
            : e.toString().replaceFirst('Exception: ', '').trim(),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final overviewParams = GroupContributionOverviewParams(
      token: widget.token,
      groupId: widget.group.groupId,
    );

    final cyclesParams = GroupCyclesParams(
      token: widget.token,
      groupId: widget.group.groupId,
    );

    final overviewState =
        ref.watch(groupContributionOverviewProvider(overviewParams));

    final cyclesState = ref.watch(groupCyclesProvider(cyclesParams));

    final overview = overviewState.overview;
    final rawCurrentCycle = overview?.currentCycle;
    final currentCycle = rawCurrentCycle != null &&
            rawCurrentCycle.status.trim().toUpperCase() == 'RELEASED'
        ? null
        : rawCurrentCycle;

    final nextCycle = overview?.nextCycle;
    final myContribution = overview?.myContribution;
    final overviewMembers = List<GroupContributionOverviewMember>.from(
      overview?.members ?? const <GroupContributionOverviewMember>[],
    );

    final expectedContributionAmount = currentCycle?.contributionAmount ??
        overview?.group.contributionAmount ??
        0;

    final myPaidAmount = myContribution == null
        ? 0
        : (myContribution.paidAmount > 0
            ? myContribution.paidAmount
            : (myContribution.contribution?.amount ?? 0));

    final myExpectedAmount =
        myContribution?.expectedAmount ?? expectedContributionAmount;

    final myRemainingAmount = myContribution == null
        ? 0
        : (myContribution.remainingAmount > 0
            ? myContribution.remainingAmount
            : ((myExpectedAmount - myPaidAmount) < 0
                ? 0
                : (myExpectedAmount - myPaidAmount)));

    final canReallyPayCurrentContribution =
        overview?.actions.canPayCurrentContribution == true &&
            myContribution != null &&
            myRemainingAmount > 0;

    final currentContributionActionLabel = myContribution == null
        ? 'Voir les cotisations'
        : myRemainingAmount <= 0
            ? 'Cotisation soldée'
            : myPaidAmount > 0
                ? 'Solder ma cotisation'
                : 'Payer ma cotisation';

    final memberProgressList = GroupContributionProgressResolver.resolve(
      members: overviewMembers,
      expectedAmount: expectedContributionAmount,
    );

    _syncPlannerMembersIfNeeded(overviewMembers);

    final upcomingCycles = nextCycle == null ? 0 : 1;
    const pastCycles = 0;

    final isLoading = overviewState.loading || cyclesState.loading;
    final error = overviewState.error ?? cyclesState.error;
    final isAdmin =
        _safeNullableText(overview?.group.myRole).toUpperCase() == 'ADMIN';
    final showPlanner = isAdmin && currentCycle == null;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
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

              if (isLoading) {
                child = const AppLoader();
              } else if (error != null) {
                child = AppErrorView(
                  message: error,
                  onRetry: () async {
                    await _reloadOverviewAndCycles();
                  },
                );
              } else {
                child = RefreshIndicator(
                  onRefresh: _reloadOverviewAndCycles,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    children: [
                      _OverviewHeroCard(
                        groupName: _safeText(
                          overview?.group.name ?? widget.group.name,
                          fallback: 'Groupe',
                        ),
                        currentCycle: currentCycle,
                        upcomingCount: upcomingCycles,
                        pastCount: pastCycles,
                        formatAmount: _formatAmount,
                        formatDate: _formatDate,
                        onOpenCycles: () => _openCyclesPage(context),
                        onOpenCurrentContribution: currentCycle == null
                            ? null
                            : () => _openCycleDetails(
                                  context,
                                  cyclesState.cycles,
                                  currentCycle.cycleId,
                                ),
                        canPayNow:
                            overview?.actions.canPayCurrentContribution == true,
                      ),
                      const SizedBox(height: 14),
                      if (overview != null) ...[
                        _OverviewStatsCard(
                          paidCount: overview.stats.paidCount,
                          pendingCount: overview.stats.pendingCount,
                          lateCount: overview.stats.lateCount,
                          totalMembers: overview.stats.totalMembers,
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (myContribution != null) ...[
                        _MyContributionCard(
                          member: myContribution,
                          contributionStateLabel: _prettyContributionState(
                            myContribution.contributionState,
                          ),
                          contributionStateColor: _contributionStateColor(
                            myContribution.contributionState,
                          ),
                          formatAmount: _formatAmount,
                          formatDate: _formatDate,
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (showPlanner) ...[
                        const _SectionTitle(
                          title: 'Configurer le premier cycle',
                          subtitle:
                              'Définissez les dates, l’ordre de ramassage et le premier bénéficiaire.',
                        ),
                        const SizedBox(height: 10),
                        _PlannerConfigCard(
                          startDate: _plannedStartDate,
                          endDate: _plannedEndDate,
                          autoMode: _autoMode,
                          members: _plannerMembers,
                          selectedFirstBeneficiaryIndex:
                              _selectedFirstBeneficiaryIndex,
                          adminCommissionType: _adminCommissionType,
                          adminCommissionValue: _adminCommissionValue,
                          distribPayFeePercent: _distribPayFeePercent,
                          formatDate: _formatDate,
                          prettyRole: _prettyRole,
                          onPickStartDate: () async {
                            final picked = await _pickDate(
                              context,
                              initialDate: _plannedStartDate ??
                                  DateTime.now().add(const Duration(days: 1)),
                              firstDate: DateTime.now(),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 365)),
                            );

                            if (picked == null) return;

                            setState(() {
                              _plannedStartDate = DateTime(
                                picked.year,
                                picked.month,
                                picked.day,
                              );

                              if (_plannedEndDate == null ||
                                  !_plannedEndDate!
                                      .isAfter(_plannedStartDate!)) {
                                _plannedEndDate = _plannedStartDate!
                                    .add(const Duration(days: 7));
                              }
                            });
                          },
                          onPickEndDate: () async {
                            final firstDate = (_plannedStartDate ??
                                    DateTime.now().add(const Duration(days: 1)))
                                .add(const Duration(days: 1));

                            final picked = await _pickDate(
                              context,
                              initialDate: _plannedEndDate ??
                                  firstDate.add(const Duration(days: 6)),
                              firstDate: firstDate,
                              lastDate:
                                  DateTime.now().add(const Duration(days: 365)),
                            );

                            if (picked == null) return;

                            setState(() {
                              _plannedEndDate = DateTime(
                                picked.year,
                                picked.month,
                                picked.day,
                              );
                            });
                          },
                          onToggleMode: (value) {
                            setState(() {
                              _autoMode = value;
                            });
                          },
                          onSelectFirstBeneficiary: (index) {
                            setState(() {
                              _selectedFirstBeneficiaryIndex = index;
                            });
                          },
                          onAdminCommissionTypeChanged: (value) {
                            setState(() {
                              _adminCommissionType = value;
                            });
                          },
                          onAdminCommissionValueChanged: (value) {
                            setState(() {
                              _adminCommissionValue = value;
                            });
                          },
                          onDistribPayFeePercentChanged: (value) {
                            setState(() {
                              _distribPayFeePercent = value;
                            });
                          },
                          onMoveUp: _moveMemberUp,
                          onMoveDown: _moveMemberDown,
                          onSave: () => _savePlannerConfiguration(
                            context,
                            _plannerMembers,
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      const _SectionTitle(
                        title: 'Cycle actuel et prochain cycle',
                        subtitle:
                            'Vue rapide du cycle en cours et du prochain cycle.',
                      ),
                      const SizedBox(height: 10),
                      if (currentCycle == null && nextCycle == null)
                        const _EmptyOverviewCard()
                      else ...[
                        if (currentCycle != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _OverviewCycleTile(
                              title: 'Cycle actuel',
                              cycle: currentCycle,
                              phaseLabel: 'En cours',
                              phaseColor: _blue,
                              statusLabel:
                                  _prettyCycleStatus(currentCycle.status),
                              statusColor: _statusColor(currentCycle.status),
                              formatAmount: _formatAmount,
                              formatDate: _formatDate,
                              onTap: () => _openCycleDetails(
                                context,
                                cyclesState.cycles,
                                currentCycle.cycleId,
                              ),
                              onPrimaryAction:
                                  canReallyPayCurrentContribution ||
                                          myContribution != null
                                      ? () => _openCycleDetails(
                                            context,
                                            cyclesState.cycles,
                                            currentCycle.cycleId,
                                          )
                                      : null,
                              primaryActionLabel:
                                  currentContributionActionLabel,
                            ),
                          ),
                        if (nextCycle != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _OverviewCycleTile(
                              title: 'Prochain cycle',
                              cycle: nextCycle,
                              phaseLabel: 'À venir',
                              phaseColor: _green,
                              statusLabel: _prettyCycleStatus(nextCycle.status),
                              statusColor: _statusColor(nextCycle.status),
                              formatAmount: _formatAmount,
                              formatDate: _formatDate,
                              onTap: () => _openCycleDetails(
                                context,
                                cyclesState.cycles,
                                nextCycle.cycleId,
                              ),
                              onPrimaryAction: null,
                              primaryActionLabel: null,
                            ),
                          ),
                      ],
                      if (memberProgressList.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        const _SectionTitle(
                          title: 'Statut des membres',
                          subtitle:
                              'Montant payé, restant et progression de chaque membre sur le cycle actuel.',
                        ),
                        const SizedBox(height: 10),
                        ...memberProgressList.map((progress) {
                          final member = overviewMembers.firstWhere(
                            (m) => m.userId == progress.userId,
                            orElse: () => GroupContributionOverviewMember(
                              userId: progress.userId,
                              role: progress.role,
                              fullName: progress.fullName,
                              publicId: progress.publicId,
                              paid: progress.contributionState == 'PAID',
                              contributionState: progress.contributionState,
                              contribution: null,
                              paidAmount: progress.paidAmount,
                              remainingAmount: progress.remainingAmount,
                              expectedAmount: progress.expectedAmount,
                              lastPaymentAt: progress.lastPaymentAt,
                            ),
                          );

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _MemberContributionTile(
                              member: member,
                              stateLabel: _prettyContributionState(
                                progress.contributionState,
                              ),
                              stateColor: _contributionStateColor(
                                progress.contributionState,
                              ),
                              formatAmount: _formatAmount,
                              formatDate: _formatDate,
                              prettyRole: _prettyRole,
                              paidAmountOverride: progress.paidAmount,
                              remainingAmountOverride: progress.remainingAmount,
                              expectedAmountOverride: progress.expectedAmount,
                            ),
                          );
                        }),
                      ],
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

class _OverviewHeroCard extends StatelessWidget {
  final String groupName;
  final GroupContributionOverviewCycle? currentCycle;
  final int upcomingCount;
  final int pastCount;
  final String Function(int value) formatAmount;
  final String Function(DateTime? value) formatDate;
  final VoidCallback? onOpenCycles;
  final VoidCallback? onOpenCurrentContribution;
  final bool canPayNow;

  const _OverviewHeroCard({
    required this.groupName,
    required this.currentCycle,
    required this.upcomingCount,
    required this.pastCount,
    required this.formatAmount,
    required this.formatDate,
    required this.onOpenCycles,
    required this.onOpenCurrentContribution,
    required this.canPayNow,
  });

  @override
  Widget build(BuildContext context) {
    final cycle = currentCycle;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF12214A),
            const Color(0xFF2747C7),
            const Color(0xFF627DFF).withValues(alpha: 0.98),
          ],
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Gestion des cotisations',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontSize: 13.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            groupName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HeroMetric(
                  label: 'À venir',
                  value: '$upcomingCount',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroMetric(
                  label: 'Passés',
                  value: '$pastCount',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (cycle == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Aucun cycle en cours pour le moment.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontSize: 12.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else ...[
            Text(
              'Cycle en cours',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 11.2,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Cycle #${cycle.cycleNumber}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${formatAmount(cycle.contributionAmount)} FCFA • Clôture ${formatDate(cycle.closeAt)}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.84),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onOpenCurrentContribution,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1D2E8E),
                  elevation: 0,
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  canPayNow ? 'Payer ma cotisation' : 'Voir mes cotisations',
                  style: const TextStyle(
                    fontSize: 12.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (onOpenCycles != null)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onOpenCycles,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white..withValues(alpha: 0.22),
                    ),
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Voir tous les cycles',
                    style: TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;

  const _HeroMetric({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 10.2,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewStatsCard extends StatelessWidget {
  final int paidCount;
  final int pendingCount;
  final int lateCount;
  final int totalMembers;

  const _OverviewStatsCard({
    required this.paidCount,
    required this.pendingCount,
    required this.lateCount,
    required this.totalMembers,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MiniStatCard(
            title: 'Payés',
            value: '$paidCount',
            color: const Color(0xFF16C47F),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MiniStatCard(
            title: 'En attente',
            value: '$pendingCount',
            color: const Color(0xFFFFB020),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MiniStatCard(
            title: 'En retard',
            value: '$lateCount',
            color: const Color(0xFFE53935),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MiniStatCard(
            title: 'Membres',
            value: '$totalMembers',
            color: const Color(0xFF4DA3FF),
          ),
        ),
      ],
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _MiniStatCard({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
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
            height: 10,
            width: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _MyContributionCard extends StatelessWidget {
  final GroupContributionOverviewMember member;
  final String contributionStateLabel;
  final Color contributionStateColor;
  final String Function(int value) formatAmount;
  final String Function(DateTime? value) formatDate;

  const _MyContributionCard({
    required this.member,
    required this.contributionStateLabel,
    required this.contributionStateColor,
    required this.formatAmount,
    required this.formatDate,
  });

  @override
  Widget build(BuildContext context) {
    final paidAmount = member.paidAmount > 0
        ? member.paidAmount
        : (member.contribution?.amount ?? 0);

    final expectedAmount =
        member.expectedAmount > 0 ? member.expectedAmount : 0;

    final remainingAmount = member.remainingAmount > 0
        ? member.remainingAmount
        : ((expectedAmount - paidAmount) < 0
            ? 0
            : (expectedAmount - paidAmount));

    final hasPayment = paidAmount > 0 || member.contribution != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mon statut',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _TileInfo(
                  label: 'Nom',
                  value: member.fullName,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TileInfo(
                  label: 'Statut',
                  value: contributionStateLabel,
                  valueColor: contributionStateColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _TileInfo(
                  label: 'Montant payé',
                  value: '${formatAmount(paidAmount)} FCFA',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TileInfo(
                  label: 'Restant',
                  value: '${formatAmount(remainingAmount)} FCFA',
                  valueColor: remainingAmount <= 0
                      ? const Color(0xFF16C47F)
                      : const Color(0xFFFFB020),
                ),
              ),
            ],
          ),
          if (hasPayment) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _TileInfo(
                    label: 'Dernier paiement',
                    value: formatDate(
                      member.lastPaymentAt ?? member.contribution?.confirmedAt,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TileInfo(
                    label: 'Canal',
                    value: member.contribution?.channel ?? '-',
                  ),
                ),
              ],
            ),
          ],
        ],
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
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.66),
            fontSize: 11.1,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _PlannerConfigCard extends StatelessWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final bool autoMode;
  final List<GroupContributionOverviewMember> members;
  final int selectedFirstBeneficiaryIndex;
  final String adminCommissionType;
  final int adminCommissionValue;
  final int distribPayFeePercent;
  final String Function(DateTime? value) formatDate;
  final String Function(String role) prettyRole;
  final VoidCallback onPickStartDate;
  final VoidCallback onPickEndDate;
  final ValueChanged<bool> onToggleMode;
  final ValueChanged<int> onSelectFirstBeneficiary;
  final ValueChanged<String> onAdminCommissionTypeChanged;
  final ValueChanged<int> onAdminCommissionValueChanged;
  final ValueChanged<int> onDistribPayFeePercentChanged;
  final ValueChanged<int> onMoveUp;
  final ValueChanged<int> onMoveDown;
  final VoidCallback onSave;

  const _PlannerConfigCard({
    required this.startDate,
    required this.endDate,
    required this.autoMode,
    required this.members,
    required this.selectedFirstBeneficiaryIndex,
    required this.adminCommissionType,
    required this.adminCommissionValue,
    required this.distribPayFeePercent,
    required this.formatDate,
    required this.prettyRole,
    required this.onPickStartDate,
    required this.onPickEndDate,
    required this.onToggleMode,
    required this.onSelectFirstBeneficiary,
    required this.onAdminCommissionTypeChanged,
    required this.onAdminCommissionValueChanged,
    required this.onDistribPayFeePercentChanged,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final hasMembers = members.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Bloc 1 — Planification',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ActionInfoTile(
                  label: 'Début',
                  value: formatDate(startDate),
                  icon: Icons.calendar_today_rounded,
                  onTap: onPickStartDate,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ActionInfoTile(
                  label: 'Fin',
                  value: formatDate(endDate),
                  icon: Icons.event_available_rounded,
                  onTap: onPickEndDate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Mode de décaissement',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Column(
            children: [
              _ModeOptionTile(
                label: 'Automatique',
                selected: autoMode,
                color: const Color(0xFF16C47F),
                onTap: () => onToggleMode(true),
              ),
              const SizedBox(height: 8),
              _ModeOptionTile(
                label: 'Manuel',
                selected: !autoMode,
                color: const Color(0xFFFFB020),
                onTap: () => onToggleMode(false),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Bloc 2 — Ordre de passage',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Choisissez le premier bénéficiaire et ajustez l’ordre du tour.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.66),
              fontSize: 11.1,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          if (!hasMembers)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Aucun membre disponible.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 11.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            ...List.generate(members.length, (index) {
              final member = members[index];
              final isFirst = index == selectedFirstBeneficiaryIndex;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _PlannerMemberTile(
                  index: index,
                  member: member,
                  isFirstBeneficiary: isFirst,
                  prettyRole: prettyRole,
                  canMoveUp: index > 0,
                  canMoveDown: index < members.length - 1,
                  onSelectFirst: () => onSelectFirstBeneficiary(index),
                  onMoveUp: () => onMoveUp(index),
                  onMoveDown: () => onMoveDown(index),
                ),
              );
            }),
          const SizedBox(height: 16),
          const Text(
            'Bloc 3 — Frais et commission',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ModeOptionTile(
                  label: 'Commission fixe',
                  selected: adminCommissionType == 'FIXED',
                  color: const Color(0xFF4A58FF),
                  onTap: () => onAdminCommissionTypeChanged('FIXED'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ModeOptionTile(
                  label: 'Commission %',
                  selected: adminCommissionType == 'PERCENT',
                  color: const Color(0xFFFFB020),
                  onTap: () => onAdminCommissionTypeChanged('PERCENT'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _NumberConfigTile(
                  label: adminCommissionType == 'PERCENT'
                      ? 'Commission admin (%)'
                      : 'Commission admin (FCFA)',
                  value: adminCommissionValue,
                  onChanged: onAdminCommissionValueChanged,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _NumberConfigTile(
                  label: 'Frais DistribPay (%)',
                  value: distribPayFeePercent,
                  onChanged: onDistribPayFeePercentChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Bloc 4 — Actions',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onSave,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text(
                'Enregistrer la configuration',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.4,
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3042C9),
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

class _NumberConfigTile extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  const _NumberConfigTile({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final controller = TextEditingController(text: value.toString());

    return Container(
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
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.60),
              fontSize: 10.4,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.2,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.03),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF4A58FF),
                ),
              ),
            ),
            onChanged: (raw) {
              final parsed = int.tryParse(raw.trim()) ?? 0;
              onChanged(parsed);
            },
          ),
        ],
      ),
    );
  }
}

class _ActionInfoTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionInfoTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.04),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 18),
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
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      maxLines: 2,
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
              const SizedBox(width: 8),
              Icon(
                Icons.edit_calendar_rounded,
                color: Colors.white.withValues(alpha: 0.74),
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeOptionTile extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _ModeOptionTile({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color.withValues(alpha: 0.12) : const Color(0xFF101925),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? color.withValues(alpha: 0.36)
                  : Colors.white.withValues(alpha: 0.05),
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? color : Colors.white54,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? color : Colors.white,
                    fontSize: 12.2,
                    fontWeight: FontWeight.w700,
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

class _PlannerMemberTile extends StatelessWidget {
  final int index;
  final GroupContributionOverviewMember member;
  final bool isFirstBeneficiary;
  final String Function(String role) prettyRole;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onSelectFirst;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;

  const _PlannerMemberTile({
    required this.index,
    required this.member,
    required this.isFirstBeneficiary,
    required this.prettyRole,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onSelectFirst,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  @override
  Widget build(BuildContext context) {
    final accent =
        isFirstBeneficiary ? const Color(0xFF16C47F) : const Color(0xFF4A58FF);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF101925),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accent.withValues(alpha: isFirstBeneficiary ? 0.30 : 0.08),
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 34,
                width: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.14),
                ),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: accent,
                    fontSize: 12.4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.fullName,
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
                      '${prettyRole(member.role)} • ${member.publicId.isEmpty ? '-' : member.publicId}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.62),
                        fontSize: 10.9,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 28,
                    width: 28,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: canMoveUp ? onMoveUp : null,
                      icon: Icon(
                        Icons.keyboard_arrow_up_rounded,
                        color: canMoveUp ? Colors.white : Colors.white24,
                        size: 20,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 28,
                    width: 28,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: canMoveDown ? onMoveDown : null,
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: canMoveDown ? Colors.white : Colors.white24,
                        size: 20,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton(
              onPressed: onSelectFirst,
              style: OutlinedButton.styleFrom(
                foregroundColor: isFirstBeneficiary ? accent : Colors.white,
                side: BorderSide(
                  color: isFirstBeneficiary
                      ? accent.withValues(alpha: 0.50)
                      : Colors.white.withValues(alpha: 0.10),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                minimumSize: const Size(96, 40),
              ),
              child: Text(
                isFirstBeneficiary ? '1er tour' : 'Choisir',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewCycleTile extends StatelessWidget {
  final String title;
  final GroupContributionOverviewCycle cycle;
  final String phaseLabel;
  final Color phaseColor;
  final String statusLabel;
  final Color statusColor;
  final String Function(int value) formatAmount;
  final String Function(DateTime? value) formatDate;
  final VoidCallback onTap;
  final VoidCallback? onPrimaryAction;
  final String? primaryActionLabel;

  const _OverviewCycleTile({
    required this.title,
    required this.cycle,
    required this.phaseLabel,
    required this.phaseColor,
    required this.statusLabel,
    required this.statusColor,
    required this.formatAmount,
    required this.formatDate,
    required this.onTap,
    required this.onPrimaryAction,
    required this.primaryActionLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF131C26),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: phaseColor.withValues(alpha: 0.24),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    height: 52,
                    width: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: phaseColor.withValues(alpha: 0.14),
                    ),
                    child: Text(
                      formatDate(cycle.openAt) == '-'
                          ? '#${cycle.cycleNumber}'
                          : formatDate(cycle.openAt).substring(0, 2),
                      style: TextStyle(
                        color: phaseColor,
                        fontSize: 13,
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
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.68),
                            fontSize: 11.2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Cycle #${cycle.cycleNumber}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.4,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _MiniChip(
                              label: phaseLabel,
                              color: phaseColor,
                            ),
                            _MiniChip(
                              label: statusLabel,
                              color: statusColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.56),
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _TileInfo(
                      label: 'Cotisation',
                      value: '${formatAmount(cycle.contributionAmount)} FCFA',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _TileInfo(
                      label: 'Bénéficiaire',
                      value: cycle.beneficiaryName.isEmpty
                          ? 'Non défini'
                          : cycle.beneficiaryName,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _TileInfo(
                      label: 'Ouverture',
                      value: formatDate(cycle.openAt),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _TileInfo(
                      label: 'Clôture',
                      value: formatDate(cycle.closeAt),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberContributionTile extends StatelessWidget {
  final GroupContributionOverviewMember member;
  final String stateLabel;
  final Color stateColor;
  final String Function(int value) formatAmount;
  final String Function(DateTime? value) formatDate;
  final String Function(String role) prettyRole;
  final int? paidAmountOverride;
  final int? remainingAmountOverride;
  final int? expectedAmountOverride;

  const _MemberContributionTile({
    required this.member,
    required this.stateLabel,
    required this.stateColor,
    required this.formatAmount,
    required this.formatDate,
    required this.prettyRole,
    this.paidAmountOverride,
    this.remainingAmountOverride,
    this.expectedAmountOverride,
  });

  @override
  Widget build(BuildContext context) {
    final paidAmount = paidAmountOverride ?? member.contribution?.amount ?? 0;
    final expectedAmount = expectedAmountOverride ?? 0;
    final remainingAmount = remainingAmountOverride ??
        ((expectedAmount - paidAmount) < 0 ? 0 : (expectedAmount - paidAmount));

    final hasContribution = member.contribution != null || paidAmount > 0;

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
            height: 42,
            width: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: stateColor.withValues(alpha: 0.14),
            ),
            child: Icon(
              paidAmount > 0
                  ? Icons.payments_rounded
                  : Icons.person_outline_rounded,
              color: stateColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Payé : ${formatAmount(paidAmount)} FCFA',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 11.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Restant : ${formatAmount(remainingAmount)} FCFA',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: remainingAmount <= 0
                        ? const Color(0xFF16C47F)
                        : const Color(0xFFFFB020),
                    fontSize: 11.1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (hasContribution &&
                    member.contribution?.confirmedAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Dernier paiement : ${formatDate(member.contribution!.confirmedAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.76),
                      fontSize: 10.9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: _MiniChip(
              label: stateLabel,
              color: stateColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniChip({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: 0.24),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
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

class _TileInfo extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _TileInfo({
    required this.label,
    required this.value,
    this.valueColor,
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
            style: TextStyle(
              color: valueColor ?? Colors.white,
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

class _EmptyOverviewCard extends StatelessWidget {
  const _EmptyOverviewCard();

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
              Icons.payments_outlined,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Aucune cotisation disponible',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 14.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Aucun cycle de cotisation n’est encore visible pour ce groupe.',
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
