import '../../data/models/group_advance_model.dart';

class GroupAdvancesState {
  final bool loading;
  final String? error;
  final List<GroupAdvanceModel> advances;
  final String statusFilter;

  const GroupAdvancesState({
    this.loading = true,
    this.error,
    this.advances = const <GroupAdvanceModel>[],
    this.statusFilter = 'ALL',
  });

  GroupAdvancesState copyWith({
    bool? loading,
    String? error,
    bool clearError = false,
    List<GroupAdvanceModel>? advances,
    String? statusFilter,
  }) {
    return GroupAdvancesState(
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      advances: advances ?? this.advances,
      statusFilter: statusFilter ?? this.statusFilter,
    );
  }
}
