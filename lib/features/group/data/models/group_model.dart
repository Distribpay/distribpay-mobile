class GroupMemberModel {
  final String userId;
  final String role;
  final bool active;
  final String? fullName;
  final String? firstName;
  final String? lastName;
  final String? publicId;
  final String? avatarUrl;

  const GroupMemberModel({
    required this.userId,
    required this.role,
    required this.active,
    this.fullName,
    this.firstName,
    this.lastName,
    this.publicId,
    this.avatarUrl,
  });

  static String? _asNullableString(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    if (text.toLowerCase() == 'null' || text.toLowerCase() == 'undefined') {
      return null;
    }
    return text;
  }

  static bool _asBool(dynamic value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;

    final raw = value?.toString().trim().toLowerCase();
    if (raw == null || raw.isEmpty) return fallback;

    if (raw == 'true' || raw == '1' || raw == 'yes' || raw == 'oui') {
      return true;
    }

    if (raw == 'false' || raw == '0' || raw == 'no' || raw == 'non') {
      return false;
    }

    return fallback;
  }

  factory GroupMemberModel.fromJson(Map<String, dynamic> json) {
    return GroupMemberModel(
      userId: _asNullableString(
            json['userId'] ?? json['user_id'] ?? json['id'],
          ) ??
          '',
      role: _asNullableString(json['role']) ?? 'MEMBER',
      active: _asBool(json['active'], fallback: true),
      fullName: _asNullableString(
        json['fullName'] ?? json['full_name'] ?? json['name'],
      ),
      firstName: _asNullableString(json['firstName'] ?? json['first_name']),
      lastName: _asNullableString(json['lastName'] ?? json['last_name']),
      publicId: _asNullableString(json['publicId'] ?? json['public_id']),
      avatarUrl: _asNullableString(
        json['avatarUrl'] ?? json['avatar_url'],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'role': role,
      'active': active,
      'fullName': fullName,
      'firstName': firstName,
      'lastName': lastName,
      'publicId': publicId,
      'avatarUrl': avatarUrl,
    };
  }

  GroupMemberModel copyWith({
    String? userId,
    String? role,
    bool? active,
    String? fullName,
    String? firstName,
    String? lastName,
    String? publicId,
    String? avatarUrl,
  }) {
    return GroupMemberModel(
      userId: userId ?? this.userId,
      role: role ?? this.role,
      active: active ?? this.active,
      fullName: fullName ?? this.fullName,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      publicId: publicId ?? this.publicId,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }
}

class GroupModel {
  final String groupId;
  final String name;
  final String? description;
  final String type;
  final String status;
  final String? myRole;
  final String? releaseMode;

  final int memberCount;
  final int maxMembers;
  final bool isFull;
  final bool isJoinable;

  final int availableBalance;
  final int reservedBalance;
  final int totalBalance;

  final int contributionAmount;
  final int payoutAmountPerCycle;
  final int currentCycleNumber;
  final int currentCycleCollectedAmount;
  final int currentCycleExpectedAmount;

  final bool scheduleConfigured;
  final bool autoDisbursementEnabled;

  final String? tontineStartDate;
  final String? tontineEndDate;
  final String? firstBeneficiaryUserId;
  final List<String> beneficiaryOrderUserIds;
  final int? cycleCount;
  final List<GroupMemberModel> members;

  final int adminCommissionValue;
  final String adminCommissionType;
  final int distribPayFeePercent;
  final bool allowAdminToChangePayoutDate;

  final bool campaignLocked;
  final bool canEditCampaign;
  final bool canConfigureCampaign;
  final String currentCycleStatus;
  final String currentCycleId;

  const GroupModel({
    required this.groupId,
    required this.name,
    this.description,
    required this.type,
    required this.status,
    this.myRole,
    this.releaseMode,
    required this.memberCount,
    required this.maxMembers,
    required this.isFull,
    required this.isJoinable,
    required this.availableBalance,
    required this.reservedBalance,
    required this.totalBalance,
    required this.contributionAmount,
    required this.payoutAmountPerCycle,
    required this.currentCycleNumber,
    required this.currentCycleCollectedAmount,
    required this.currentCycleExpectedAmount,
    required this.scheduleConfigured,
    required this.autoDisbursementEnabled,
    this.tontineStartDate,
    this.tontineEndDate,
    this.firstBeneficiaryUserId,
    required this.beneficiaryOrderUserIds,
    this.cycleCount,
    required this.members,
    required this.adminCommissionValue,
    required this.adminCommissionType,
    required this.distribPayFeePercent,
    required this.allowAdminToChangePayoutDate,
    required this.campaignLocked,
    required this.canEditCampaign,
    required this.canConfigureCampaign,
    required this.currentCycleStatus,
    required this.currentCycleId,
  });

  bool get isAdmin => (myRole ?? '').trim().toUpperCase() == 'ADMIN';

  static int _asInt(dynamic value, {int fallback = 0}) {
    if (value is num) return value.toInt();

    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return fallback;

    return int.tryParse(raw) ?? fallback;
  }

  static String? _asNullableString(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    if (text.toLowerCase() == 'null' || text.toLowerCase() == 'undefined') {
      return null;
    }
    return text;
  }

  static String _asString(dynamic value, {String fallback = ''}) {
    return _asNullableString(value) ?? fallback;
  }

  static bool _asBool(dynamic value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;

    final raw = value?.toString().trim().toLowerCase();
    if (raw == null || raw.isEmpty) return fallback;

    if (raw == 'true' || raw == '1' || raw == 'yes' || raw == 'oui') {
      return true;
    }

    if (raw == 'false' || raw == '0' || raw == 'no' || raw == 'non') {
      return false;
    }

    return fallback;
  }

  static dynamic _pick(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      if (json.containsKey(key) && json[key] != null) {
        return json[key];
      }
    }
    return null;
  }

  static Map<String, dynamic> _pickMap(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    final raw = _pick(json, keys);

    if (raw is Map<String, dynamic>) {
      return raw;
    }

    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }

    return <String, dynamic>{};
  }

  static List<dynamic> _pickList(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    final raw = _pick(json, keys);
    if (raw is List) return raw;
    return const <dynamic>[];
  }

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    final group = _pickMap(json, ['group']);
    final source = group.isNotEmpty ? group : json;

    final account = _pickMap(source, ['account', 'wallet']);
    final currentCycle = _pickMap(source, ['currentCycle', 'current_cycle']);
    final tontine = _pickMap(source, ['tontine']);
    final limits = _pickMap(source, ['limits']);
    final fees = _pickMap(source, ['fees']);
    final actions = _pickMap(source, ['actions']);

    final groupId = _asString(
      _pick(source, ['groupId', 'group_id']),
    );

    final name = _asString(
      _pick(source, ['name', 'groupName', 'group_name']),
    );

    final description = _asNullableString(
      _pick(source, ['description']),
    );

    final type = _asString(
      _pick(source, ['type', 'groupType', 'group_type']),
    );

    final status = _asString(
      _pick(source, ['status', 'groupStatus', 'group_status']),
    );

    final myRole = _asNullableString(
      _pick(source, ['myRole', 'my_role', 'role']),
    );

    final memberCount = _asInt(
      _pick(source, [
        'memberCount',
        'member_count',
        'membersCount',
        'members_count',
      ]),
    );

    final maxMembers = _asInt(
      _pick(source, [
            'maxMembers',
            'max_members',
          ]) ??
          _pick(limits, [
            'maxMembers',
            'max_members',
          ]),
    );

    final isFull = _asBool(
      _pick(source, ['isFull', 'is_full']),
    );

    final isJoinable = _asBool(
      _pick(source, ['isJoinable', 'is_joinable']),
    );

    final availableBalance = _asInt(
      _pick(account, [
            'available',
            'balanceAvailable',
            'balance_available',
            'availableBalance',
          ]) ??
          _pick(source, [
            'availableBalance',
            'balanceAvailable',
            'balance_available',
          ]),
    );

    final reservedBalance = _asInt(
      _pick(account, [
            'reserved',
            'balanceReserved',
            'balance_reserved',
            'reservedBalance',
          ]) ??
          _pick(source, [
            'reservedBalance',
            'balanceReserved',
            'balance_reserved',
          ]),
    );

    final totalBalance = _asInt(
      _pick(account, [
            'total',
            'totalBalance',
            'balanceTotal',
            'balance_total',
          ]) ??
          _pick(source, [
            'totalBalance',
            'balanceTotal',
            'balance_total',
          ]),
      fallback: availableBalance + reservedBalance,
    );

    final contributionAmount = _asInt(
      _pick(currentCycle, [
            'contributionAmount',
            'contribution_amount',
          ]) ??
          _pick(tontine, [
            'contributionAmount',
            'contribution_amount',
          ]) ??
          _pick(source, [
            'contributionAmount',
            'contribution_amount',
          ]),
    );

    final payoutAmountPerCycle = _asInt(
      _pick(currentCycle, [
            'payoutAmountPerCycle',
            'payout_amount_per_cycle',
          ]) ??
          _pick(tontine, [
            'payoutAmountPerCycle',
            'payout_amount_per_cycle',
          ]) ??
          _pick(source, [
            'payoutAmountPerCycle',
            'payout_amount_per_cycle',
          ]),
    );

    final currentCycleNumber = _asInt(
      _pick(currentCycle, [
            'cycleNumber',
            'cycle_number',
          ]) ??
          _pick(tontine, [
            'currentCycleNumber',
            'current_cycle_number',
          ]) ??
          _pick(source, [
            'currentCycleNumber',
            'current_cycle_number',
          ]),
    );

    final currentCycleCollectedAmount = _asInt(
      _pick(currentCycle, [
            'totalCollectedAmount',
            'total_collected_amount',
            'collectedAmount',
            'collected_amount',
          ]) ??
          _pick(source, [
            'currentCycleCollectedAmount',
            'current_cycle_collected_amount',
          ]),
    );

    final currentCycleExpectedAmount = _asInt(
      _pick(currentCycle, [
            'totalExpectedAmount',
            'total_expected_amount',
            'expectedAmount',
            'expected_amount',
          ]) ??
          _pick(source, [
            'currentCycleExpectedAmount',
            'current_cycle_expected_amount',
          ]),
    );

    final scheduleConfigured = _asBool(
      _pick(tontine, ['scheduleConfigured', 'schedule_configured']) ??
          _pick(source, ['scheduleConfigured', 'schedule_configured']),
    );

    final releaseMode = _asNullableString(
      _pick(currentCycle, ['releaseMode', 'release_mode']) ??
          _pick(tontine, ['releaseMode', 'release_mode']) ??
          _pick(source, ['releaseMode', 'release_mode']),
    );

    final autoDisbursementEnabled = _asBool(
      _pick(tontine, [
            'autoDisbursementEnabled',
            'auto_disbursement_enabled',
          ]) ??
          _pick(source, [
            'autoDisbursementEnabled',
            'auto_disbursement_enabled',
          ]),
      fallback: (releaseMode ?? '').trim().toUpperCase() == 'AUTO',
    );

    final tontineStartDate = _asNullableString(
      _pick(tontine, ['startDate', 'start_date']),
    );

    final tontineEndDate = _asNullableString(
      _pick(tontine, ['endDate', 'end_date']),
    );

    final firstBeneficiaryUserId = _asNullableString(
      _pick(tontine, [
        'firstBeneficiaryUserId',
        'first_beneficiary_user_id',
      ]),
    );

    final cycleCountValue = _pick(tontine, ['cycleCount', 'cycle_count']);
    final cycleCount = cycleCountValue == null ? null : _asInt(cycleCountValue);

    final beneficiaryOrderRaw = _pickList(
      tontine,
      ['beneficiaryOrderUserIds', 'beneficiary_order_user_ids'],
    );

    final beneficiaryOrderUserIds = beneficiaryOrderRaw
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final membersRaw = _pickList(source, ['members']);

    final members = membersRaw
        .whereType<Map>()
        .map((e) => GroupMemberModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final adminCommissionValue = _asInt(
      _pick(tontine, ['adminCommissionValue', 'admin_commission_value']) ??
          _pick(source, ['adminCommissionValue', 'admin_commission_value']),
      fallback: 0,
    );

    final adminCommissionType = _asString(
              _pick(tontine, [
                    'adminCommissionType',
                    'admin_commission_type',
                  ]) ??
                  _pick(source, [
                    'adminCommissionType',
                    'admin_commission_type',
                  ]),
              fallback: 'FIXED',
            ).trim().toUpperCase() ==
            'PERCENT'
        ? 'PERCENT'
        : 'FIXED';

    final distribPayFeePercent = _asInt(
      _pick(fees, ['distribPayFeePercent', 'distrib_pay_fee_percent']) ??
          _pick(tontine, ['distribPayFeePercent', 'distrib_pay_fee_percent']) ??
          _pick(source, ['distribPayFeePercent', 'distrib_pay_fee_percent']),
      fallback: 1,
    );

    final allowAdminToChangePayoutDate = _asBool(
      _pick(tontine, [
            'allowAdminToChangePayoutDate',
            'allow_admin_to_change_payout_date',
          ]) ??
          _pick(source, [
            'allowAdminToChangePayoutDate',
            'allow_admin_to_change_payout_date',
          ]),
      fallback: true,
    );

    final currentCycleStatus = _asString(
      _pick(currentCycle, ['status']),
      fallback: '',
    ).trim().toUpperCase();

    final currentCycleId = _asString(
      _pick(currentCycle, ['cycleId', 'cycle_id']),
      fallback: '',
    );

    final inferredCampaignLocked = currentCycleId.trim().isNotEmpty ||
        const ['OPEN', 'READY', 'RELEASING'].contains(currentCycleStatus) ||
        (scheduleConfigured && currentCycleNumber > 0);

    final campaignLocked = _asBool(
      _pick(actions, ['campaignLocked', 'campaign_locked']),
      fallback: inferredCampaignLocked,
    );

    final canEditCampaign = _asBool(
      _pick(actions, ['canEditCampaign', 'can_edit_campaign']),
      fallback: !campaignLocked,
    );

    final canConfigureCampaign = _asBool(
      _pick(actions, ['canConfigureCampaign', 'can_configure_campaign']),
      fallback: !campaignLocked,
    );

    return GroupModel(
      groupId: groupId,
      name: name,
      description: description,
      type: type,
      status: status,
      myRole: myRole,
      releaseMode: releaseMode,
      memberCount: memberCount,
      maxMembers: maxMembers,
      isFull: isFull,
      isJoinable: isJoinable,
      availableBalance: availableBalance,
      reservedBalance: reservedBalance,
      totalBalance: totalBalance,
      contributionAmount: contributionAmount,
      payoutAmountPerCycle: payoutAmountPerCycle,
      currentCycleNumber: currentCycleNumber,
      currentCycleCollectedAmount: currentCycleCollectedAmount,
      currentCycleExpectedAmount: currentCycleExpectedAmount,
      scheduleConfigured: scheduleConfigured,
      autoDisbursementEnabled: autoDisbursementEnabled,
      tontineStartDate: tontineStartDate,
      tontineEndDate: tontineEndDate,
      firstBeneficiaryUserId: firstBeneficiaryUserId,
      beneficiaryOrderUserIds: beneficiaryOrderUserIds,
      cycleCount: cycleCount,
      members: members,
      adminCommissionValue: adminCommissionValue,
      adminCommissionType: adminCommissionType,
      distribPayFeePercent: distribPayFeePercent,
      allowAdminToChangePayoutDate: allowAdminToChangePayoutDate,
      campaignLocked: campaignLocked,
      canEditCampaign: canEditCampaign,
      canConfigureCampaign: canConfigureCampaign,
      currentCycleStatus: currentCycleStatus,
      currentCycleId: currentCycleId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'groupId': groupId,
      'name': name,
      'description': description,
      'type': type,
      'status': status,
      'myRole': myRole,
      'releaseMode': releaseMode,
      'memberCount': memberCount,
      'maxMembers': maxMembers,
      'isFull': isFull,
      'isJoinable': isJoinable,
      'availableBalance': availableBalance,
      'reservedBalance': reservedBalance,
      'totalBalance': totalBalance,
      'contributionAmount': contributionAmount,
      'payoutAmountPerCycle': payoutAmountPerCycle,
      'currentCycleNumber': currentCycleNumber,
      'currentCycleCollectedAmount': currentCycleCollectedAmount,
      'currentCycleExpectedAmount': currentCycleExpectedAmount,
      'scheduleConfigured': scheduleConfigured,
      'autoDisbursementEnabled': autoDisbursementEnabled,
      'tontineStartDate': tontineStartDate,
      'tontineEndDate': tontineEndDate,
      'firstBeneficiaryUserId': firstBeneficiaryUserId,
      'beneficiaryOrderUserIds': beneficiaryOrderUserIds,
      'cycleCount': cycleCount,
      'adminCommissionValue': adminCommissionValue,
      'adminCommissionType': adminCommissionType,
      'distribPayFeePercent': distribPayFeePercent,
      'allowAdminToChangePayoutDate': allowAdminToChangePayoutDate,
      'campaignLocked': campaignLocked,
      'canEditCampaign': canEditCampaign,
      'canConfigureCampaign': canConfigureCampaign,
      'currentCycleStatus': currentCycleStatus,
      'currentCycleId': currentCycleId,
      'members': members.map((e) => e.toJson()).toList(),
      'fees': {
        'distribPayFeePercent': distribPayFeePercent,
      },
      'tontine': {
        'startDate': tontineStartDate,
        'endDate': tontineEndDate,
        'firstBeneficiaryUserId': firstBeneficiaryUserId,
        'beneficiaryOrderUserIds': beneficiaryOrderUserIds,
        'cycleCount': cycleCount,
        'scheduleConfigured': scheduleConfigured,
        'releaseMode': releaseMode,
        'autoDisbursementEnabled': autoDisbursementEnabled,
        'contributionAmount': contributionAmount,
        'payoutAmountPerCycle': payoutAmountPerCycle,
        'adminCommissionValue': adminCommissionValue,
        'adminCommissionType': adminCommissionType,
        'distribPayFeePercent': distribPayFeePercent,
        'allowAdminToChangePayoutDate': allowAdminToChangePayoutDate,
      },
      'currentCycle': {
        'cycleId': currentCycleId,
        'status': currentCycleStatus,
        'cycleNumber': currentCycleNumber,
        'totalCollectedAmount': currentCycleCollectedAmount,
        'totalExpectedAmount': currentCycleExpectedAmount,
        'contributionAmount': contributionAmount,
        'releaseMode': releaseMode,
      },
      'actions': {
        'campaignLocked': campaignLocked,
        'canEditCampaign': canEditCampaign,
        'canConfigureCampaign': canConfigureCampaign,
      },
    };
  }

  GroupModel copyWith({
    String? groupId,
    String? name,
    String? description,
    String? type,
    String? status,
    String? myRole,
    String? releaseMode,
    int? memberCount,
    int? maxMembers,
    bool? isFull,
    bool? isJoinable,
    int? availableBalance,
    int? reservedBalance,
    int? totalBalance,
    int? contributionAmount,
    int? payoutAmountPerCycle,
    int? currentCycleNumber,
    int? currentCycleCollectedAmount,
    int? currentCycleExpectedAmount,
    bool? scheduleConfigured,
    bool? autoDisbursementEnabled,
    String? tontineStartDate,
    String? tontineEndDate,
    String? firstBeneficiaryUserId,
    List<String>? beneficiaryOrderUserIds,
    int? cycleCount,
    List<GroupMemberModel>? members,
    int? adminCommissionValue,
    String? adminCommissionType,
    int? distribPayFeePercent,
    bool? allowAdminToChangePayoutDate,
    bool? campaignLocked,
    bool? canEditCampaign,
    bool? canConfigureCampaign,
    String? currentCycleStatus,
    String? currentCycleId,
  }) {
    return GroupModel(
      groupId: groupId ?? this.groupId,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      status: status ?? this.status,
      myRole: myRole ?? this.myRole,
      releaseMode: releaseMode ?? this.releaseMode,
      memberCount: memberCount ?? this.memberCount,
      maxMembers: maxMembers ?? this.maxMembers,
      isFull: isFull ?? this.isFull,
      isJoinable: isJoinable ?? this.isJoinable,
      availableBalance: availableBalance ?? this.availableBalance,
      reservedBalance: reservedBalance ?? this.reservedBalance,
      totalBalance: totalBalance ?? this.totalBalance,
      contributionAmount: contributionAmount ?? this.contributionAmount,
      payoutAmountPerCycle: payoutAmountPerCycle ?? this.payoutAmountPerCycle,
      currentCycleNumber: currentCycleNumber ?? this.currentCycleNumber,
      currentCycleCollectedAmount:
          currentCycleCollectedAmount ?? this.currentCycleCollectedAmount,
      currentCycleExpectedAmount:
          currentCycleExpectedAmount ?? this.currentCycleExpectedAmount,
      scheduleConfigured: scheduleConfigured ?? this.scheduleConfigured,
      autoDisbursementEnabled:
          autoDisbursementEnabled ?? this.autoDisbursementEnabled,
      tontineStartDate: tontineStartDate ?? this.tontineStartDate,
      tontineEndDate: tontineEndDate ?? this.tontineEndDate,
      firstBeneficiaryUserId:
          firstBeneficiaryUserId ?? this.firstBeneficiaryUserId,
      beneficiaryOrderUserIds:
          beneficiaryOrderUserIds ?? this.beneficiaryOrderUserIds,
      cycleCount: cycleCount ?? this.cycleCount,
      members: members ?? this.members,
      adminCommissionValue: adminCommissionValue ?? this.adminCommissionValue,
      adminCommissionType: adminCommissionType ?? this.adminCommissionType,
      distribPayFeePercent: distribPayFeePercent ?? this.distribPayFeePercent,
      allowAdminToChangePayoutDate:
          allowAdminToChangePayoutDate ?? this.allowAdminToChangePayoutDate,
      campaignLocked: campaignLocked ?? this.campaignLocked,
      canEditCampaign: canEditCampaign ?? this.canEditCampaign,
      canConfigureCampaign: canConfigureCampaign ?? this.canConfigureCampaign,
      currentCycleStatus: currentCycleStatus ?? this.currentCycleStatus,
      currentCycleId: currentCycleId ?? this.currentCycleId,
    );
  }
}
