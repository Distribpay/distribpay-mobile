import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:distribpay/core/api/api_exception.dart';

import '../../data/models/group_cycle_model.dart';
import '../../data/repositories/group_repository.dart';
import '../../data/services/group_api_service.dart';
import 'group_cycles_state.dart';

class GroupCyclesParams {
  final String token;
  final String groupId;

  const GroupCyclesParams({
    required this.token,
    required this.groupId,
  });

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is GroupCyclesParams &&
            runtimeType == other.runtimeType &&
            token == other.token &&
            groupId == other.groupId;
  }

  @override
  int get hashCode => Object.hash(token, groupId);
}

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  return GroupRepository(GroupApiService());
});

final groupCyclesProvider = StateNotifierProvider.autoDispose
    .family<GroupCyclesNotifier, GroupCyclesState, GroupCyclesParams>(
  (ref, params) => GroupCyclesNotifier(
    repository: ref.read(groupRepositoryProvider),
    token: params.token,
    groupId: params.groupId,
  )..load(),
);

class GroupCyclesNotifier extends StateNotifier<GroupCyclesState> {
  final GroupRepository repository;
  final String token;
  final String groupId;

  String? _releasingCycleId;

  GroupCyclesNotifier({
    required this.repository,
    required this.token,
    required this.groupId,
  }) : super(const GroupCyclesState.initial());

  int _asInt(num? value) => (value ?? 0).round();

  String _safeUpper(String? value, {String fallback = ''}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v.toUpperCase();
  }

  String? _extractErrorCode(Object error) {
    if (error is ApiException) {
      final code = (error.code ?? '').trim().toUpperCase();
      if (code.isNotEmpty) return code;
    }

    final raw = error.toString().toUpperCase();

    if (raw.contains('KYC_LOCKED')) return 'KYC_LOCKED';
    if (raw.contains('KYC_REQUIRED')) return 'KYC_REQUIRED';
    if (raw.contains('UNAUTHENTICATED')) return 'UNAUTHENTICATED';
    if (raw.contains('FORBIDDEN')) return 'FORBIDDEN';
    if (raw.contains('CYCLE_NOT_FOUND')) return 'CYCLE_NOT_FOUND';
    if (raw.contains('GROUP_NOT_FOUND')) return 'GROUP_NOT_FOUND';
    if (raw.contains('CYCLE_NOT_RELEASABLE')) return 'CYCLE_NOT_RELEASABLE';
    if (raw.contains('CYCLE_ALREADY_RELEASED')) {
      return 'CYCLE_ALREADY_RELEASED';
    }
    if (raw.contains('INSUFFICIENT_GROUP_FUNDS')) {
      return 'INSUFFICIENT_GROUP_FUNDS';
    }
    if (raw.contains('GROUP_NOT_ACTIVE')) return 'GROUP_NOT_ACTIVE';

    return null;
  }

  String cleanError(Object error) {
    final code = _extractErrorCode(error);

    switch (code) {
      case 'KYC_LOCKED':
      case 'KYC_REQUIRED':
        return 'Vérification d’identité requise';
      case 'UNAUTHENTICATED':
        return 'Votre session a expiré. Veuillez vous reconnecter.';
      case 'FORBIDDEN':
        return 'Seul l’administrateur peut effectuer cette action.';
      case 'GROUP_NOT_FOUND':
        return 'Groupe introuvable.';
      case 'CYCLE_NOT_FOUND':
        return 'Cycle introuvable.';
      case 'CYCLE_NOT_RELEASABLE':
        return 'Ce cycle ne peut pas être débloqué maintenant.';
      case 'CYCLE_ALREADY_RELEASED':
        return 'Les fonds de ce cycle ont déjà été débloqués.';
      case 'INSUFFICIENT_GROUP_FUNDS':
        return 'Le solde du groupe est insuffisant.';
      case 'GROUP_NOT_ACTIVE':
        return 'Le groupe doit être actif pour effectuer cette action.';
    }

    if (error is ApiException) {
      final message = error.message.trim();
      if (message.isNotEmpty) return message;
    }

    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    return raw.isEmpty ? 'Une erreur est survenue.' : raw;
  }

  String _sanitizeErrorMessage(Object error) {
    return cleanError(error);
  }

  List<GroupCycleModel> _sortedCycles() {
    final sorted = [...state.cycles];

    sorted.sort((a, b) {
      final aNumber = a.cycleNumber;
      final bNumber = b.cycleNumber;

      if (aNumber != bNumber) {
        return bNumber.compareTo(aNumber);
      }

      final aOpenAt = a.openAt?.millisecondsSinceEpoch ?? 0;
      final bOpenAt = b.openAt?.millisecondsSinceEpoch ?? 0;

      if (aOpenAt != bOpenAt) {
        return bOpenAt.compareTo(aOpenAt);
      }

      final aCreatedAt = a.createdAt?.millisecondsSinceEpoch ?? 0;
      final bCreatedAt = b.createdAt?.millisecondsSinceEpoch ?? 0;

      return bCreatedAt.compareTo(aCreatedAt);
    });

    return sorted;
  }

