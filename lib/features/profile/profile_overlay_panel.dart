import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/auth/auto_login_service.dart';
import 'package:distribpay/features/auth/user_api_service.dart';
import 'package:distribpay/features/profile/profile_section.dart';

class ProfileOverlayPanel extends StatefulWidget {
  final String userName;
  final String userId;
  final String accountTypeLabel;
  final String initials;

  final KycStatus kycStatus;
  final bool loadingKyc;

  final String? photoPath;
  final String? photoUrl;

  final String? contact;
  final bool deviceRecognized;
  final bool notificationsEnabled;

  final VoidCallback onPickPhoto;
  final VoidCallback onClose;
  final VoidCallback onLogout;

  final VoidCallback onChangePin;
  final VoidCallback onReplaceCard;

  final VoidCallback onOpenKyc;
  final VoidCallback onOpenReferral;
  final VoidCallback onOpenSupport;
  final VoidCallback onOpenAbout;
  final VoidCallback onOpenLanguage;
  final VoidCallback onOpenTheme;
  final VoidCallback onEditProfile;

  final ValueChanged<bool> onNotificationsChanged;

  const ProfileOverlayPanel({
    super.key,
    required this.userName,
    required this.userId,
    required this.accountTypeLabel,
    required this.initials,
    required this.kycStatus,
    required this.loadingKyc,
    required this.photoPath,
    this.photoUrl,
    this.contact,
    this.deviceRecognized = false,
    this.notificationsEnabled = true,
    required this.onPickPhoto,
    required this.onClose,
    required this.onLogout,
    required this.onChangePin,
    required this.onReplaceCard,
    required this.onOpenKyc,
    required this.onOpenReferral,
    required this.onOpenSupport,
    required this.onOpenAbout,
    required this.onOpenLanguage,
    required this.onOpenTheme,
    required this.onEditProfile,
    required this.onNotificationsChanged,
  });

  @override
  State<ProfileOverlayPanel> createState() => _ProfileOverlayPanelState();
}

