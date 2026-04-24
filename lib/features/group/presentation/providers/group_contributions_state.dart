import '../../data/models/group_contribution_model.dart';
import '../../data/models/group_cycle_model.dart';

class GroupContributionsState {
  final bool loading;
  final bool paying;
  final String? error;

  final GroupCycleModel? cycle;
  final List<GroupContributionModel> contributions;

  final String selectedTab;

  const GroupContributionsState({
    required this.loading,
    required this.paying,
    required this.error,
    required this.cycle,
    required this.contributions,
    required this.selectedTab,
  });

  const GroupContributionsState.initial()
      : loading = true,
        paying = false,
        error = null,
        cycle = null,
        contributions = const <GroupContributionModel>[],
        selectedTab = 'PENDING';

  GroupContributionsState copyWith({
    bool? loading,
    bool? paying,
    String? error,
    bool clearError = false,
    GroupCycleModel? cycle,
    bool clearCycle = false,
    List<GroupContributionModel>? contributions,
    String? selectedTab,
  }) {
    return GroupContributionsState(
      loading: loading ?? this.loading,
      paying: paying ?? this.paying,
      error: clearError ? null : (error ?? this.error),
      cycle: clearCycle ? null : (cycle ?? this.cycle),
      contributions: contributions ?? this.contributions,
      selectedTab: selectedTab ?? this.selectedTab,
    );
  }
}