  Future<void> load() async {
    state = state.copyWith(
      loading: true,
      clearError: true,
      clearKycErrorCode: true,
    );

    try {
      final List<GroupCycleModel> result = await repository.getCycles(
        token: token,
        groupId: groupId,
      );

      state = state.copyWith(
        loading: false,
        cycles: result,
        clearError: true,
        clearKycErrorCode: true,
      );
    } catch (e) {
      final detectedCode = _extractErrorCode(e);

      if (detectedCode == 'KYC_LOCKED' || detectedCode == 'KYC_REQUIRED') {
        state = state.copyWith(
          loading: false,
          kycErrorCode: detectedCode,
          clearError: true,
        );
        return;
      }

      state = state.copyWith(
        loading: false,
        error: _sanitizeErrorMessage(e),
        clearKycErrorCode: true,
      );
    }
  }

  Future<void> updateCycleDates({
    required String cycleId,
    DateTime? openAt,
    DateTime? closeAt,
  }) async {
    await repository.updateCycle(
      token: token,
      groupId: groupId,
      cycleId: cycleId,
      openAt: openAt,
      closeAt: closeAt,
    );

    await load();
  }

  Future<void> configureTontine({
    required DateTime startDate,
    required DateTime endDate,
    String? firstBeneficiaryUserId,
    List<String>? beneficiaryOrderUserIds,
    String? rotationType,
    String? releaseMode,
    int? cycleCount,
    int? contributionAmount,
    int? payoutAmountPerCycle,
    bool? autoDisbursementEnabled,
    bool? allowAdminToChangePayoutDate,
    int? adminCommissionValue,
    String? adminCommissionType,
    List<int>? reminderDaysBefore,
    bool scheduleConfigured = true,
  }) async {
    state = state.copyWith(
      loading: true,
      clearError: true,
      clearKycErrorCode: true,
    );

    try {
      await repository.configureTontine(
        token: token,
        groupId: groupId,
        startDate: startDate,
        endDate: endDate,
        firstBeneficiaryUserId: firstBeneficiaryUserId,
        beneficiaryOrderUserIds: beneficiaryOrderUserIds,
        rotationType: rotationType,
        releaseMode: releaseMode,
        cycleCount: cycleCount,
        contributionAmount: contributionAmount,
        payoutAmountPerCycle: payoutAmountPerCycle,
        autoDisbursementEnabled: autoDisbursementEnabled,
        allowAdminToChangePayoutDate: allowAdminToChangePayoutDate,
        adminCommissionValue: adminCommissionValue,
        adminCommissionType: adminCommissionType,
        reminderDaysBefore: reminderDaysBefore,
        scheduleConfigured: scheduleConfigured,
      );

      await load();
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: _sanitizeErrorMessage(e),
      );
      rethrow;
    }
  }

  bool canReleaseCycle(GroupCycleModel cycle, String myRole) {
    return _safeUpper(cycle.status) == 'READY' &&
        _safeUpper(cycle.releaseMode) == 'MANUAL' &&
        _safeUpper(myRole) == 'ADMIN';
  }

  bool isReleasingCycle(String cycleId) {
    return _safeUpper(_releasingCycleId) == _safeUpper(cycleId);
  }

  Future<void> releaseCycle({
    required String cycleId,
  }) async {
    if (_releasingCycleId != null) return;

    _releasingCycleId = cycleId;
    state = state.copyWith(
      clearError: true,
      clearKycErrorCode: true,
    );

    try {
      await repository.releaseCycle(
        token: token,
        cycleId: cycleId,
      );

      _releasingCycleId = null;
      await load();
    } catch (e) {
      _releasingCycleId = null;

      state = state.copyWith(
        loading: false,
        error: cleanError(e),
      );
      rethrow;
    }
  }

  void setStatusFilter(String value) {
    state = state.copyWith(statusFilter: value);
  }

  List<GroupCycleModel> filteredCycles() {
    final sorted = _sortedCycles();

    if (state.statusFilter == 'ALL') return sorted;

    return sorted
        .where((c) => _safeUpper(c.status) == state.statusFilter)
        .toList();
  }

  GroupCycleModel? featuredCycle() {
    final sorted = _sortedCycles();

    if (sorted.isEmpty) return null;

    for (final cycle in sorted) {
      if (_safeUpper(cycle.status) == 'OPEN') return cycle;
    }

    for (final cycle in sorted) {
      if (_safeUpper(cycle.status) == 'READY') return cycle;
    }

    for (final cycle in sorted) {
      if (_safeUpper(cycle.status) == 'RELEASING') return cycle;
    }

    for (final cycle in sorted) {
      if (_safeUpper(cycle.status) == 'RELEASED') return cycle;
    }

    return sorted.first;
  }

  int openCount() {
    return state.cycles.where((c) => _safeUpper(c.status) == 'OPEN').length;
  }

  int readyCount() {
    return state.cycles.where((c) => _safeUpper(c.status) == 'READY').length;
  }

  int releasedCount() {
    return state.cycles.where((c) => _safeUpper(c.status) == 'RELEASED').length;
  }

  int totalExpected() {
    return state.cycles.fold<int>(
      0,
      (sum, item) => sum + _asInt(item.totalExpectedAmount),
    );
  }

  int totalCollected() {
    return state.cycles.fold<int>(
      0,
      (sum, item) => sum + _asInt(item.totalCollectedAmount),
    );
  }

  double globalProgress() {
    final expected = totalExpected();
    if (expected <= 0) return 0;
    return (totalCollected() / expected).clamp(0.0, 1.0);
  }
}
