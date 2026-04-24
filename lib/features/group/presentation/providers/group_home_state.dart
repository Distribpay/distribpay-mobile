import '../../data/models/group_model.dart';

class GroupHomeState {
  final bool isLoading;
  final String? error;
  final String? token;
  final bool isKycApproved;
  final String kycStatus;
  final List<GroupModel> groups;

  const GroupHomeState({
    required this.isLoading,
    required this.error,
    required this.token,
    required this.isKycApproved,
    required this.kycStatus,
    required this.groups,
  });

  factory GroupHomeState.initial() {
    return const GroupHomeState(
      isLoading: true,
      error: null,
      token: null,
      isKycApproved: false,
      kycStatus: 'none',
      groups: <GroupModel>[],
    );
  }

  GroupHomeState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
    String? token,
    bool? isKycApproved,
    String? kycStatus,
    List<GroupModel>? groups,
  }) {
    return GroupHomeState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      token: token ?? this.token,
      isKycApproved: isKycApproved ?? this.isKycApproved,
      kycStatus: kycStatus ?? this.kycStatus,
      groups: groups ?? this.groups,
    );
  }
}
