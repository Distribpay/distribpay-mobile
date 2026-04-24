import 'package:flutter/foundation.dart';

import 'package:distribpay/features/referral/referral_api_service.dart';

class ReferralService extends ChangeNotifier {
  bool busy = false;
  String error = '';

  String? code;
  bool isLocked = false;
  bool isActive = true;

  int totalReferrals = 0;
  int qualifiedReferrals = 0;
  int rewardedReferrals = 0;
  int pendingReferrals = 0;
  int blockedReferrals = 0;
  int totalEarned = 0;
  int remaining = 0;
  int rewardAmount = 500;
  int minQualifiedAmount = 1000;
  int maxEarnings = 50000;

  /// Parrain de l’utilisateur connecté.
  ///
  /// Exemple attendu côté backend :
  /// {
  ///   "myReferrer": {
  ///     "name": "Béssan Laurent Tossa",
  ///     "dpId": "DP-3EACK0Q",
  ///     "code": "djobi229",
  ///     "status": "PENDING",
  ///     "rewardGranted": false,
  ///     "firstTransactionDone": false,
  ///     "createdAt": "..."
  ///   }
  /// }
  ReferralSponsor? sponsor;

  List<ReferralItem> referrals = <ReferralItem>[];
  List<ReferralRewardItem> rewards = <ReferralRewardItem>[];

  bool get hasCode => code != null && code!.trim().isNotEmpty;

  bool get hasSponsor => sponsor != null && sponsor!.hasAnyVisibleData;

  String get sponsorTitle {
    if (!hasSponsor) return 'Aucun parrain';
    return sponsor!.name.isNotEmpty ? sponsor!.name : 'Parrain DistribPay';
  }

  String get sponsorSubtitle {
    if (!hasSponsor) {
      return 'Aucun code de parrainage n’a été utilisé pendant ton inscription.';
    }

    final parts = <String>[];

    if (sponsor!.code != null && sponsor!.code!.trim().isNotEmpty) {
      parts.add('Code utilisé : ${sponsor!.code}');
    }

    if (sponsor!.dpId != null && sponsor!.dpId!.trim().isNotEmpty) {
      parts.add('ID : ${sponsor!.dpId}');
    }

    if (sponsor!.status.trim().isNotEmpty) {
      parts.add('Statut : ${sponsor!.statusLabel}');
    }

    return parts.isEmpty ? 'Parrainage enregistré.' : parts.join(' • ');
  }

  String get shareText {
    final c = code?.trim();

    if (c == null || c.isEmpty) {
      return 'Rejoins DistribPay et gagne un bonus de bienvenue après ton premier transfert P2P qualifié.';
    }

    return 'Rejoins DistribPay avec mon code de parrainage : $c. '
        'Après ton premier transfert P2P qualifié, nous recevons chacun ${fmtFcfa(rewardAmount)}.';
  }

  String get qrText {
    final c = code?.trim();
    if (c == null || c.isEmpty) return '';
    return 'DP|REF|$c';
  }

