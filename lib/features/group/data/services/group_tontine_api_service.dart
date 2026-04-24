import 'package:distribpay/core/api/api_client.dart';

class GroupTontineApiService {
  static Future<Map<String, dynamic>> configureTontine({
    required String token,
    required String groupId,
    String? startDateIso,
    String? endDateIso,
    String? firstBeneficiaryUserId,
    List<String>? beneficiaryOrderUserIds,
    String? releaseMode,
    int? contributionAmount,
    int? payoutAmountPerCycle,
    int? cycleCount,
    bool? autoDisbursementEnabled,
    bool? allowAdminToChangePayoutDate,
    String? rotationType,
    int? adminCommissionValue,
    String? adminCommissionType,
    int? distribPayFeePercent,
    List<int>? reminderDaysBefore,
    bool? scheduleConfigured,
  }) async {
    final cleanedGroupId = groupId.trim().toUpperCase();

    if (cleanedGroupId.isEmpty) {
      throw Exception('groupId invalide.');
    }

    final tontine = <String, dynamic>{};

    void putString(String key, String? value, {bool uppercase = false}) {
      final cleaned = value?.trim() ?? '';
      if (cleaned.isEmpty) return;
      tontine[key] = uppercase ? cleaned.toUpperCase() : cleaned;
    }

    void putInt(String key, int? value) {
      if (value == null) return;
      tontine[key] = value;
    }

    void putBool(String key, bool? value) {
      if (value == null) return;
      tontine[key] = value;
    }

    putString('startDate', startDateIso);
    putString('endDate', endDateIso);
    putString('firstBeneficiaryUserId', firstBeneficiaryUserId);

    final cleanedBeneficiaryOrderUserIds = (beneficiaryOrderUserIds ?? const [])
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (cleanedBeneficiaryOrderUserIds.isNotEmpty) {
      tontine['beneficiaryOrderUserIds'] = cleanedBeneficiaryOrderUserIds;
    }

    putString('rotationType', rotationType, uppercase: true);
    putString('releaseMode', releaseMode, uppercase: true);
    putInt('contributionAmount', contributionAmount);
    putInt('payoutAmountPerCycle', payoutAmountPerCycle);
    putInt('cycleCount', cycleCount);
    putBool('autoDisbursementEnabled', autoDisbursementEnabled);
    putBool('allowAdminToChangePayoutDate', allowAdminToChangePayoutDate);
    putInt('adminCommissionValue', adminCommissionValue);
    putString('adminCommissionType', adminCommissionType, uppercase: true);
    putInt('distribPayFeePercent', distribPayFeePercent);

    if (scheduleConfigured != null) {
      tontine['scheduleConfigured'] = scheduleConfigured;
    }

    if (reminderDaysBefore != null) {
      tontine['reminderDaysBefore'] = reminderDaysBefore;
    }

    if (tontine.isEmpty) {
      throw Exception('Aucune donnée de configuration à envoyer.');
    }

    final body = <String, dynamic>{
      'tontine': tontine,
    };

    final response = await ApiClient.patch(
      '/groups/$cleanedGroupId/tontine/configure',
      token: token,
      body: body,
    );

    return Map<String, dynamic>.from(response);
  }

  static Future<Map<String, dynamic>> configureCampaign({
    required String token,
    required String groupId,
    required String startDateIso,
    required String endDateIso,
    required String firstBeneficiaryUserId,
    required List<String> beneficiaryOrderUserIds,
    required String releaseMode,
    required int contributionAmount,
    required int payoutAmountPerCycle,
    int? cycleCount,
    bool autoDisbursementEnabled = true,
    bool allowAdminToChangePayoutDate = true,
    String rotationType = 'MANUAL',
    int adminCommissionValue = 0,
    String adminCommissionType = 'FIXED',
    int distribPayFeePercent = 1,
    List<int> reminderDaysBefore = const [3, 1],
  }) async {
    return await configureTontine(
      token: token,
      groupId: groupId,
      startDateIso: startDateIso,
      endDateIso: endDateIso,
      firstBeneficiaryUserId: firstBeneficiaryUserId,
      beneficiaryOrderUserIds: beneficiaryOrderUserIds,
      releaseMode: releaseMode,
      contributionAmount: contributionAmount,
      payoutAmountPerCycle: payoutAmountPerCycle,
      cycleCount: cycleCount,
      autoDisbursementEnabled: autoDisbursementEnabled,
      allowAdminToChangePayoutDate: allowAdminToChangePayoutDate,
      rotationType: rotationType,
      adminCommissionValue: adminCommissionValue,
      adminCommissionType: adminCommissionType,
      distribPayFeePercent: distribPayFeePercent,
      reminderDaysBefore: reminderDaysBefore,
      scheduleConfigured: true,
    );
  }

  static Future<Map<String, dynamic>> configureFees({
    required String token,
    required String groupId,
    required int adminCommissionValue,
    required String adminCommissionType,
    required int distribPayFeePercent,
    required bool allowAdminToChangePayoutDate,
  }) async {
    return await configureTontine(
      token: token,
      groupId: groupId,
      adminCommissionValue: adminCommissionValue,
      adminCommissionType: adminCommissionType,
      distribPayFeePercent: distribPayFeePercent,
      allowAdminToChangePayoutDate: allowAdminToChangePayoutDate,
    );
  }
}
