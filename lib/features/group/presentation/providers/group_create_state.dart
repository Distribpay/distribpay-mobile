class GroupCreateState {
  final String groupType;
  final DateTime? payoutDate;
  final bool submitting;

  final String name;
  final String description;
  final String maxMembers;
  final String contributionAmount;
  final String payoutAmount;

  const GroupCreateState({
    this.groupType = 'TONTINE',
    this.payoutDate,
    this.submitting = false,
    this.name = '',
    this.description = '',
    this.maxMembers = '10',
    this.contributionAmount = '1000',
    this.payoutAmount = '10000',
  });

  GroupCreateState copyWith({
    String? groupType,
    DateTime? payoutDate,
    bool clearPayoutDate = false,
    bool? submitting,
    String? name,
    String? description,
    String? maxMembers,
    String? contributionAmount,
    String? payoutAmount,
  }) {
    return GroupCreateState(
      groupType: groupType ?? this.groupType,
      payoutDate: clearPayoutDate ? null : (payoutDate ?? this.payoutDate),
      submitting: submitting ?? this.submitting,
      name: name ?? this.name,
      description: description ?? this.description,
      maxMembers: maxMembers ?? this.maxMembers,
      contributionAmount: contributionAmount ?? this.contributionAmount,
      payoutAmount: payoutAmount ?? this.payoutAmount,
    );
  }
}