class _ProfileOverlayPanelState extends State<ProfileOverlayPanel>
    with WidgetsBindingObserver {
  late bool _notificationsEnabled;

  late KycStatus _resolvedKycStatus;
  late bool _resolvedLoadingKyc;
  late String _resolvedContact;
  late bool _resolvedDeviceRecognized;

  bool _photoVisibleToPublic = false;
  bool _photoVisibilityLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _notificationsEnabled = widget.notificationsEnabled;
    _resolvedKycStatus = widget.kycStatus;
    _resolvedLoadingKyc = widget.loadingKyc;
    _resolvedContact = (widget.contact ?? '').trim();
    _resolvedDeviceRecognized = widget.deviceRecognized;

    _refreshProfileMeta();
  }

  @override
  void didUpdateWidget(covariant ProfileOverlayPanel oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.notificationsEnabled != widget.notificationsEnabled) {
      _notificationsEnabled = widget.notificationsEnabled;
    }

    if (oldWidget.kycStatus != widget.kycStatus ||
        oldWidget.loadingKyc != widget.loadingKyc ||
        oldWidget.contact != widget.contact ||
        oldWidget.deviceRecognized != widget.deviceRecognized) {
      _resolvedKycStatus = widget.kycStatus;
      _resolvedLoadingKyc = widget.loadingKyc;
      _resolvedContact = (widget.contact ?? '').trim();
      _resolvedDeviceRecognized = widget.deviceRecognized;
    }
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
      _refreshProfileMeta();
    }
  }

  String _safeText(String? value, {String fallback = 'Non renseigné'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _headerIdText() {
    final id = widget.userId.trim();
    return id.isEmpty ? 'ID : --' : 'ID : $id';
  }

  String _limitsSummary() {
    switch (_resolvedKycStatus) {
      case KycStatus.approved:
        return 'Élargies';
      case KycStatus.pending:
        return 'Bientôt';
      case KycStatus.rejected:
      case KycStatus.none:
        return 'Standard';
    }
  }

  String _cashoutSummary() {
    return _resolvedKycStatus == KycStatus.approved ? 'Disponible' : 'Bloqué';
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

  bool _extractPhotoVisibilityFromApi(Map<String, dynamic> data) {
    final directCandidates = [
      data['photo_visible_to_public'],
      data['photoVisibleToPublic'],
    ];

    for (final value in directCandidates) {
      if (value is bool) return value;
      if (value is num) return value != 0;

      final text = (value ?? '').toString().trim().toLowerCase();
      if (text == 'true' || text == '1' || text == 'yes') return true;
      if (text == 'false' || text == '0' || text == 'no') return false;
    }

    final privacy = data['profile_privacy'];
    if (privacy is Map) {
      final nested = Map<String, dynamic>.from(privacy);
      final value = nested['photo_visible_to_public'];

      if (value is bool) return value;
      if (value is num) return value != 0;

      final text = (value ?? '').toString().trim().toLowerCase();
      if (text == 'true' || text == '1' || text == 'yes') return true;
      if (text == 'false' || text == '0' || text == 'no') return false;
    }

    return false;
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

  Future<void> _updatePhotoVisibility(bool value) async {
    if (_photoVisibilityLoading) return;

    final previous = _photoVisibleToPublic;

    setState(() {
      _photoVisibleToPublic = value;
      _photoVisibilityLoading = true;
    });

    try {
      final token = await ApiClient.getAccessToken();

      if (token == null || token.trim().isEmpty) {
        throw Exception('Session expirée');
      }

      final uri = Uri.parse('${ApiClient.baseUrl}/auth/me/profile');

      final response = await http
          .patch(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer ${token.trim()}',
            },
            body: jsonEncode({
              'photo_visible_to_public': value,
            }),
          )
          .timeout(ApiClient.timeout);

      Map<String, dynamic>? decoded;
      if (response.body.trim().isNotEmpty) {
        try {
          final raw = jsonDecode(response.body);
          if (raw is Map<String, dynamic>) {
            decoded = raw;
          } else if (raw is Map) {
            decoded = Map<String, dynamic>.from(raw);
          }
        } catch (_) {}
      }

      final isOk = response.statusCode >= 200 &&
          response.statusCode < 300 &&
          decoded != null &&
          (decoded['status']?.toString() == 'OK');

      if (!isOk) {
        final message =
            decoded?['message']?.toString().trim().isNotEmpty == true
                ? decoded!['message'].toString()
                : 'Impossible de mettre à jour la visibilité de la photo';
        throw Exception(message);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? 'Votre photo de profil est maintenant visible par les autres.'
                : 'Votre photo de profil est maintenant privée.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _photoVisibleToPublic = previous;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        _photoVisibilityLoading = false;
      });
    }
  }

  Future<void> _refreshProfileMeta() async {
    if (mounted) {
      setState(() {
        _resolvedLoadingKyc = true;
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
      bool resolvedPhotoVisible = _photoVisibleToPublic;

      try {
        final data = await UserApiService.fetchMe();

        final apiStatusRaw = _extractKycRawStatusFromApi(data);
        final apiVerified = _extractKycVerifiedFromApi(data);
        final apiContact = _extractContactFromApi(data);
        final apiPhotoVisible = _extractPhotoVisibilityFromApi(data);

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

        resolvedPhotoVisible = apiPhotoVisible;
      } catch (_) {
        // fallback silencieux
      }

      if (!mounted) return;

      setState(() {
        _resolvedKycStatus = resolvedStatus;
        _resolvedContact = resolvedContact;
        _resolvedDeviceRecognized = recognized;
        _photoVisibleToPublic = resolvedPhotoVisible;
        _resolvedLoadingKyc = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _resolvedLoadingKyc = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const bottomNavHeight = 88.0;
    final bottomSafe = MediaQuery.of(context).padding.bottom;
    final topSafe = MediaQuery.of(context).padding.top;
    final contentBottomPadding = bottomNavHeight + bottomSafe + 18;

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onClose,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF090A0D).withValues(alpha: 0.88),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: topSafe,
          bottom: 0,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E1014),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 28,
                      offset: const Offset(0, 16),
                      color: Colors.black.withValues(alpha: 0.42),
                    ),
                  ],
                ),
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    contentBottomPadding,
                  ),
                  children: [
                    _PlainProfileHeader(
                      title: 'Profil',
                      userName: widget.userName,
                      subtitle: _headerIdText(),
                      initials: widget.initials,
                      photoPath: widget.photoPath,
                      photoUrl: widget.photoUrl,
                      kycStatus: _resolvedKycStatus,
                      loadingKyc: _resolvedLoadingKyc,
                      accountTypeLabel: widget.accountTypeLabel,
                      onBack: widget.onClose,
                      onEdit: widget.onEditProfile,
                      onPickPhoto: widget.onPickPhoto,
                    ),
                    const SizedBox(height: 14),
                    _FintechHighlightsCard(
                      kycStatus: _resolvedKycStatus,
                      loadingKyc: _resolvedLoadingKyc,
                      limitsSummary: _limitsSummary(),
                      cashoutSummary: _cashoutSummary(),
                      onTapKyc: widget.onOpenKyc,
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: "Compte & sécurité",
                      children: [
                        _RowItem(
                          icon: Icons.verified_user_rounded,
                          label: "Vérification KYC",
                          customTrailing: _resolvedLoadingKyc
                              ? const MiniLoadingChip()
                              : KycStatusChip(status: _resolvedKycStatus),
                          onTap: widget.onOpenKyc,
                        ),
                        _RowItem(
                          icon: Icons.badge_outlined,
                          label: "ID DistribPay",
                          value: widget.userId,
                          onTap: () {},
                        ),
                        _RowItem(
                          icon: Icons.call_outlined,
                          label: "Contact",
                          value: _safeText(_resolvedContact),
                          onTap: () {},
                        ),
                        _RowItem(
                          icon: Icons.phone_android_rounded,
                          label: "Appareil reconnu",
                          value: _resolvedDeviceRecognized ? "Oui" : "Non",
                          onTap: () {},
                        ),
                        _RowItem(
                          icon: Icons.lock_outline_rounded,
                          label: "Changer le PIN",
                          onTap: widget.onChangePin,
                        ),
                        _RowItem(
                          icon: Icons.credit_card_outlined,
                          label: "Remplacer la carte",
                          onTap: widget.onReplaceCard,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: "Parrainage",
                      children: [
                        _RowItem(
                          icon: Icons.card_giftcard_rounded,
                          label: "Parrainage",
                          value: "500 + 500 FCFA",
                          onTap: widget.onOpenReferral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: "Paramètres",
                      children: [
                        _RowItem(
                          icon: Icons.language_rounded,
                          label: "Langue",
                          value: "Français",
                          onTap: widget.onOpenLanguage,
                        ),
                        _RowItem(
                          icon: Icons.dark_mode_rounded,
                          label: "Thème",
                          value: "Sombre",
                          onTap: widget.onOpenTheme,
                        ),
                        _RowSwitch(
                          icon: Icons.public_rounded,
                          label: "Photo visible aux membres",
                          value: _photoVisibleToPublic,
                          loading: _photoVisibilityLoading,
                          onChanged: _updatePhotoVisibility,
                        ),
                        _RowSwitch(
                          icon: Icons.notifications_active_outlined,
                          label: "Notifications",
                          value: _notificationsEnabled,
                          onChanged: (value) {
                            setState(() {
                              _notificationsEnabled = value;
                            });
                            widget.onNotificationsChanged(value);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: "Aide",
                      children: [
                        _RowItem(
                          icon: Icons.support_agent_rounded,
                          label: "Support",
                          onTap: widget.onOpenSupport,
                        ),
                        _RowItem(
                          icon: Icons.info_outline_rounded,
                          label: "À propos",
                          value: "DistribPay",
                          onTap: widget.onOpenAbout,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: "Session",
                      children: [
                        _RowItem(
                          icon: Icons.logout_rounded,
                          label: "Se déconnecter",
                          danger: true,
                          onTap: widget.onLogout,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PlainProfileHeader extends StatelessWidget {
  final String title;
  final String userName;
  final String subtitle;
  final String initials;
  final String? photoPath;
  final String? photoUrl;
  final KycStatus kycStatus;
  final bool loadingKyc;
  final String accountTypeLabel;
  final VoidCallback onBack;
  final VoidCallback onEdit;
  final VoidCallback onPickPhoto;

  const _PlainProfileHeader({
    required this.title,
    required this.userName,
    required this.subtitle,
    required this.initials,
    required this.photoPath,
    required this.photoUrl,
    required this.kycStatus,
    required this.loadingKyc,
    required this.accountTypeLabel,
    required this.onBack,
    required this.onEdit,
    required this.onPickPhoto,
  });

  ImageProvider? _imageProvider() {
    final local = photoPath?.trim() ?? '';
    if (local.isNotEmpty) {
      final file = File(local);
      if (file.existsSync()) {
        return FileImage(file);
      }
    }

    final remote = photoUrl?.trim() ?? '';
    if (remote.isNotEmpty) {
      return NetworkImage(remote);
    }

    return null;
  }

  Color _accountAccent() {
    final type = accountTypeLabel.trim().toUpperCase();
    switch (type) {
      case 'VIP':
        return const Color(0xFFFFC14D);
      case 'PHARMACY':
      case 'PH':
        return const Color(0xFF4DA3FF);
      case 'CLINIC':
      case 'CL':
      case 'HOSP':
      case 'HOSPITAL':
        return const Color(0xFF34D399);
      case 'SUPERMARKET':
      case 'SHOP':
      case 'STORE':
        return const Color(0xFF9B6BFF);
      default:
        return const Color(0xFF5F9CFF);
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = _imageProvider();
    final accent = _accountAccent();

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF14161B),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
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
          SizedBox(
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: _TopIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: onBack,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: _TopIconButton(
                    icon: Icons.edit_outlined,
                    onTap: onEdit,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: onPickPhoto,
                child: Container(
                  height: 76,
                  width: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: image == null
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF7AA8FF),
                              Color(0xFF8D5CFF),
                            ],
                          )
                        : null,
                    image: image != null
                        ? DecorationImage(
                            image: image,
                            fit: BoxFit.cover,
                          )
                        : null,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                      width: 1.1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                        color: accent.withValues(alpha: 0.18),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: image == null
                      ? Text(
                          initials.trim().isEmpty ? 'U' : initials.trim(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : null,
                ),
              ),
              Positioned(
                right: -2,
                bottom: 0,
                child: GestureDetector(
                  onTap: onPickPhoto,
                  child: Container(
                    height: 28,
                    width: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1D1F25),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            userName,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15.8,
              fontWeight: FontWeight.w700,
              height: 1.12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 12.3,
              fontWeight: FontWeight.w500,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeaderPill(
                icon: Icons.person_rounded,
                label: accountTypeLabel,
                background: accent.withValues(alpha: 0.14),
                border: accent.withValues(alpha: 0.28),
                foreground: Colors.white.withValues(alpha: 0.92),
              ),
              loadingKyc
                  ? const MiniLoadingChip()
                  : KycStatusChip(status: kycStatus),
            ],
          ),
        ],
      ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _TopIconButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.04),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          height: 36,
          width: 36,
          child: Icon(
            icon,
            size: 18,
            color: Colors.white.withValues(alpha: 0.92),
          ),
        ),
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color border;
  final Color foreground;

  const _HeaderPill({
    required this.icon,
    required this.label,
    required this.background,
    required this.border,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 170),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontSize: 11.8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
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

  String _statusTitle() {
    switch (kycStatus) {
      case KycStatus.none:
        return 'Statut du compte';
      case KycStatus.pending:
        return 'Vérification en cours';
      case KycStatus.approved:
        return 'Compte vérifié';
      case KycStatus.rejected:
        return 'Nouvelle vérification requise';
    }
  }

  String _statusSubtitle() {
    switch (kycStatus) {
      case KycStatus.none:
        return 'Active ta vérification pour sécuriser davantage ton compte.';
      case KycStatus.pending:
        return 'Ton dossier est en cours d’analyse par notre équipe.';
      case KycStatus.approved:
        return 'Sécurité renforcée et accès étendus activés.';
      case KycStatus.rejected:
        return 'Corrige ton dossier et soumets une nouvelle demande.';
    }
  }

  String _kycMiniValue() {
    switch (kycStatus) {
      case KycStatus.none:
        return 'Non vérifié';
      case KycStatus.pending:
        return 'En attente';
      case KycStatus.approved:
        return 'Vérifié';
      case KycStatus.rejected:
        return 'À reprendre';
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

  IconData _icon() {
    switch (kycStatus) {
      case KycStatus.none:
        return Icons.verified_user_outlined;
      case KycStatus.pending:
        return Icons.pending_actions_rounded;
      case KycStatus.approved:
        return Icons.verified_rounded;
      case KycStatus.rejected:
        return Icons.gpp_bad_outlined;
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

  @override
  Widget build(BuildContext context) {
    final accent = _accent();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF15181D),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.018),
            Colors.transparent,
          ],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.13),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.28),
                  ),
                ),
                child: Icon(
                  _icon(),
                  color: accent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loadingKyc ? 'Chargement...' : _statusTitle(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.4,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      loadingKyc ? 'Analyse du statut...' : _statusSubtitle(),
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
                  value: loadingKyc ? '...' : _kycMiniValue(),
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
                backgroundColor: kycStatus == KycStatus.approved
                    ? const Color(0xFF13243F)
                    : Colors.white,
                foregroundColor: kycStatus == KycStatus.approved
                    ? Colors.white
                    : const Color(0xFF1A1A1A),
                elevation: 0,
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
              color: Colors.white.withValues(alpha: 0.54),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 11.3,
              fontWeight: FontWeight.w700,
              height: 1.16,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 9),
      decoration: BoxDecoration(
        color: const Color(0xFF14171C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            offset: const Offset(0, 6),
            color: Colors.black.withValues(alpha: 0.14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.86),
              fontSize: 13.0,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ..._withDividers(children),
        ],
      ),
    );
  }

  List<Widget> _withDividers(List<Widget> items) {
    final out = <Widget>[];
    for (int i = 0; i < items.length; i++) {
      out.add(items[i]);
      if (i != items.length - 1) {
        out.add(
          Container(
            margin: const EdgeInsets.only(left: 42),
            height: 1,
            color: Colors.white.withValues(alpha: 0.05),
          ),
        );
      }
    }
    return out;
  }
}

class _RowItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final Widget? customTrailing;
  final VoidCallback onTap;
  final bool danger;

  const _RowItem({
    required this.icon,
    required this.label,
    this.value,
    this.customTrailing,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final labelColor = danger ? const Color(0xFFFF6B6B) : Colors.white;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Container(
              height: 32,
              width: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: Icon(icon, color: Colors.white70, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: labelColor,
                  fontSize: 13.2,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
            ),
            if (customTrailing != null) ...[
              customTrailing!,
              const SizedBox(width: 8),
            ] else if (value != null) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Text(
                  value!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.56),
                    fontWeight: FontWeight.w600,
                    fontSize: 12.1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: Colors.white.withValues(alpha: 0.20),
            ),
          ],
        ),
      ),
    );
  }
}

class _RowSwitch extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool loading;

  const _RowSwitch({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Container(
            height: 32,
            width: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.05),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Icon(icon, color: Colors.white70, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (loading)
            const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Switch.adaptive(
              value: value,
              activeThumbColor: const Color(0xFF5F9CFF),
              activeTrackColor: const Color(0xFF5F9CFF).withValues(alpha: 0.45),
              onChanged: onChanged,
            ),
        ],
      ),
    );
  }
}
