import 'package:flutter/foundation.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/config/app_endpoints.dart';
import '../models/group_advance_model.dart';
import '../models/group_contribution_model.dart';
import '../models/group_contribution_overview_model.dart';
import '../models/group_cycle_model.dart';
import '../models/group_model.dart';

class GroupApiService {
  GroupApiService();

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  bool _looksLikeCycleMap(Map<String, dynamic> map) {
    return map.containsKey('cycleId') ||
        map.containsKey('cycle_id') ||
        map.containsKey('cycleNumber') ||
        map.containsKey('cycle_number') ||
        map.containsKey('totalCollectedAmount') ||
        map.containsKey('total_collected_amount');
  }

  Map<String, dynamic> _extractRootMap(dynamic data) {
    final root = _asMap(data);
    if (root.isEmpty) return <String, dynamic>{};

    final nestedData = root['data'];
    if (nestedData is Map<String, dynamic>) return nestedData;
    if (nestedData is Map) return Map<String, dynamic>.from(nestedData);

    return root;
  }

  Map<String, dynamic> _extractMap(dynamic data, List<String> keys) {
    final root = _asMap(data);

    for (final key in keys) {
      final value = root[key];
      if (value is Map<String, dynamic>) return value;
      if (value is Map) return Map<String, dynamic>.from(value);
    }

    final nestedData = root['data'];
    if (nestedData is Map<String, dynamic>) {
      for (final key in keys) {
        final value = nestedData[key];
        if (value is Map<String, dynamic>) return value;
        if (value is Map) return Map<String, dynamic>.from(value);
      }
      return nestedData;
    }

    if (nestedData is Map) {
      final nested = Map<String, dynamic>.from(nestedData);
      for (final key in keys) {
        final value = nested[key];
        if (value is Map<String, dynamic>) return value;
        if (value is Map) return Map<String, dynamic>.from(value);
      }
      return nested;
    }

    return root;
  }

  List<dynamic> _extractList(dynamic data, List<String> keys) {
    if (data is List) return data;

    final root = _asMap(data);
    if (root.isEmpty) return const <dynamic>[];

    for (final key in keys) {
      final value = root[key];
      if (value is List) return value;
    }

    final nestedData = root['data'];

    if (nestedData is List) return nestedData;

    if (nestedData is Map<String, dynamic>) {
      for (final key in keys) {
        final value = nestedData[key];
        if (value is List) return value;
      }
    } else if (nestedData is Map) {
      final nested = Map<String, dynamic>.from(nestedData);
      for (final key in keys) {
        final value = nested[key];
        if (value is List) return value;
      }
    }

    return const <dynamic>[];
  }

