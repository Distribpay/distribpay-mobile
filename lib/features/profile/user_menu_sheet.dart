import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:distribpay/features/profile/security/otp_verification_screen.dart';
import 'package:distribpay/features/profile/security/change_pin_screen.dart';
import 'package:distribpay/features/profile/security/replace_card_screen.dart';

import 'package:distribpay/features/auth/login/login_screen.dart';
import 'package:distribpay/core/auth/auto_login_service.dart';
import 'package:distribpay/features/auth/user_api_service.dart';

import 'package:distribpay/features/profile/profile_header.dart';
import 'package:distribpay/features/profile/profile_section.dart';
import 'package:distribpay/features/support/support_screen.dart';

import 'package:distribpay/features/referral/referral_service.dart';
import 'package:distribpay/features/referral/referral_screen.dart';

class UserMenuSheet extends StatefulWidget {
  final String userName;
  final String userId;
  final String accountTypeLabel;
  final String initials;

  const UserMenuSheet({
    super.key,
    required this.userName,
    required this.userId,
    required this.accountTypeLabel,
    this.initials = "U",
  });

  @override
  State<UserMenuSheet> createState() => _UserMenuSheetState();
}

class _UserMenuSheetState extends State<UserMenuSheet>
    with WidgetsBindingObserver {
  bool notificationsEnabled = true;

  KycStatus _kycStatus = KycStatus.none;
  bool _loadingKyc = true;

  String _contact = '';
  bool _deviceRecognized = false;
  bool _loadingMeta = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadMenuData();
    _loadReferralDataSafely();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;

    if (state == AppLifecycleState.resumed) {
      _loadMenuData();
      _loadReferralDataSafely();
    }
  }

  Future<void> _loadReferralDataSafely() async {
    Future.microtask(() async {
      if (!mounted) return;

      try {
        await context.read<ReferralService>().loadAll();
      } catch (_) {
        // Le menu doit rester utilisable même si le service parrainage échoue.
      }
    });
  }

  KycStatus _statusFromRawValue(String raw, {bool verified = false}) {
    final normalized = raw.trim().toLowerCase();

    if (verified ||
        normalized == 'approved' ||
        normalized == 'verified' ||
        normalized == 'validated' ||
        normalized == 'success') {
      return KycStatus.approved;
    }

    if (normalized == 'pending' ||
        normalized == 'submitted' ||
        normalized == 'in_review' ||
        normalized == 'under_review' ||
        normalized == 'processing') {
      return KycStatus.pending;
    }

    if (normalized == 'rejected' ||
        normalized == 'failed' ||
        normalized == 'declined') {
      return KycStatus.rejected;
    }

    return KycStatus.none;
  }

  String _extractKycRawStatusFromApi(Map<String, dynamic> data) {
    final directCandidates = [
      data['kyc_status'],
      data['kycStatus'],
      data['verification_status'],
      data['verificationStatus'],
      data['status_kyc'],
      data['statusKyc'],
    ];

    for (final value in directCandidates) {
      final v = (value ?? '').toString().trim();
      if (v.isNotEmpty) return v;
    }

    final nestedKyc = data['kyc'];
    if (nestedKyc is Map) {
      final nested = Map<String, dynamic>.from(nestedKyc);

      final nestedCandidates = [
        nested['status'],
        nested['kyc_status'],
        nested['kycStatus'],
        nested['verification_status'],
        nested['verificationStatus'],
      ];

      for (final value in nestedCandidates) {
        final v = (value ?? '').toString().trim();
        if (v.isNotEmpty) return v;
      }
    }

    return '';
  }

  bool _extractKycVerifiedFromApi(Map<String, dynamic> data) {
    final directCandidates = [
      data['kyc_verified'],
      data['kycVerified'],
      data['is_kyc_verified'],
      data['isKycVerified'],
      data['verified'],
      data['is_verified'],
    ];

    for (final value in directCandidates) {
      if (value is bool) return value;
      if (value is num) return value != 0;

      final text = (value ?? '').toString().trim().toLowerCase();
      if (text == 'true' || text == '1' || text == 'yes') return true;
      if (text == 'false' || text == '0' || text == 'no') return false;
    }

    final nestedKyc = data['kyc'];
    if (nestedKyc is Map) {
      final nested = Map<String, dynamic>.from(nestedKyc);

      final nestedCandidates = [
        nested['verified'],
        nested['isVerified'],
        nested['kyc_verified'],
        nested['kycVerified'],
      ];

      for (final value in nestedCandidates) {
        if (value is bool) return value;
        if (value is num) return value != 0;

        final text = (value ?? '').toString().trim().toLowerCase();
        if (text == 'true' || text == '1' || text == 'yes') return true;
        if (text == 'false' || text == '0' || text == 'no') return false;
      }
    }

    return false;
  }

  String _extractContactFromApi(Map<String, dynamic> data) {
    final candidates = [
      data['contact'],
      data['phone'],
      data['phone_number'],
      data['phoneNumber'],
      data['msisdn'],
    ];

    for (final value in candidates) {
      final v = (value ?? '').toString().trim();
      if (v.isNotEmpty) return v;
    }

    return '';
  }

  Future<void> _persistResolvedKyc(KycStatus status) async {
    if (status == KycStatus.approved) {
      await AutoLoginService.setKycVerified(true);
      await AutoLoginService.setKycStatus('approved');
      return;
    }

    if (status == KycStatus.pending) {
      await AutoLoginService.setKycVerified(false);
      await AutoLoginService.setKycStatus('pending');
      return;
    }

    if (status == KycStatus.rejected) {
      await AutoLoginService.setKycVerified(false);
      await AutoLoginService.setKycStatus('rejected');
      return;
    }

    await AutoLoginService.setKycVerified(false);
    await AutoLoginService.setKycStatus('none');
  }

  Future<void> _loadMenuData() async {
    if (mounted) {
      setState(() {
        _loadingKyc = true;
        _loadingMeta = true;
      });
    }

    try {
      final savedVerified = await AutoLoginService.isKycVerified();
      final savedStatus = (await AutoLoginService.getKycStatus()).trim();
      final savedContact = await AutoLoginService.getSavedContact();
      final recognized = await AutoLoginService.isDeviceRecognized();

      KycStatus resolvedStatus = _statusFromRawValue(
        savedStatus,
        verified: savedVerified,
      );

      String resolvedContact = (savedContact ?? '').trim();

      try {
        final data = await UserApiService.fetchMe();

        final apiStatusRaw = _extractKycRawStatusFromApi(data);
        final apiVerified = _extractKycVerifiedFromApi(data);
        final apiContact = _extractContactFromApi(data);

        final apiResolvedStatus = _statusFromRawValue(
          apiStatusRaw,
          verified: apiVerified,
        );

        if (apiStatusRaw.isNotEmpty || apiVerified) {
          resolvedStatus = apiResolvedStatus;
          await _persistResolvedKyc(resolvedStatus);
        }

        if (apiContact.isNotEmpty) {
          resolvedContact = apiContact;
        }
      } catch (_) {
        // Fallback silencieux sur le cache local.
      }

      if (!mounted) return;

      setState(() {
        _kycStatus = resolvedStatus;
        _contact = resolvedContact;
        _deviceRecognized = recognized;
        _loadingKyc = false;
        _loadingMeta = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _kycStatus = KycStatus.none;
        _contact = '';
        _deviceRecognized = false;
        _loadingKyc = false;
        _loadingMeta = false;
      });
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await AutoLoginService.logout();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _openKycFlow() async {
    Navigator.of(context).pop();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _KycStartScreen(
          userName: widget.userName,
          userId: widget.userId,
          initialStatus: _kycStatus,
          onStatusChanged: (s) async {
            await _persistResolvedKyc(s);

            if (!mounted) return;
            setState(() => _kycStatus = s);
          },
        ),
      ),
    );

    if (!mounted) return;
    await _loadMenuData();
  }

  Future<void> _openReferralFlow() async {
    final nav = Navigator.of(context);

    await nav.push(
      MaterialPageRoute(
        builder: (_) => ReferralScreen(
          userName: widget.userName,
          userId: widget.userId,
        ),
      ),
    );

    if (!mounted) return;

    try {
      await context.read<ReferralService>().loadAll();
    } catch (_) {}
  }

  Future<void> _openSupport() async {
    Navigator.of(context).pop();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SupportScreen(),
      ),
    );
  }

  String _kycSummary() {
    switch (_kycStatus) {
      case KycStatus.none:
        return 'Non vérifié';
      case KycStatus.pending:
        return 'En attente';
      case KycStatus.approved:
        return 'Vérifié';
      case KycStatus.rejected:
        return 'Rejeté';
    }
  }

  String _limitsSummary() {
    if (_kycStatus == KycStatus.approved) {
      return 'Élargies';
    }

    return 'Standard';
  }

  String _cashoutSummary() {
    return _kycStatus == KycStatus.approved ? 'Disponible' : 'Bloqué';
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return DraggableScrollableSheet(
      initialChildSize: 0.90,
      minChildSize: 0.62,
      maxChildSize: 0.96,
      builder: (_, controller) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0E1014),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            controller: controller,
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 20 + bottomInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  ProfileHeaderRef(
                    userName: widget.userName,
                    userId: widget.userId,
                    accountTypeLabel: widget.accountTypeLabel,
                    initials: _safeInitials(widget.initials, widget.userName),
                    kycStatus: _kycStatus,
                    loadingKyc: _loadingKyc,
                    topRightIcon: Icons.close_rounded,
                    onTapTopRight: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(height: 12),
                  _FintechHighlightsCard(
                    kycStatus: _kycStatus,
                    loadingKyc: _loadingKyc,
                    limitsSummary: _limitsSummary(),
                    cashoutSummary: _cashoutSummary(),
                    onTapKyc: _openKycFlow,
                  ),
                  const SizedBox(height: 12),
                  Consumer<ReferralService>(
                    builder: (context, referral, _) {
                      final rewardText =
                          '${ReferralService.fmtFcfa(referral.rewardAmount)} + ${ReferralService.fmtFcfa(referral.rewardAmount)}';

                      final totalReferrals = referral.totalReferrals;
                      final qualifiedReferrals = referral.qualifiedReferrals;

                      final filleulText = totalReferrals <= 0
                          ? 'Aucun filleul'
                          : '$qualifiedReferrals/$totalReferrals filleuls';

                      return ProfileSectionCard(
                        title: "Parrainage",
                        children: [
                          ProfileRow(
                            icon: Icons.card_giftcard_rounded,
                            label: "Parrainage",
                            subtitle: "Code, invitation, gains • $filleulText",
                            value: rewardText,
                            onTap: _openReferralFlow,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  ProfileSectionCard(
                    title: "Compte",
                    children: [
                      ProfileRow(
                        icon: Icons.badge_outlined,
                        label: "ID DistribPay",
                        subtitle: "Identifiant du compte",
                        value: widget.userId,
                        onTap: () {},
                      ),
                      ProfileRow(
                        icon: Icons.person_outline_rounded,
                        label: "Type de compte",
                        subtitle: "Catégorie actuelle",
                        value: widget.accountTypeLabel,
                        onTap: () {},
                      ),
                      ProfileRow(
                        icon: Icons.call_outlined,
                        label: "Contact",
                        subtitle: "Numéro associé",
                        value: _loadingMeta
                            ? "Chargement..."
                            : (_contact.isEmpty ? "Non renseigné" : _contact),
                        onTap: () {},
                      ),
                      ProfileRow(
                        icon: Icons.phone_android_rounded,
                        label: "Appareil reconnu",
                        subtitle: "Sécurité de connexion",
                        value: _loadingMeta
                            ? "Chargement..."
                            : (_deviceRecognized ? "Oui" : "Non"),
                        onTap: () {},
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ProfileSectionCard(
                    title: "Vérification & sécurité",
                    children: [
                      ProfileRow(
                        icon: Icons.verified_user_rounded,
                        label: "Vérification KYC",
                        subtitle: "Statut d’identité du compte",
                        trailing: _loadingKyc
                            ? const MiniLoadingChip()
                            : KycStatusChip(status: _kycStatus),
                        onTap: _openKycFlow,
                      ),
                      ProfileRow(
                        icon: Icons.shield_outlined,
                        label: "Statut de vérification",
                        subtitle: "Niveau de protection actuel",
                        value: _kycSummary(),
                        onTap: _openKycFlow,
                      ),
                      ProfileRow(
                        icon: Icons.lock_outline_rounded,
                        label: "Changer le PIN",
                        subtitle: "Mettre à jour votre code secret",
                        onTap: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => OtpVerificationScreen(
                                nextRoute: const ChangePinScreen(),
                              ),
                            ),
                          );
                        },
                      ),
                      ProfileRow(
                        icon: Icons.credit_card_outlined,
                        label: "Remplacer la carte",
                        subtitle: "Procéder à un renouvellement",
                        onTap: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => OtpVerificationScreen(
                                nextRoute: const ReplaceCardScreen(),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ProfileSectionCard(
                    title: "Paramètres généraux",
                    children: [
                      ProfileRow(
                        icon: Icons.language_rounded,
                        label: "Langue",
                        subtitle: "Préférence d’affichage",
                        value: "Français",
                        onTap: () {},
                      ),
                      ProfileRow(
                        icon: Icons.dark_mode_rounded,
                        label: "Thème",
                        subtitle: "Apparence de l’application",
                        value: "Sombre",
                        onTap: () {},
                      ),
                      ProfileRowSwitch(
                        icon: Icons.notifications_active_outlined,
                        label: "Notifications",
                        subtitle: "Recevoir les alertes du compte",
                        value: notificationsEnabled,
                        onChanged: (v) =>
                            setState(() => notificationsEnabled = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ProfileSectionCard(
                    title: "Aide & informations",
                    children: [
                      ProfileRow(
                        icon: Icons.support_agent_rounded,
                        label: "Support",
                        subtitle: "Contacter l’assistance",
                        onTap: _openSupport,
                      ),
                      ProfileRow(
                        icon: Icons.info_outline_rounded,
                        label: "À propos",
                        subtitle: "Informations sur l’application",
                        value: "DistribPay",
                        onTap: () {},
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ProfileSectionCard(
                    title: "Session",
                    children: [
                      ProfileRow(
                        icon: Icons.logout_rounded,
                        label: "Se déconnecter",
                        subtitle: "Fermer la session courante",
                        danger: true,
                        onTap: _logout,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static String _safeInitials(String initials, String name) {
    final i = initials.trim();
    if (i.isNotEmpty) return i;

    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();

    if (parts.isEmpty) return "U";

    String firstRune(String s) {
      final t = s.trim();
      if (t.isEmpty) return "";
      return String.fromCharCode(t.runes.first);
    }

    final a = firstRune(parts.first).toUpperCase();
    final b = parts.length > 1 ? firstRune(parts.last).toUpperCase() : "";
    final res = (a + b).trim();

    return res.isEmpty ? "U" : res;
  }
}

class _FintechHighlightsCard extends StatelessWidget {
  final KycStatus kycStatus;
  final bool loadingKyc;
  final String limitsSummary;
  final String cashoutSummary;
  final VoidCallback onTapKyc;

  const _FintechHighlightsCard({
    required this.kycStatus,
    required this.loadingKyc,
    required this.limitsSummary,
    required this.cashoutSummary,
    required this.onTapKyc,
  });

  String _statusLabel() {
    switch (kycStatus) {
      case KycStatus.none:
        return 'Compte non vérifié';
      case KycStatus.pending:
        return 'KYC en attente';
      case KycStatus.approved:
        return 'Compte vérifié';
      case KycStatus.rejected:
        return 'KYC rejeté';
    }
  }

  String _buttonLabel() {
    switch (kycStatus) {
      case KycStatus.none:
        return 'Vérifier mon identité';
      case KycStatus.pending:
        return 'Suivre mon dossier';
      case KycStatus.approved:
        return 'Voir mon statut KYC';
      case KycStatus.rejected:
        return 'Relancer la vérification';
    }
  }

  Color _accent() {
    switch (kycStatus) {
      case KycStatus.none:
        return const Color(0xFF9B6BFF);
      case KycStatus.pending:
        return const Color(0xFF4DA3FF);
      case KycStatus.approved:
        return const Color(0xFF5F9CFF);
      case KycStatus.rejected:
        return const Color(0xFFFF6B6B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accent();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF14161B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 18,
            offset: const Offset(0, 10),
            color: Colors.black.withValues(alpha: 0.18),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.14),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.28),
                  ),
                ),
                child: Icon(
                  Icons.verified_user_rounded,
                  color: accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loadingKyc ? 'Chargement...' : _statusLabel(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.6,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Vue rapide de votre sécurité et de vos capacités de compte.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.62),
                        fontSize: 11.4,
                        fontWeight: FontWeight.w500,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MiniStatCard(
                  label: 'KYC',
                  value: loadingKyc
                      ? '...'
                      : _statusLabel().replaceFirst('Compte ', ''),
                  accent: accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStatCard(
                  label: 'Limites',
                  value: limitsSummary,
                  accent: const Color(0xFF4DA3FF),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStatCard(
                  label: 'Cashout',
                  value: cashoutSummary,
                  accent: const Color(0xFFFFB020),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton(
              onPressed: onTapKyc,
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: kycStatus == KycStatus.approved
                    ? const Color(0xFF243B63)
                    : const Color(0xFF8D5CFF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _buttonLabel(),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.50),
              fontSize: 10.6,
              fontWeight: FontWeight.w600,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 11.2,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

class _KycStartScreen extends StatefulWidget {
  final String userName;
  final String userId;
  final KycStatus initialStatus;
  final ValueChanged<KycStatus> onStatusChanged;

  const _KycStartScreen({
    required this.userName,
    required this.userId,
    required this.initialStatus,
    required this.onStatusChanged,
  });

  @override
  State<_KycStartScreen> createState() => _KycStartScreenState();
}

class _KycStartScreenState extends State<_KycStartScreen> {
  late KycStatus _status;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
  }

  @override
  Widget build(BuildContext context) {
    final canStart = _status == KycStatus.none || _status == KycStatus.rejected;

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0F12),
        elevation: 0,
        title: const Text(
          "Vérification d’identité (KYC)",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _KycInfoCard(
              status: _status,
              userName: widget.userName,
              userId: widget.userId,
            ),
            const SizedBox(height: 14),
            Text(
              "Informations requises",
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 10),
            const _ReqLine("Nom & prénoms identiques à la pièce"),
            const _ReqLine("Date de naissance"),
            const _ReqLine("Adresse complète"),
            const _ReqLine("Pièce d’identité"),
            const _ReqLine("Photo/Selfie anti-fraude"),
            const Spacer(),
            if (canStart) ...[
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4DA3FF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    setState(() => _status = KycStatus.pending);
                    widget.onStatusChanged(KycStatus.pending);

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("KYC soumis")),
                    );
                  },
                  child: const Text(
                    "Commencer la vérification",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _KycInfoCard extends StatelessWidget {
  final KycStatus status;
  final String userName;
  final String userId;

  const _KycInfoCard({
    required this.status,
    required this.userName,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final title = _title(status);
    final subtitle = _subtitle(status);
    final color = _accent(status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.16),
              border: Border.all(color: color.withValues(alpha: 0.35)),
            ),
            child: Icon(Icons.verified_user, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.70),
                    fontWeight: FontWeight.w500,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "$userName • ID: $userId",
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _title(KycStatus s) {
    switch (s) {
      case KycStatus.none:
        return "Compte non vérifié";
      case KycStatus.pending:
        return "Vérification en cours";
      case KycStatus.approved:
        return "Compte vérifié";
      case KycStatus.rejected:
        return "Vérification rejetée";
    }
  }

  static String _subtitle(KycStatus s) {
    switch (s) {
      case KycStatus.none:
        return "Vérifie ton identité pour augmenter les plafonds.";
      case KycStatus.pending:
        return "Nous analysons tes informations.";
      case KycStatus.approved:
        return "Plafonds et fonctionnalités importantes débloqués.";
      case KycStatus.rejected:
        return "Tes informations n’ont pas pu être validées.";
    }
  }

  static Color _accent(KycStatus s) {
    switch (s) {
      case KycStatus.none:
        return const Color(0xFF9B6BFF);
      case KycStatus.pending:
        return const Color(0xFF4DA3FF);
      case KycStatus.approved:
        return const Color(0xFF5F9CFF);
      case KycStatus.rejected:
        return const Color(0xFFFF6B6B);
    }
  }
}

class _ReqLine extends StatelessWidget {
  final String text;

  const _ReqLine(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            Icons.check_circle,
            size: 18,
            color: Colors.white.withValues(alpha: 0.55),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
