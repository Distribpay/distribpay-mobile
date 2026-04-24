class GroupMembersState {
  final bool loading;
  final String? error;
  final Map<String, dynamic>? groupData;
  final List<Map<String, dynamic>> members;
  final Map<String, dynamic>? invite;
  final String shareInviteLink;
  final bool copyingLink;
  final bool updatingRole;

  const GroupMembersState({
    this.loading = true,
    this.error,
    this.groupData,
    this.members = const <Map<String, dynamic>>[],
    this.invite,
    this.shareInviteLink = '',
    this.copyingLink = false,
    this.updatingRole = false,
  });

  GroupMembersState copyWith({
    bool? loading,
    String? error,
    bool clearError = false,
    Map<String, dynamic>? groupData,
    bool clearGroupData = false,
    List<Map<String, dynamic>>? members,
    Map<String, dynamic>? invite,
    bool clearInvite = false,
    String? shareInviteLink,
    bool? copyingLink,
    bool? updatingRole,
  }) {
    return GroupMembersState(
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      groupData: clearGroupData ? null : (groupData ?? this.groupData),
      members: members ?? this.members,
      invite: clearInvite ? null : (invite ?? this.invite),
      shareInviteLink: shareInviteLink ?? this.shareInviteLink,
      copyingLink: copyingLink ?? this.copyingLink,
      updatingRole: updatingRole ?? this.updatingRole,
    );
  }
}
