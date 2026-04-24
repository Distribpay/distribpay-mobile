import '../../data/models/group_cycle_model.dart';

class GroupCyclesState {
  final bool loading;
  final String? error;
  final String? kycErrorCode;
  final List<GroupCycleModel> cycles;
  final String statusFilter;

  const GroupCyclesState({
    required this.loading,
    required this.error,
    required this.kycErrorCode,
    required this.cycles,
    required this.statusFilter,
  });

  const GroupCyclesState.initial()
      : loading = true,
        error = null,
        kycErrorCode = null,
        cycles = const <GroupCycleModel>[],
        statusFilter = 'ALL';

  bool get hasKycBlock => kycErrorCode != null;

  GroupCyclesState copyWith({
    bool? loading,
    String? error,
    bool clearError = false,
    String? kycErrorCode,
    bool clearKycErrorCode = false,
    List<GroupCycleModel>? cycles,
    String? statusFilter,
  }) {
    return GroupCyclesState(
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      kycErrorCode:
          clearKycErrorCode ? null : (kycErrorCode ?? this.kycErrorCode),
      cycles: cycles ?? this.cycles,
      statusFilter: statusFilter ?? this.statusFilter,
    );
  }
}
