import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'package:distribpay/core/api/api_client.dart';

class ReferralScreen extends StatefulWidget {
  final String userName;
  final String userId;

  const ReferralScreen({
    super.key,
    required this.userName,
    required this.userId,
  });

  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  bool _loading = true;
  bool _submitting = false;

  String? _code;
  bool _isLocked = false;
  bool _isActive = true;

  int _totalReferrals = 0;
  int _qualifiedReferrals = 0;
  int _rewardedReferrals = 0;
  int _pendingReferrals = 0;
  int _blockedReferrals = 0;
  int _totalEarned = 0;
  int _remaining = 50000;
  int _rewardAmount = 500;
  int _minAmount = 1000;

  _ReferralSponsor? _sponsor;

  final TextEditingController _codeCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadReferral();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  String _formatFcfa(int value) {
    return '${value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        )} FCFA';
  }

  String _suggestCode() {
    final base = widget.userName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');

    final suffix = widget.userId
        .replaceAll('DP-', '')
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
        .trim();

    final namePart = base.isEmpty ? 'distribpay' : base;
    final idPart = suffix.length >= 3 ? suffix.substring(0, 3) : '500';

    return '${namePart.substring(0, namePart.length.clamp(1, 8))}$idPart';
  }

  int _toInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    final clean = (value ?? '').toString().replaceAll(RegExp(r'[^0-9\-]'), '');
    return int.tryParse(clean) ?? fallback;
  }

  String _toStr(dynamic value) {
    return (value ?? '').toString().trim();
  }

  Future<void> _loadReferral() async {
    if (mounted) {
      setState(() => _loading = true);
    }

    try {
      final data = await ApiClient.get('/referral/me');

      final code = _toStr(data['code']);
      final statsRaw = data['stats'];
      final stats = statsRaw is Map
          ? Map<String, dynamic>.from(statsRaw)
          : <String, dynamic>{};

      final sponsor = _ReferralSponsor.fromAny(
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

      if (!mounted) return;

      setState(() {
        _code = code.isEmpty ? null : code;
        _isLocked = data['isLocked'] == true;
        _isActive = data['isActive'] != false;

        _totalReferrals = _toInt(stats['totalReferrals']);
        _qualifiedReferrals = _toInt(stats['qualifiedReferrals']);
        _rewardedReferrals = _toInt(stats['rewardedReferrals']);
        _pendingReferrals = _toInt(stats['pendingReferrals']);
        _blockedReferrals = _toInt(stats['blockedReferrals']);
        _totalEarned = _toInt(stats['totalEarned']);
        _remaining = _toInt(stats['remaining'], fallback: 50000);
        _rewardAmount = _toInt(stats['rewardAmount'], fallback: 500);
        _minAmount = _toInt(stats['minQualifiedAmount'], fallback: 1000);

        _sponsor = sponsor.hasAnyVisibleData ? sponsor : null;

        if (_code == null && _codeCtrl.text.trim().isEmpty) {
          _codeCtrl.text = _suggestCode();
        }

        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  Future<void> _createCode() async {
    if (_submitting) return;

    final raw = _codeCtrl.text.trim().toLowerCase();

    if (raw.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le code doit contenir au moins 4 caractères.'),
        ),
      );
      return;
    }

    if (!RegExp(r'^[a-z0-9._-]+$').hasMatch(raw)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Utilise uniquement lettres, chiffres, point, tiret.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      final data = await ApiClient.post(
        '/referral/code',
        body: {
          'code': raw,
        },
      );

      final createdCode =
          _toStr(data['code']).isEmpty ? raw : _toStr(data['code']);

      if (!mounted) return;

      setState(() {
        _code = createdCode;
        _isLocked = data['isLocked'] == true;
        _isActive = data['isActive'] != false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Code de parrainage créé.'),
        ),
      );

      await _loadReferral();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _copyCode() async {
    final code = _code?.trim();
    if (code == null || code.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: code));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Code copié.'),
      ),
    );
  }

  Future<void> _shareCode() async {
    final code = _code?.trim();
    if (code == null || code.isEmpty) return;

    final message = 'Rejoins DistribPay avec mon code de parrainage : $code. '
        'Après ton premier transfert P2P qualifié, nous recevons chacun ${_formatFcfa(_rewardAmount)}.';

    await Share.share(message);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final compact = width < 390;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0F14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D0F14),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        toolbarHeight: 50,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, size: 21),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Parrainage',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 15.2 : 16,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              '${_formatFcfa(_rewardAmount)} + ${_formatFcfa(_rewardAmount)}',
              style: TextStyle(
                fontSize: compact ? 10.7 : 11.2,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.66),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _loading ? null : _loadReferral,
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadReferral,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            compact ? 14 : 16,
            10,
            compact ? 14 : 16,
            24,
          ),
          children: [
            _HeroCard(
              compact: compact,
              rewardAmount: _rewardAmount,
              minAmount: _minAmount,
            ),
            const SizedBox(height: 12),
            if (_loading)
              const _LoadingCard()
            else ...[
              if (_sponsor != null) ...[
                _SponsorCard(
                  compact: compact,
                  sponsor: _sponsor!,
                ),
                const SizedBox(height: 12),
              ],
              if (_code == null)
                _CreateCodeCard(
                  compact: compact,
                  controller: _codeCtrl,
                  submitting: _submitting,
                  onCreate: _createCode,
                )
              else
                _MyCodeCard(
                  compact: compact,
                  code: _code!,
                  isLocked: _isLocked,
                  isActive: _isActive,
                  onCopy: _copyCode,
                  onShare: _shareCode,
                ),
            ],
            const SizedBox(height: 12),
            _StatsCard(
              compact: compact,
              totalReferrals: _totalReferrals,
              qualifiedReferrals: _qualifiedReferrals,
              rewardedReferrals: _rewardedReferrals,
              pendingReferrals: _pendingReferrals,
              blockedReferrals: _blockedReferrals,
              totalEarned: _totalEarned,
              remaining: _remaining,
              formatFcfa: _formatFcfa,
            ),
            const SizedBox(height: 12),
            _HowItWorksCard(
              compact: compact,
              rewardAmount: _rewardAmount,
            ),
            const SizedBox(height: 12),
            _HistoryCard(
              compact: compact,
              totalEarned: _totalEarned,
              formatFcfa: _formatFcfa,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReferralSponsor {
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

  const _ReferralSponsor({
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

  const _ReferralSponsor.empty()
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

  factory _ReferralSponsor.fromAny(
    dynamic value, {
    dynamic fallbackCode,
    dynamic fallbackStatus,
  }) {
    if (value is Map) {
      return _ReferralSponsor.fromJson(
        Map<String, dynamic>.from(value),
        fallbackCode: fallbackCode,
        fallbackStatus: fallbackStatus,
      );
    }

    final code = _emptyToNull(_toStr(fallbackCode));
    final status = _toStr(fallbackStatus);

    if (code == null && status.isEmpty) {
      return const _ReferralSponsor.empty();
    }

    return _ReferralSponsor(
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

  factory _ReferralSponsor.fromJson(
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

    return _ReferralSponsor(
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

class _HeroCard extends StatelessWidget {
  final bool compact;
  final int rewardAmount;
  final int minAmount;

  const _HeroCard({
    required this.compact,
    required this.rewardAmount,
    required this.minAmount,
  });

  String _fmt(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF8B3DFF),
            Color(0xFF421B98),
            Color(0xFF151A2A),
          ],
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 22,
            offset: const Offset(0, 12),
            color: const Color(0xFF7C3AED).withValues(alpha: 0.22),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.card_giftcard_rounded,
            color: Colors.white,
            size: compact ? 24 : 26,
          ),
          const SizedBox(height: 12),
          Text(
            'Invite un proche',
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 18 : 19.5,
              fontWeight: FontWeight.w900,
              height: 1.08,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Le bonus est accordé uniquement après le premier transfert P2P effectué par le filleul.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.86),
              fontSize: compact ? 12.2 : 12.8,
              fontWeight: FontWeight.w600,
              height: 1.32,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 12,
              vertical: compact ? 9 : 10,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.payments_rounded,
                  color: Color(0xFFB9FF89),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Minimum : ${_fmt(minAmount)} FCFA',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compact ? 11.4 : 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${_fmt(rewardAmount)} + ${_fmt(rewardAmount)}',
                  style: TextStyle(
                    color: const Color(0xFFB9FF89),
                    fontSize: compact ? 11.4 : 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SponsorCard extends StatelessWidget {
  final bool compact;
  final _ReferralSponsor sponsor;

  const _SponsorCard({
    required this.compact,
    required this.sponsor,
  });

  @override
  Widget build(BuildContext context) {
    final name = sponsor.name.trim().isEmpty
        ? 'Parrain DistribPay'
        : sponsor.name.trim();

    return _SurfaceCard(
      compact: compact,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mon parrain',
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 14 : 14.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                height: 42,
                width: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF8B3DFF).withValues(alpha: 0.18),
                  border: Border.all(
                    color: const Color(0xFF8B3DFF).withValues(alpha: 0.24),
                  ),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Color(0xFFD2B7FF),
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 13.2 : 13.8,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (sponsor.dpId != null && sponsor.dpId!.isNotEmpty)
                          sponsor.dpId!,
                        if (sponsor.code != null && sponsor.code!.isNotEmpty)
                          'Code : ${sponsor.code}',
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.62),
                        fontSize: compact ? 11.1 : 11.6,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFF101722),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.055),
              ),
            ),
            child: Column(
              children: [
                _MiniInfoLine(
                  label: 'Statut',
                  value: sponsor.statusLabel,
                  accent: sponsor.rewardGranted
                      ? const Color(0xFF8DFF8A)
                      : const Color(0xFFFFD166),
                ),
                const SizedBox(height: 8),
                _MiniInfoLine(
                  label: 'Premier transfert du filleul',
                  value:
                      sponsor.firstTransactionDone ? 'Effectué' : 'En attente',
                ),
                if (sponsor.firstQualifiedTransactionReference != null) ...[
                  const SizedBox(height: 8),
                  _MiniInfoLine(
                    label: 'Référence',
                    value: sponsor.firstQualifiedTransactionReference!,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateCodeCard extends StatelessWidget {
  final bool compact;
  final TextEditingController controller;
  final bool submitting;
  final VoidCallback onCreate;

  const _CreateCodeCard({
    required this.compact,
    required this.controller,
    required this.submitting,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      compact: compact,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Créer ton code',
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 14 : 14.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Ce code sera verrouillé après création.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: compact ? 11.2 : 11.7,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            textCapitalization: TextCapitalization.none,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              hintText: 'ex : jean500',
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.35),
              ),
              filled: true,
              fillColor: const Color(0xFF101722),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: compact ? 44 : 46,
            child: ElevatedButton(
              onPressed: submitting ? null : onCreate,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8B3DFF),
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    const Color(0xFF8B3DFF).withValues(alpha: 0.38),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: submitting
                  ? const SizedBox(
                      height: 17,
                      width: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Créer mon code',
                      style: TextStyle(
                        fontSize: compact ? 12.5 : 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MyCodeCard extends StatelessWidget {
  final bool compact;
  final String code;
  final bool isLocked;
  final bool isActive;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  const _MyCodeCard({
    required this.compact,
    required this.code,
    required this.isLocked,
    required this.isActive,
    required this.onCopy,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      compact: compact,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mon code de parrainage',
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 14 : 14.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: const Color(0xFF101722),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: const Color(0xFF8B3DFF).withValues(alpha: 0.24),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SelectableText(
                    code,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compact ? 16 : 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? const Color(0xFF8DFF8A).withValues(alpha: 0.10)
                        : Colors.red.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isLocked
                        ? 'Verrouillé'
                        : isActive
                            ? 'Actif'
                            : 'Inactif',
                    style: TextStyle(
                      color: isActive
                          ? const Color(0xFF8DFF8A)
                          : const Color(0xFFFF8A8A),
                      fontSize: 10.4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: compact ? 42 : 44,
                  child: ElevatedButton.icon(
                    onPressed: onCopy,
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: const Text('Copier'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF263142),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: compact ? 42 : 44,
                  child: ElevatedButton.icon(
                    onPressed: onShare,
                    icon: const Icon(Icons.share_rounded, size: 17),
                    label: const Text('Partager'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B3DFF),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final bool compact;
  final int totalReferrals;
  final int qualifiedReferrals;
  final int rewardedReferrals;
  final int pendingReferrals;
  final int blockedReferrals;
  final int totalEarned;
  final int remaining;
  final String Function(int) formatFcfa;

  const _StatsCard({
    required this.compact,
    required this.totalReferrals,
    required this.qualifiedReferrals,
    required this.rewardedReferrals,
    required this.pendingReferrals,
    required this.blockedReferrals,
    required this.totalEarned,
    required this.remaining,
    required this.formatFcfa,
  });

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      compact: compact,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mes statistiques',
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 14 : 14.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          _StatLine(
            icon: Icons.people_alt_outlined,
            label: 'Filleuls inscrits',
            value: '$totalReferrals',
          ),
          const SizedBox(height: 10),
          _StatLine(
            icon: Icons.hourglass_bottom_rounded,
            label: 'En attente',
            value: '$pendingReferrals',
          ),
          const SizedBox(height: 10),
          _StatLine(
            icon: Icons.verified_rounded,
            label: 'Filleuls qualifiés',
            value: '$qualifiedReferrals',
          ),
          const SizedBox(height: 10),
          _StatLine(
            icon: Icons.card_giftcard_rounded,
            label: 'Récompensés',
            value: '$rewardedReferrals',
          ),
          if (blockedReferrals > 0) ...[
            const SizedBox(height: 10),
            _StatLine(
              icon: Icons.block_rounded,
              label: 'Bloqués',
              value: '$blockedReferrals',
              accent: const Color(0xFFFF8A8A),
            ),
          ],
          const SizedBox(height: 10),
          _StatLine(
            icon: Icons.savings_outlined,
            label: 'Total gagné',
            value: formatFcfa(totalEarned),
            accent: const Color(0xFF8DFF8A),
          ),
          const SizedBox(height: 10),
          _StatLine(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Plafond restant',
            value: formatFcfa(remaining),
          ),
        ],
      ),
    );
  }
}

class _HowItWorksCard extends StatelessWidget {
  final bool compact;
  final int rewardAmount;

  const _HowItWorksCard({
    required this.compact,
    required this.rewardAmount,
  });

  String _fmt(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      compact: compact,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Comment ça marche',
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 14 : 14.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          const _StepLine(
            index: '1',
            text: 'Le filleul utilise ton code pendant son inscription.',
          ),
          const SizedBox(height: 10),
          const _StepLine(
            index: '2',
            text:
                'Le bonus ne se déclenche pas quand le filleul reçoit de l’argent.',
          ),
          const SizedBox(height: 10),
          const _StepLine(
            index: '3',
            text:
                'Le filleul doit effectuer lui-même son premier transfert P2P qualifié.',
          ),
          const SizedBox(height: 10),
          _StepLine(
            index: '4',
            text:
                'Vous recevez chacun ${_fmt(rewardAmount)} FCFA une seule fois.',
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final bool compact;
  final int totalEarned;
  final String Function(int) formatFcfa;

  const _HistoryCard({
    required this.compact,
    required this.totalEarned,
    required this.formatFcfa,
  });

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      compact: compact,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Historique des gains',
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 14 : 14.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF101722),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
            child: totalEarned <= 0
                ? Text(
                    'Aucun gain de parrainage pour le moment.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.68),
                      fontSize: compact ? 12.1 : 12.6,
                      fontWeight: FontWeight.w500,
                    ),
                  )
                : _StatLine(
                    icon: Icons.payments_rounded,
                    label: 'Total gagné',
                    value: formatFcfa(totalEarned),
                    accent: const Color(0xFF8DFF8A),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  final bool compact;
  final Widget child;

  const _SurfaceCard({
    required this.compact,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 15),
      decoration: BoxDecoration(
        color: const Color(0xFF151A22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.055),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 14,
            offset: const Offset(0, 8),
            color: Colors.black.withValues(alpha: 0.22),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const _SurfaceCard(
      compact: false,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(10),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? accent;

  const _StatLine({
    required this.icon,
    required this.label,
    required this.value,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final color = accent ?? Colors.white;

    return Row(
      children: [
        Icon(
          icon,
          size: 17,
          color: Colors.white.withValues(alpha: 0.68),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 12.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          textAlign: TextAlign.right,
          style: TextStyle(
            color: color,
            fontSize: 12.4,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _MiniInfoLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? accent;

  const _MiniInfoLine({
    required this.label,
    required this.value,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 11.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent ?? Colors.white,
              fontSize: 11.6,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  final String index;
  final String text;

  const _StepLine({
    required this.index,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 24,
          width: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF8B3DFF).withValues(alpha: 0.18),
          ),
          child: Text(
            index,
            style: const TextStyle(
              color: Color(0xFFD2B7FF),
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 12.2,
              height: 1.32,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
