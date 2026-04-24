import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/core/api/api_exception.dart';

import '../../data/models/group_contribution_overview_model.dart';
import '../../data/repositories/group_repository.dart';
import '../../data/services/group_api_service.dart';

class GroupContributionOverviewParams {
  final String token;
  final String groupId;

  const GroupContributionOverviewParams({
    required this.token,
    required this.groupId,
  });

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is GroupContributionOverviewParams &&
            runtimeType == other.runtimeType &&
            token == other.token &&
            groupId == other.groupId;
  }

  @override
  int get hashCode => Object.hash(token, groupId);
}

class GroupContributionOverviewState {
  final bool loading;
  final String? error;
  final GroupContributionOverviewModel? overview;

  const GroupContributionOverviewState({
    required this.loading,
    required this.error,
    required this.overview,
  });

  const GroupContributionOverviewState.initial()
      : loading = false,
        error = null,
        overview = null;

  GroupContributionOverviewState copyWith({
    bool? loading,
    String? error,
    GroupContributionOverviewModel? overview,
    bool clearError = false,
  }) {
    return GroupContributionOverviewState(
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      overview: overview ?? this.overview,
    );
  }
}

final groupContributionOverviewProvider = StateNotifierProvider.autoDispose
    .family<GroupContributionOverviewNotifier, GroupContributionOverviewState,
        GroupContributionOverviewParams>(
  (ref, params) => GroupContributionOverviewNotifier(
    repository: GroupRepository(GroupApiService()),
    token: params.token,
    groupId: params.groupId,
  )..load(),
);

class GroupContributionOverviewNotifier
    extends StateNotifier<GroupContributionOverviewState> {
  final GroupRepository repository;
  final String token;
  final String groupId;

  GroupContributionOverviewNotifier({
    required this.repository,
    required this.token,
    required this.groupId,
  }) : super(const GroupContributionOverviewState.initial());

  String cleanError(Object e) {
    if (e is ApiException) {
      final code = (e.code ?? '').trim().toUpperCase();
      final message = e.message.trim();

      switch (code) {
        case 'UNAUTHENTICATED':
          return 'Votre session a expiré. Veuillez vous reconnecter.';
        case 'FORBIDDEN':
        case 'ACCESS_DENIED':
          return 'Vous n’avez pas accès à cet aperçu.';
        case 'GROUP_NOT_FOUND':
          return 'Ce groupe est introuvable.';
      }

      if (message.isNotEmpty) return message;
    }

    final raw = e.toString().replaceFirst('Exception: ', '').trim();
    return raw.isEmpty
        ? 'Impossible de charger l’aperçu des cotisations.'
        : raw;
  }

  Future<void> load() async {
    if (!mounted) return;

    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      final result = await repository.getContributionOverview(
        token: token,
        groupId: groupId,
      );

      if (!mounted) return;

      state = state.copyWith(
        loading: false,
        overview: result,
      );
    } catch (e) {
      if (!mounted) return;

      state = state.copyWith(
        loading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> refresh() async {
    await load();
  }
}
