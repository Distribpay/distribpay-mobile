import '../models/group_advance_model.dart';
import '../models/group_contribution_model.dart';
import '../models/group_contribution_overview_model.dart';
import '../models/group_cycle_model.dart';
import '../models/group_model.dart';
import '../services/group_api_service.dart';

class GroupRepository {
  final GroupApiService api;

  GroupRepository(this.api);

  Future<List<GroupCycleModel>> getCycles({
    required String token,
    required String groupId,
  }) {
    return api.getGroupCycles(
      token: token,
      groupId: groupId,
    );
  }

  Future<GroupCycleModel> updateCycle({
    required String token,
    required String groupId,
    required String cycleId,
    DateTime? openAt,
    DateTime? closeAt,
  }) {
    return api.updateGroupCycle(
      token: token,
      groupId: groupId,
      cycleId: cycleId,
      openAt: openAt,
      closeAt: closeAt,
    );
  }

  Future<GroupCycleModel> releaseCycleFunds({
    required String token,
    required String groupId,
    required String cycleId,
  }) {
    return api.releaseCycleFunds(
      token: token,
      groupId: groupId,
      cycleId: cycleId,
    );
  }

  Future<Map<String, dynamic>> releaseCycle({
    required String token,
    required String cycleId,
  }) {
    return api.releaseCycle(
      token: token,
      cycleId: cycleId,
    );
  }

  Future<Map<String, dynamic>> configureTontine({
    required String token,
    required String groupId,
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
    int? distribPayFeePercent,
    List<int>? reminderDaysBefore,
    bool scheduleConfigured = true,
  }) {
    return api.configureTontine(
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
      distribPayFeePercent: distribPayFeePercent,
      reminderDaysBefore: reminderDaysBefore,
      scheduleConfigured: scheduleConfigured,
    );
  }

  Future<List<GroupContributionModel>> getContributions({
    required String token,
    required String groupId,
    required String cycleId,
  }) {
    return api.getCycleContributions(
      token: token,
      groupId: groupId,
      cycleId: cycleId,
    );
  }

  Future<GroupContributionOverviewModel> getContributionOverview({
    required String token,
    required String groupId,
  }) {
    return api.getContributionOverview(
      token: token,
      groupId: groupId,
    );
  }

  Future<GroupContributionModel> declareContribution({
    required String token,
    required String groupId,
    required String cycleId,
    required int amount,
    required String channel,
    String? transactionReference,
  }) {
    return api.declareContribution(
      token: token,
      groupId: groupId,
      cycleId: cycleId,
      amount: amount,
      channel: channel,
      transactionReference: transactionReference,
    );
  }

  Future<GroupContributionModel> confirmContribution({
    required String token,
    required String contributionId,
  }) {
    return api.confirmContribution(
      token: token,
      contributionId: contributionId,
    );
  }

  Future<GroupContributionModel> rejectContribution({
    required String token,
    required String contributionId,
    required String reason,
  }) {
    return api.rejectContribution(
      token: token,
      contributionId: contributionId,
      reason: reason,
    );
  }

  Future<GroupContributionModel> cancelContribution({
    required String token,
    required String contributionId,
    String? reason,
  }) {
    return api.cancelContribution(
      token: token,
      contributionId: contributionId,
      reason: reason,
    );
  }

  Future<GroupContributionModel> payContribution({
    required String token,
    required String groupId,
    required String cycleId,
    required int amount,
    required String pin,
  }) {
    return api.payContribution(
      token: token,
      groupId: groupId,
      cycleId: cycleId,
      amount: amount,
      pin: pin,
    );
  }

  Future<List<GroupAdvanceModel>> getAdvances({
    required String token,
    required String groupId,
    String? status,
  }) {
    return api.getGroupAdvances(
      token: token,
      groupId: groupId,
      status: status,
    );
  }

  Future<GroupModel> getGroupDetails({
    required String token,
    required String groupId,
  }) {
    return api.getGroupDetails(
      token: token,
      groupId: groupId,
    );
  }
}