  List<GroupCycleModel> _parseCyclesFromResponse(dynamic data) {
    final items = _extractList(data, const [
      'cycles',
      'groupCycles',
      'group_cycles',
      'items',
      'results',
      'rows',
      'docs',
    ]);

    if (items.isNotEmpty) {
      return items
          .whereType<Map>()
          .map((item) =>
              GroupCycleModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }

    final root = _extractRootMap(data);

    if (_looksLikeCycleMap(root)) {
      return [GroupCycleModel.fromJson(root)];
    }

    final cycleMap = _extractMap(data, const [
      'cycle',
      'groupCycle',
      'group_cycle',
      'item',
      'result',
    ]);

    if (cycleMap.isNotEmpty && _looksLikeCycleMap(cycleMap)) {
      return [GroupCycleModel.fromJson(cycleMap)];
    }

    return const <GroupCycleModel>[];
  }

  Future<List<GroupCycleModel>> getGroupCycles({
    required String token,
    required String groupId,
  }) async {
    final endpoint = '${AppEndpoints.groupsBase}/$groupId/cycles';

    debugPrint('GET CYCLES ENDPOINT: $endpoint');
    debugPrint('GET CYCLES GROUP ID: $groupId');

    final data = await ApiClient.get(endpoint, token: token);

    debugPrint('GET CYCLES RESPONSE: $data');

    final parsed = _parseCyclesFromResponse(data);

    debugPrint('GET CYCLES PARSED COUNT: ${parsed.length}');
    return parsed;
  }

  Future<GroupCycleModel> updateGroupCycle({
    required String token,
    required String groupId,
    required String cycleId,
    DateTime? openAt,
    DateTime? closeAt,
  }) async {
    final body = <String, dynamic>{
      if (openAt != null) 'openAt': openAt.toIso8601String(),
      if (closeAt != null) 'closeAt': closeAt.toIso8601String(),
    };

    final data = await ApiClient.patch(
      '${AppEndpoints.groupsBase}/$groupId/cycles/$cycleId',
      token: token,
      body: body,
    );

    final payload = _extractMap(data, const [
      'cycle',
      'groupCycle',
      'group_cycle',
      'item',
      'result',
    ]);

    return GroupCycleModel.fromJson(payload);
  }

  Future<GroupCycleModel> releaseCycleFunds({
    required String token,
    required String groupId,
    required String cycleId,
  }) async {
    final endpoint = '${AppEndpoints.groupsBase}/cycles/$cycleId/release';

    debugPrint('RELEASE CYCLE FUNDS ENDPOINT: $endpoint');
    debugPrint('RELEASE CYCLE FUNDS GROUP ID: $groupId');
    debugPrint('RELEASE CYCLE FUNDS CYCLE ID: $cycleId');

    final data = await ApiClient.post(
      endpoint,
      token: token,
      body: const <String, dynamic>{},
    );

    debugPrint('RELEASE CYCLE FUNDS RESPONSE: $data');

    final releaseMap = _extractMap(data, const [
      'release',
      'result',
      'item',
    ]);

    if (releaseMap.isNotEmpty && _looksLikeCycleMap(releaseMap)) {
      return GroupCycleModel.fromJson(releaseMap);
    }

    final cycleMap = _extractMap(data, const [
      'cycle',
      'groupCycle',
      'group_cycle',
      'item',
      'result',
    ]);

    return GroupCycleModel.fromJson(cycleMap);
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
  }) async {
    final body = <String, dynamic>{
      'tontine': {
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'scheduleConfigured': scheduleConfigured,
        if (firstBeneficiaryUserId != null &&
            firstBeneficiaryUserId.trim().isNotEmpty)
          'firstBeneficiaryUserId': firstBeneficiaryUserId.trim(),
        if (beneficiaryOrderUserIds != null)
          'beneficiaryOrderUserIds': beneficiaryOrderUserIds
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList(),
        if (rotationType != null && rotationType.trim().isNotEmpty)
          'rotationType': rotationType.trim().toUpperCase(),
        if (releaseMode != null && releaseMode.trim().isNotEmpty)
          'releaseMode': releaseMode.trim().toUpperCase(),
        if (cycleCount != null) 'cycleCount': cycleCount,
        if (contributionAmount != null)
          'contributionAmount': contributionAmount,
        if (payoutAmountPerCycle != null)
          'payoutAmountPerCycle': payoutAmountPerCycle,
        if (autoDisbursementEnabled != null)
          'autoDisbursementEnabled': autoDisbursementEnabled,
        if (allowAdminToChangePayoutDate != null)
          'allowAdminToChangePayoutDate': allowAdminToChangePayoutDate,
        if (adminCommissionValue != null)
          'adminCommissionValue': adminCommissionValue,
        if (adminCommissionType != null &&
            adminCommissionType.trim().isNotEmpty)
          'adminCommissionType': adminCommissionType.trim().toUpperCase(),
        if (distribPayFeePercent != null)
          'distribPayFeePercent': distribPayFeePercent,
        if (reminderDaysBefore != null)
          'reminderDaysBefore': reminderDaysBefore,
      },
    };

    final endpoint = '${AppEndpoints.groupsBase}/$groupId/tontine/configure';

    debugPrint('CONFIGURE TONTINE ENDPOINT: $endpoint');
    debugPrint('CONFIGURE TONTINE BODY: $body');

    final data = await ApiClient.patch(
      endpoint,
      token: token,
      body: body,
    );

    debugPrint('CONFIGURE TONTINE RESPONSE: $data');

    return _extractRootMap(data);
  }

  Future<List<GroupContributionModel>> getCycleContributions({
    required String token,
    required String groupId,
    required String cycleId,
  }) async {
    final endpoint =
        '${AppEndpoints.groupsBase}/$groupId/cycles/$cycleId/contributions';

    debugPrint('GET CONTRIBUTIONS ENDPOINT: $endpoint');
    debugPrint('GET CONTRIBUTIONS GROUP ID: $groupId');
    debugPrint('GET CONTRIBUTIONS CYCLE ID: $cycleId');

    final data = await ApiClient.get(endpoint, token: token);

    debugPrint('GET CONTRIBUTIONS RESPONSE: $data');

    final cycleMap = _extractMap(data, const [
      'cycle',
      'groupCycle',
      'group_cycle',
      'item',
      'result',
    ]);

    final dueDate = cycleMap['closeAt'] ?? cycleMap['close_at'];
    final cycleNumber = cycleMap['cycleNumber'] ?? cycleMap['cycle_number'];

    final items = _extractList(data, const [
      'contributions',
      'groupContributions',
      'group_contributions',
      'items',
      'results',
      'rows',
      'docs',
    ]);

    final parsed = items.whereType<Map>().map((item) {
      final map = Map<String, dynamic>.from(item);

      map.putIfAbsent(
        'cycleLabel',
        () => cycleNumber == null ? 'Cotisation' : 'Cycle #$cycleNumber',
      );
      map.putIfAbsent('dueDate', () => dueDate);
      map.putIfAbsent('cycleId', () => cycleId);
      map.putIfAbsent('groupId', () => groupId);

      return GroupContributionModel.fromJson(map);
    }).toList();

    debugPrint('GET CONTRIBUTIONS PARSED COUNT: ${parsed.length}');
    return parsed;
  }

