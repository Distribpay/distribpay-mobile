import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/core/api/api_exception.dart';

import '../../data/models/group_contribution_model.dart';
import '../../data/models/group_cycle_model.dart';
import '../../data/repositories/group_repository.dart';
import '../../data/services/group_api_service.dart';
import 'group_contributions_state.dart';

class GroupContributionsParams {
  final String token;
  final String groupId;
  final String? cycleId;
  final String? myRole;

  const GroupContributionsParams({
    required this.token,
    required this.groupId,
    this.cycleId,
    this.myRole,
  });

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is GroupContributionsParams &&
            runtimeType == other.runtimeType &&
            token == other.token &&
            groupId == other.groupId &&
            cycleId == other.cycleId &&
            myRole == other.myRole;
  }

  @override
  int get hashCode => Object.hash(token, groupId, cycleId, myRole);
}

final groupContributionsProvider = StateNotifierProvider.autoDispose.family<
    GroupContributionsNotifier,
    GroupContributionsState,
    GroupContributionsParams>(
  (ref, params) => GroupContributionsNotifier(
    repository: GroupRepository(GroupApiService()),
    token: params.token,
    groupId: params.groupId,
    cycleId: params.cycleId,
    myRole: params.myRole,
  )..load(),
);

class GroupContributionsNotifier
    extends StateNotifier<GroupContributionsState> {
  final GroupRepository repository;
  final String token;
  final String groupId;
  final String? cycleId;
  final String? myRole;

  GroupContributionsNotifier({
    required this.repository,
    required this.token,
    required this.groupId,
    required this.cycleId,
    required this.myRole,
  }) : super(const GroupContributionsState.initial());

  String _safeNullableText(String? value, {String fallback = ''}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  bool get canReleaseFundsByRole {
    final role = _safeNullableText(myRole, fallback: '').toUpperCase();
    return role == 'ADMIN' || role == 'SECRETARY';
  }

  String cleanError(Object e) {
    if (e is ApiException) {
      final code = (e.code ?? '').trim().toUpperCase();
      final message = e.message.trim();

      switch (code) {
        case 'KYC_LOCKED':
        case 'KYC_REQUIRED':
          return '__KYC_REQUIRED__';

        case 'UNAUTHENTICATED':
          return 'Votre session a expiré. Veuillez vous reconnecter.';

        case 'FORBIDDEN':
        case 'ACCESS_DENIED':
          return 'Vous n’avez pas accès aux cotisations de ce groupe.';

        case 'ONLY_ADMIN_OR_SECRETARY_CAN_RELEASE':
        case 'INSUFFICIENT_ROLE_FOR_RELEASE':
          return 'Seuls l’administrateur et le secrétaire peuvent débloquer les fonds.';

        case 'GROUP_NOT_FOUND':
          return 'Ce groupe est introuvable.';

        case 'CYCLE_NOT_FOUND':
          return 'Ce cycle est introuvable.';

        case 'INSUFFICIENT_FUNDS':
        case 'INSUFFICIENT_FUNDS_OR_ALREADY_RESERVED':
          return 'Solde insuffisant sur votre compte DistribPay.';

        case 'INSUFFICIENT_GROUP_FUNDS':
          return 'Les fonds du groupe sont insuffisants pour ce déblocage.';

        case 'CYCLE_NOT_ACCEPTING_CONTRIBUTIONS':
          return 'Ce cycle n’accepte plus de cotisations.';

        case 'CONTRIBUTION_ALREADY_EXISTS':
          return 'Votre cotisation pour ce cycle existe déjà.';

        case 'GROUP_NOT_ACTIVE':
          return 'Le groupe doit être actif pour payer une cotisation.';

        case 'NOT_MEMBER':
          return 'Vous n’êtes pas membre actif de ce groupe.';

        case 'CYCLE_NOT_READY':
        case 'CYCLE_NOT_RELEASABLE':
          return 'Le cycle n’est pas encore prêt pour le déblocage.';

        case 'CYCLE_ALREADY_RELEASED':
          return 'Les fonds de ce cycle ont déjà été débloqués.';

        case 'CYCLE_RELEASE_ALREADY_RUNNING':
          return 'Le déblocage de ce cycle est déjà en cours.';

        case 'GROUP_CYCLE_RELEASE_FAILED':
        case 'CYCLE_RELEASE_FAILED':
          return 'Impossible de débloquer les fonds de ce cycle.';
      }

      if (message.isNotEmpty) return message;
    }

    final raw = e.toString().replaceFirst('Exception: ', '').trim();
    return raw.isEmpty ? 'Impossible de charger les cotisations.' : raw;
  }

  String statusOf(GroupContributionModel item) {
    return _safeNullableText(item.status, fallback: 'PENDING').toUpperCase();
  }

  bool isPaidStatus(String status) {
    final value = status.trim().toUpperCase();
    return value == 'CONFIRMED' || value == 'PAID';
  }

  bool isPendingStatus(String status) {
    return status.trim().toUpperCase() == 'PENDING';
  }

  bool isRejectedStatus(String status) {
    final value = status.trim().toUpperCase();
    return value == 'REJECTED' || value == 'CANCELLED';
  }

  int pendingCount() {
    return state.contributions
        .where((item) => isPendingStatus(statusOf(item)))
        .length;
  }

  int paidCount() {
    return state.contributions
        .where((item) => isPaidStatus(statusOf(item)))
        .length;
  }

  int rejectedCount() {
    return state.contributions
        .where((item) => isRejectedStatus(statusOf(item)))
        .length;
  }

  GroupContributionModel? myContribution() {
    for (final item in state.contributions) {
      if (item.isMine) return item;
    }
    return null;
  }

  bool get hasPaidMine {
    final mine = myContribution();
    if (mine == null) return false;
    return isPaidStatus(mine.status);
  }

  List<GroupContributionModel> pendingItems() {
    return state.contributions
        .where((item) => isPendingStatus(statusOf(item)))
        .toList();
  }

  List<GroupContributionModel> summaryItems() {
    return [...state.contributions]..sort((a, b) {
        final aTime =
            (a.paidAt ?? a.createdAt ?? a.dueDate)?.millisecondsSinceEpoch ?? 0;
        final bTime =
            (b.paidAt ?? b.createdAt ?? b.dueDate)?.millisecondsSinceEpoch ?? 0;
        return bTime.compareTo(aTime);
      });
  }

  List<GroupContributionModel> visibleItems() {
    if (state.selectedTab == 'SUMMARY') {
      return summaryItems();
    }
    return pendingItems();
  }

  void setTab(String value) {
    if (state.selectedTab == value) return;
    state = state.copyWith(selectedTab: value);
  }

  GroupCycleModel? _pickCurrentCycle(List<GroupCycleModel> cycles) {
    if (cycles.isEmpty) return null;

    for (final item in cycles) {
      if (_safeNullableText(item.status).toUpperCase() == 'OPEN') {
        return item;
      }
    }

    for (final item in cycles) {
      if (_safeNullableText(item.status).toUpperCase() == 'READY') {
        return item;
      }
    }

    for (final item in cycles) {
      if (_safeNullableText(item.status).toUpperCase() == 'RELEASING') {
        return item;
      }
    }

    return null;
  }

  Future<GroupCycleModel?> _loadCurrentCycle() async {
    final cycles = await repository.getCycles(
      token: token,
      groupId: groupId,
    );

    if (cycles.isEmpty) return null;

    if (cycleId != null && cycleId!.trim().isNotEmpty) {
      for (final item in cycles) {
        if (item.cycleId.trim().toUpperCase() ==
            cycleId!.trim().toUpperCase()) {
          return item;
        }
      }

      throw Exception('Cycle introuvable.');
    }

    return _pickCurrentCycle(cycles);
  }

  Future<void> load() async {
    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      final currentCycle = await _loadCurrentCycle();

      if (currentCycle == null) {
        state = state.copyWith(
          loading: false,
          cycle: null,
          contributions: const <GroupContributionModel>[],
          clearError: true,
        );
        return;
      }

      final contributions = await repository.getContributions(
        token: token,
        groupId: groupId,
        cycleId: currentCycle.cycleId,
      );

      final sorted = [...contributions]..sort((a, b) {
          final aTime =
              (a.paidAt ?? a.createdAt ?? a.dueDate)?.millisecondsSinceEpoch ??
                  0;
          final bTime =
              (b.paidAt ?? b.createdAt ?? b.dueDate)?.millisecondsSinceEpoch ??
                  0;
          return aTime.compareTo(bTime);
        });

      state = state.copyWith(
        loading: false,
        cycle: currentCycle,
        contributions: sorted,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: cleanError(e),
      );
    }
  }

  Future<void> refresh() async {
    await load();
  }

  Future<void> payMyContribution({
    required String pin,
    required int amount,
  }) async {
    if (state.paying) return;

    final currentCycle = state.cycle;
    if (currentCycle == null) {
      throw Exception('Aucun cycle disponible pour cette cotisation.');
    }

    if (pin.trim().isEmpty) {
      throw Exception('Veuillez entrer votre code PIN.');
    }

    if (amount <= 0) {
      throw Exception('Montant de cotisation invalide.');
    }

    state = state.copyWith(
      paying: true,
      clearError: true,
    );

    try {
      await repository.payContribution(
        token: token,
        groupId: groupId,
        cycleId: currentCycle.cycleId,
        amount: amount,
        pin: pin.trim(),
      );

      state = state.copyWith(
        paying: false,
      );

      await load();
    } catch (e) {
      state = state.copyWith(
        paying: false,
        error: cleanError(e),
      );
      rethrow;
    }
  }

  Future<void> releaseCurrentCycle() async {
    if (state.paying) return;

    if (!canReleaseFundsByRole) {
      throw Exception(
        'Seuls l’administrateur et le secrétaire peuvent débloquer les fonds.',
      );
    }

    final currentCycle = state.cycle;
    if (currentCycle == null) {
      throw Exception('Aucun cycle disponible pour le déblocage.');
    }

    final cycleStatus = _safeNullableText(
      currentCycle.status,
      fallback: '',
    ).toUpperCase();

    if (cycleStatus != 'READY') {
      throw Exception('Ce cycle n’est pas encore prêt pour le déblocage.');
    }

    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      await repository.releaseCycleFunds(
        token: token,
        groupId: groupId,
        cycleId: currentCycle.cycleId,
      );

      await load();
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: cleanError(e),
      );
      rethrow;
    }
  }
}