  Future<void> loadAll() async {
    busy = true;
    error = '';
    notifyListeners();

    try {
      final me = await ReferralApiService.fetchMe();
      _readMe(me);

      final referralsData = await ReferralApiService.fetchReferrals();
      _readReferrals(referralsData);

      final rewardsData = await ReferralApiService.fetchRewards();
      _readRewards(rewardsData);
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> loadMe() async {
    busy = true;
    error = '';
    notifyListeners();

    try {
      final me = await ReferralApiService.fetchMe();
      _readMe(me);
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> createCode(String value) async {
    busy = true;
    error = '';
    notifyListeners();

    try {
      final data = await ReferralApiService.setCode(code: value);

      code = _emptyToNull(_toStr(data['code']));
      isLocked = data['isLocked'] == true;
      isActive = data['isActive'] != false;

      await loadAll();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      busy = false;
      notifyListeners();
      rethrow;
    }
  }

  void _readMe(Map<String, dynamic> data) {
    code = _emptyToNull(_toStr(data['code']));
    isLocked = data['isLocked'] == true;
    isActive = data['isActive'] != false;

    final statsRaw = data['stats'];
    final stats = statsRaw is Map
        ? Map<String, dynamic>.from(statsRaw)
        : <String, dynamic>{};

    totalReferrals = _toInt(stats['totalReferrals']);
    qualifiedReferrals = _toInt(stats['qualifiedReferrals']);
    rewardedReferrals = _toInt(stats['rewardedReferrals']);
    pendingReferrals = _toInt(stats['pendingReferrals']);
    blockedReferrals = _toInt(stats['blockedReferrals']);
    totalEarned = _toInt(stats['totalEarned']);
    remaining = _toInt(stats['remaining']);
    rewardAmount = _toInt(stats['rewardAmount'], fallback: 500);
    minQualifiedAmount = _toInt(stats['minQualifiedAmount'], fallback: 1000);
    maxEarnings = _toInt(stats['maxEarnings'], fallback: 50000);

    sponsor = ReferralSponsor.fromAny(
      data['myReferrer'] ??
          data['sponsor'] ??
          data['referredBy'] ??
          data['referred_by'] ??
          data['referrer'] ??
          data['parentReferral'] ??
          data['parent_referral'] ??
          data['usedReferral'] ??
          data['used_referral'],
      fallbackCode: data['usedReferralCode'] ??
          data['used_referral_code'] ??
          data['referralCodeUsed'] ??
          data['referral_code_used'] ??
          data['sponsorCode'] ??
          data['sponsor_code'],
      fallbackStatus: data['referralStatus'] ??
          data['referral_status'] ??
          data['sponsorStatus'] ??
          data['sponsor_status'],
    );
  }

  void _readReferrals(Map<String, dynamic> data) {
    final raw = data['items'] ?? data['referrals'] ?? data['data'];

    if (raw is! List) {
      referrals = <ReferralItem>[];
      return;
    }

    referrals = raw
        .whereType<Map>()
        .map((e) => ReferralItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  void _readRewards(Map<String, dynamic> data) {
    final raw = data['items'] ?? data['rewards'] ?? data['data'];

    if (raw is! List) {
      rewards = <ReferralRewardItem>[];
      return;
    }

    rewards = raw
        .whereType<Map>()
        .map((e) => ReferralRewardItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static String fmtFcfa(int value) {
    final s = value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );

    return '$s FCFA';
  }

  static String fmtDate(dynamic value) {
    final raw = _toStr(value);
    if (raw.isEmpty) return '-';

    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return '-';

    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yy = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mn = dt.minute.toString().padLeft(2, '0');

    return '$dd/$mm/$yy • $hh:$mn';
  }

  static int _toInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    final clean = _toStr(value).replaceAll(RegExp(r'[^0-9\-]'), '');
    return int.tryParse(clean) ?? fallback;
  }

  static String _toStr(dynamic value) {
    return (value ?? '').toString().trim();
  }

  static String? _emptyToNull(String value) {
    final v = value.trim();
    return v.isEmpty ? null : v;
  }
}

class ReferralSponsor {
  final String referralId;
  final String referrerUserId;
  final String name;
  final String? dpId;
  final String? code;
  final String status;
  final bool rewardGranted;
  final bool firstTransactionDone;
  final int firstQualifiedTransactionAmount;
  final String? firstQualifiedTransactionReference;
  final DateTime? createdAt;
  final DateTime? qualifiedAt;
  final DateTime? rewardGrantedAt;

  const ReferralSponsor({
    required this.referralId,
    required this.referrerUserId,
    required this.name,
    required this.dpId,
    required this.code,
    required this.status,
    required this.rewardGranted,
    required this.firstTransactionDone,
    required this.firstQualifiedTransactionAmount,
    required this.firstQualifiedTransactionReference,
    required this.createdAt,
    required this.qualifiedAt,
    required this.rewardGrantedAt,
  });

  bool get hasAnyVisibleData {
    return name.trim().isNotEmpty ||
        (dpId != null && dpId!.trim().isNotEmpty) ||
        (code != null && code!.trim().isNotEmpty) ||
        status.trim().isNotEmpty;
  }

  String get statusLabel {
    final s = status.trim().toUpperCase();

    switch (s) {
      case 'REWARDED':
        return 'Récompensé';
      case 'QUALIFIED':
        return 'Qualifié';
      case 'PENDING':
        return 'En attente';
      case 'BLOCKED':
        return 'Bloqué';
      case 'CAP_REACHED':
        return 'Plafond atteint';
      case 'CANCELLED':
        return 'Annulé';
      case 'FAILED':
        return 'Échoué';
      default:
        return s.isEmpty ? 'Non disponible' : s;
    }
  }

  factory ReferralSponsor.fromAny(
    dynamic value, {
    dynamic fallbackCode,
    dynamic fallbackStatus,
  }) {
    if (value is Map) {
      return ReferralSponsor.fromJson(
        Map<String, dynamic>.from(value),
        fallbackCode: fallbackCode,
        fallbackStatus: fallbackStatus,
      );
    }

    final code = _emptyToNull(_toStr(fallbackCode));
    final status = _toStr(fallbackStatus);

    if (code == null && status.isEmpty) {
      return const ReferralSponsor.empty();
    }

    return ReferralSponsor(
      referralId: '',
      referrerUserId: '',
      name: '',
      dpId: null,
      code: code,
      status: status,
      rewardGranted: false,
      firstTransactionDone: false,
      firstQualifiedTransactionAmount: 0,
      firstQualifiedTransactionReference: null,
      createdAt: null,
      qualifiedAt: null,
      rewardGrantedAt: null,
    );
  }

  factory ReferralSponsor.fromJson(
    Map<String, dynamic> json, {
    dynamic fallbackCode,
    dynamic fallbackStatus,
  }) {
    final nestedUserRaw = json['user'] ??
        json['referrer'] ??
        json['referrerUser'] ??
        json['referrer_user'] ??
        json['parent'] ??
        json['sponsor'];

    final nestedUser = nestedUserRaw is Map
        ? Map<String, dynamic>.from(nestedUserRaw)
        : <String, dynamic>{};

    final firstName = _toStr(
      json['first_name'] ??
          json['firstName'] ??
          nestedUser['first_name'] ??
          nestedUser['firstName'],
    );

    final lastName = _toStr(
      json['last_name'] ??
          json['lastName'] ??
          nestedUser['last_name'] ??
          nestedUser['lastName'],
    );

    final joinedName =
        [firstName, lastName].where((v) => v.isNotEmpty).join(' ');

    final name = _firstNonEmpty([
      json['name'],
      json['full_name'],
      json['fullName'],
      json['displayName'],
      nestedUser['name'],
      nestedUser['full_name'],
      nestedUser['fullName'],
      nestedUser['displayName'],
      joinedName,
    ]);

    final dpId = _emptyToNull(
      _firstNonEmpty([
        json['dpId'],
        json['dp_id'],
        json['public_id'],
        json['publicId'],
        nestedUser['dpId'],
        nestedUser['dp_id'],
        nestedUser['public_id'],
        nestedUser['publicId'],
      ]),
    );

    final code = _emptyToNull(
      _firstNonEmpty([
        json['code'],
        json['referralCode'],
        json['referral_code'],
        json['usedReferralCode'],
        json['used_referral_code'],
        json['sponsorCode'],
        json['sponsor_code'],
        fallbackCode,
      ]),
    );

    final status = _firstNonEmpty([
      json['status'],
      json['referralStatus'],
      json['referral_status'],
      fallbackStatus,
    ]);

    return ReferralSponsor(
      referralId: _toStr(json['referralId'] ?? json['_id'] ?? json['id']),
      referrerUserId: _toStr(
        json['referrerUserId'] ??
            json['referrer_user_id'] ??
            nestedUser['_id'] ??
            nestedUser['id'],
      ),
      name: name,
      dpId: dpId,
      code: code,
      status: status,
      rewardGranted:
          json['rewardGranted'] == true || json['reward_granted'] == true,
      firstTransactionDone: json['firstTransactionDone'] == true ||
          json['refereeFirstTransactionDone'] == true ||
          json['referee_first_transaction_done'] == true,
      firstQualifiedTransactionAmount: _toInt(
        json['firstQualifiedTransactionAmount'] ??
            json['first_qualified_transaction_amount'],
      ),
      firstQualifiedTransactionReference: _emptyToNull(
        _toStr(
          json['firstQualifiedTransactionReference'] ??
              json['first_qualified_transaction_reference'],
        ),
      ),
      createdAt: _toDate(json['createdAt'] ?? json['created_at']),
      qualifiedAt: _toDate(
        json['qualifiedAt'] ??
            json['qualified_at'] ??
            json['firstQualifiedTransactionAt'] ??
            json['first_qualified_transaction_at'],
      ),
      rewardGrantedAt: _toDate(
        json['rewardGrantedAt'] ?? json['reward_granted_at'],
      ),
    );
  }

  const ReferralSponsor.empty()
      : referralId = '',
        referrerUserId = '',
        name = '',
        dpId = null,
        code = null,
        status = '',
        rewardGranted = false,
        firstTransactionDone = false,
        firstQualifiedTransactionAmount = 0,
        firstQualifiedTransactionReference = null,
        createdAt = null,
        qualifiedAt = null,
        rewardGrantedAt = null;

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    final clean = _toStr(value).replaceAll(RegExp(r'[^0-9\-]'), '');
    return int.tryParse(clean) ?? 0;
  }

  static String _toStr(dynamic value) {
    return (value ?? '').toString().trim();
  }

  static String _firstNonEmpty(List<dynamic> values) {
    for (final value in values) {
      final s = _toStr(value);
      if (s.isNotEmpty) return s;
    }

    return '';
  }

  static String? _emptyToNull(String value) {
    final v = value.trim();
    return v.isEmpty ? null : v;
  }

  static DateTime? _toDate(dynamic value) {
    final raw = _toStr(value);
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }
}

class ReferralItem {
  final String referralId;
  final String refereeUserId;
  final String name;
  final String? dpId;
  final String status;
  final bool rewardGranted;
  final bool firstTransactionDone;
  final int firstQualifiedTransactionAmount;
  final String? firstQualifiedTransactionReference;
  final DateTime? createdAt;
  final DateTime? qualifiedAt;
  final DateTime? rewardGrantedAt;

  const ReferralItem({
    required this.referralId,
    required this.refereeUserId,
    required this.name,
    required this.dpId,
    required this.status,
    required this.rewardGranted,
    required this.firstTransactionDone,
    required this.firstQualifiedTransactionAmount,
    required this.firstQualifiedTransactionReference,
    required this.createdAt,
    required this.qualifiedAt,
    required this.rewardGrantedAt,
  });

  String get statusLabel {
    final s = status.trim().toUpperCase();

    switch (s) {
      case 'REWARDED':
        return 'Récompensé';
      case 'QUALIFIED':
        return 'Qualifié';
      case 'PENDING':
        return 'En attente';
      case 'BLOCKED':
        return 'Bloqué';
      case 'CAP_REACHED':
        return 'Plafond atteint';
      case 'CANCELLED':
        return 'Annulé';
      case 'FAILED':
        return 'Échoué';
      default:
        return s.isEmpty ? 'Non disponible' : s;
    }
  }

  factory ReferralItem.fromJson(Map<String, dynamic> json) {
    return ReferralItem(
      referralId: _toStr(json['referralId'] ?? json['_id'] ?? json['id']),
      refereeUserId: _toStr(
        json['refereeUserId'] ?? json['referee_user_id'],
      ),
      name: _toStr(json['name']).isEmpty
          ? 'Utilisateur DistribPay'
          : _toStr(json['name']),
      dpId: _toStr(json['dpId'] ?? json['dp_id']).isEmpty
          ? null
          : _toStr(json['dpId'] ?? json['dp_id']),
      status:
          _toStr(json['status']).isEmpty ? 'PENDING' : _toStr(json['status']),
      rewardGranted:
          json['rewardGranted'] == true || json['reward_granted'] == true,
      firstTransactionDone: json['firstTransactionDone'] == true ||
          json['refereeFirstTransactionDone'] == true ||
          json['referee_first_transaction_done'] == true,
      firstQualifiedTransactionAmount: _toInt(
        json['firstQualifiedTransactionAmount'] ??
            json['first_qualified_transaction_amount'],
      ),
      firstQualifiedTransactionReference: _toStr(
        json['firstQualifiedTransactionReference'] ??
            json['first_qualified_transaction_reference'],
      ).isEmpty
          ? null
          : _toStr(
              json['firstQualifiedTransactionReference'] ??
                  json['first_qualified_transaction_reference'],
            ),
      createdAt: _toDate(json['createdAt'] ?? json['created_at']),
      qualifiedAt: _toDate(
        json['qualifiedAt'] ??
            json['qualified_at'] ??
            json['firstQualifiedTransactionAt'] ??
            json['first_qualified_transaction_at'],
      ),
      rewardGrantedAt: _toDate(
        json['rewardGrantedAt'] ?? json['reward_granted_at'],
      ),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    final clean = _toStr(value).replaceAll(RegExp(r'[^0-9\-]'), '');
    return int.tryParse(clean) ?? 0;
  }

  static String _toStr(dynamic value) {
    return (value ?? '').toString().trim();
  }

  static DateTime? _toDate(dynamic value) {
    final raw = _toStr(value);
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }
}

class ReferralRewardItem {
  final String rewardId;
  final String? referralId;
  final int amount;
  final String currency;
  final String reason;
  final String? reference;
  final String channel;
  final String role;
  final DateTime? createdAt;

  const ReferralRewardItem({
    required this.rewardId,
    required this.referralId,
    required this.amount,
    required this.currency,
    required this.reason,
    required this.reference,
    required this.channel,
    required this.role,
    required this.createdAt,
  });

  String get roleLabel {
    final r = role.trim().toUpperCase();

    switch (r) {
      case 'REFERRER':
        return 'Parrain';
      case 'REFEREE':
        return 'Filleul';
      default:
        return 'Utilisateur';
    }
  }

  factory ReferralRewardItem.fromJson(Map<String, dynamic> json) {
    final metaRaw = json['meta'];
    final meta = metaRaw is Map
        ? Map<String, dynamic>.from(metaRaw)
        : <String, dynamic>{};

    return ReferralRewardItem(
      rewardId: _toStr(json['rewardId'] ?? json['_id'] ?? json['id']),
      referralId: _toStr(json['referralId'] ?? json['referral_id']).isEmpty
          ? null
          : _toStr(json['referralId'] ?? json['referral_id']),
      amount: _toInt(json['amount']),
      currency:
          _toStr(json['currency']).isEmpty ? 'XOF' : _toStr(json['currency']),
      reason: _toStr(json['reason']).isEmpty
          ? 'REFERRAL_BONUS'
          : _toStr(json['reason']),
      reference:
          _toStr(json['reference']).isEmpty ? null : _toStr(json['reference']),
      channel: _toStr(json['channel']).isEmpty
          ? 'referral'
          : _toStr(json['channel']),
      role: _toStr(json['role'] ?? meta['role']),
      createdAt: _toDate(json['createdAt'] ?? json['created_at']),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    final clean = _toStr(value).replaceAll(RegExp(r'[^0-9\-]'), '');
    return int.tryParse(clean) ?? 0;
  }

  static String _toStr(dynamic value) {
    return (value ?? '').toString().trim();
  }

  static DateTime? _toDate(dynamic value) {
    final raw = _toStr(value);
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }
}