  Future<GroupContributionOverviewModel> getContributionOverview({
    required String token,
    required String groupId,
  }) async {
    final endpoint =
        '${AppEndpoints.groupsBase}/$groupId/contributions/overview';

    debugPrint('GET CONTRIBUTION OVERVIEW ENDPOINT: $endpoint');
    debugPrint('GET CONTRIBUTION OVERVIEW GROUP ID: $groupId');

    final data = await ApiClient.get(endpoint, token: token);

    debugPrint('GET CONTRIBUTION OVERVIEW RESPONSE: $data');

    final payload = _extractRootMap(data);

    return GroupContributionOverviewModel.fromJson(payload);
  }

  Future<GroupContributionModel> declareContribution({
    required String token,
    required String groupId,
    required String cycleId,
    required int amount,
    required String channel,
    String? transactionReference,
  }) async {
    final data = await ApiClient.post(
      '${AppEndpoints.groupsBase}/$groupId/cycles/$cycleId/contributions',
      token: token,
      body: {
        'amount': amount,
        'channel': channel,
        if (transactionReference != null &&
            transactionReference.trim().isNotEmpty)
          'transactionReference': transactionReference.trim(),
      },
    );

    final payload = _extractMap(data, const [
      'contribution',
      'groupContribution',
      'group_contribution',
      'item',
      'result',
    ]);

    return GroupContributionModel.fromJson(payload);
  }

  Future<GroupContributionModel> confirmContribution({
    required String token,
    required String contributionId,
  }) async {
    final data = await ApiClient.post(
      '${AppEndpoints.groupsBase}/contributions/$contributionId/confirm',
      token: token,
      body: <String, dynamic>{},
    );

    final payload = _extractMap(data, const [
      'contribution',
      'groupContribution',
      'group_contribution',
      'item',
      'result',
    ]);

    return GroupContributionModel.fromJson(payload);
  }

  Future<GroupContributionModel> rejectContribution({
    required String token,
    required String contributionId,
    required String reason,
  }) async {
    final data = await ApiClient.post(
      '${AppEndpoints.groupsBase}/contributions/$contributionId/reject',
      token: token,
      body: {'reason': reason},
    );

    final payload = _extractMap(data, const [
      'contribution',
      'groupContribution',
      'group_contribution',
      'item',
      'result',
    ]);

    return GroupContributionModel.fromJson(payload);
  }

  Future<GroupContributionModel> cancelContribution({
    required String token,
    required String contributionId,
    String? reason,
  }) async {
    final data = await ApiClient.post(
      '${AppEndpoints.groupsBase}/contributions/$contributionId/cancel',
      token: token,
      body: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );

    final payload = _extractMap(data, const [
      'contribution',
      'groupContribution',
      'group_contribution',
      'item',
      'result',
    ]);

    return GroupContributionModel.fromJson(payload);
  }

  Future<GroupContributionModel> payContribution({
    required String token,
    required String groupId,
    required String cycleId,
    required int amount,
    required String pin,
  }) async {
    final data = await ApiClient.post(
      '${AppEndpoints.groupsBase}/$groupId/cycles/$cycleId/contributions/pay',
      token: token,
      body: {'amount': amount, 'pin': pin},
    );

    final payload = _extractMap(data, const [
      'contribution',
      'groupContribution',
      'group_contribution',
      'item',
      'result',
    ]);

    return GroupContributionModel.fromJson(payload);
  }

  Future<List<GroupAdvanceModel>> getGroupAdvances({
    required String token,
    required String groupId,
    String? status,
  }) async {
    final normalizedStatus = status?.trim().toUpperCase();

    final endpoint = (normalizedStatus != null && normalizedStatus.isNotEmpty)
        ? '${AppEndpoints.groupAdvancesBase}/group/$groupId?status=${Uri.encodeComponent(normalizedStatus)}'
        : '${AppEndpoints.groupAdvancesBase}/group/$groupId';

    final data = await ApiClient.get(endpoint, token: token);

    debugPrint('GET ADVANCES RESPONSE: $data');

    final items = _extractList(data, const [
      'items',
      'advances',
      'results',
      'rows',
      'docs',
    ]);

    return items
        .whereType<Map>()
        .map((item) =>
            GroupAdvanceModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<GroupModel> getGroupDetails({
    required String token,
    required String groupId,
  }) async {
    final endpoint = '${AppEndpoints.groupsBase}/$groupId';

    debugPrint('GET GROUP DETAILS ENDPOINT: $endpoint');
    debugPrint('GET GROUP DETAILS GROUP ID: $groupId');

    final data = await ApiClient.get(endpoint, token: token);

    debugPrint('GET GROUP DETAILS RESPONSE: $data');

    final payload = _extractMap(data, const [
      'group',
      'item',
      'result',
    ]);

    return GroupModel.fromJson(payload);
  }

  Future<Map<String, dynamic>> releaseCycle({
    required String token,
    required String cycleId,
  }) async {
    final endpoint = '${AppEndpoints.groupsBase}/cycles/$cycleId/release';

    debugPrint('RELEASE CYCLE ENDPOINT: $endpoint');
    debugPrint('RELEASE CYCLE ID: $cycleId');

    final data = await ApiClient.post(
      endpoint,
      token: token,
      body: <String, dynamic>{},
    );

    debugPrint('RELEASE CYCLE RESPONSE: $data');

    return _extractRootMap(data);
  }
}
