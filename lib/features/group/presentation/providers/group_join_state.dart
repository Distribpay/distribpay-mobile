class GroupJoinState {
  final bool submitting;
  final bool previewLoading;
  final String? previewError;
  final Map<String, dynamic>? invitePreview;

  final bool acceptRules;
  final bool acceptUsagePolicy;
  final bool acceptCodeOfConduct;
  final bool acceptSanctions;
  final bool acceptExitProcedure;
  final bool acceptExclusionProcedure;

  const GroupJoinState({
    this.submitting = false,
    this.previewLoading = false,
    this.previewError,
    this.invitePreview,
    this.acceptRules = false,
    this.acceptUsagePolicy = false,
    this.acceptCodeOfConduct = false,
    this.acceptSanctions = false,
    this.acceptExitProcedure = false,
    this.acceptExclusionProcedure = false,
  });

  bool get acceptanceRequired {
    return invitePreview?['rules']?['acceptanceRequiredToJoin'] == true ||
        invitePreview?['acceptanceRequiredToJoin'] == true;
  }

  bool get allPoliciesAccepted {
    return acceptRules &&
        acceptUsagePolicy &&
        acceptCodeOfConduct &&
        acceptSanctions &&
        acceptExitProcedure &&
        acceptExclusionProcedure;
  }

  bool get previewJoinable {
    return invitePreview?['isJoinable'] == true ||
        invitePreview?['joinable'] == true;
  }

  GroupJoinState copyWith({
    bool? submitting,
    bool? previewLoading,
    String? previewError,
    bool clearPreviewError = false,
    Map<String, dynamic>? invitePreview,
    bool clearInvitePreview = false,
    bool? acceptRules,
    bool? acceptUsagePolicy,
    bool? acceptCodeOfConduct,
    bool? acceptSanctions,
    bool? acceptExitProcedure,
    bool? acceptExclusionProcedure,
  }) {
    return GroupJoinState(
      submitting: submitting ?? this.submitting,
      previewLoading: previewLoading ?? this.previewLoading,
      previewError:
          clearPreviewError ? null : (previewError ?? this.previewError),
      invitePreview:
          clearInvitePreview ? null : (invitePreview ?? this.invitePreview),
      acceptRules: acceptRules ?? this.acceptRules,
      acceptUsagePolicy: acceptUsagePolicy ?? this.acceptUsagePolicy,
      acceptCodeOfConduct: acceptCodeOfConduct ?? this.acceptCodeOfConduct,
      acceptSanctions: acceptSanctions ?? this.acceptSanctions,
      acceptExitProcedure: acceptExitProcedure ?? this.acceptExitProcedure,
      acceptExclusionProcedure:
          acceptExclusionProcedure ?? this.acceptExclusionProcedure,
    );
  }

  GroupJoinState resetPreviewAndPolicies() {
    return copyWith(
      clearPreviewError: true,
      clearInvitePreview: true,
      acceptRules: false,
      acceptUsagePolicy: false,
      acceptCodeOfConduct: false,
      acceptSanctions: false,
      acceptExitProcedure: false,
      acceptExclusionProcedure: false,
    );
  }
}
