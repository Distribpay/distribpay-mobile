// lib/features/profile/profile_header.dart
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/features/profile/profile_section.dart';

class ProfileHeaderRef extends StatelessWidget {
  final String userName;
  final String userId;
  final String accountTypeLabel;
  final String initials;

  final KycStatus kycStatus;
  final bool loadingKyc;

  final String? photoPath;
  final String? photoUrl;

  final IconData? topRightIcon;
  final VoidCallback? onTapTopRight;

  /// ✅ mode compact pour l’overlay centré
  final bool compactMode;

  const ProfileHeaderRef({
    super.key,
    required this.userName,
    required this.userId,
    required this.accountTypeLabel,
    required this.initials,
    required this.kycStatus,
    required this.loadingKyc,
    this.photoPath,
    this.photoUrl,
    this.topRightIcon = Icons.edit_rounded,
    this.onTapTopRight,
    this.compactMode = false,
  });

  bool get isVerified => kycStatus == KycStatus.approved;

  String get _displayId {
    final v = userId.trim();
    if (v.isEmpty) return 'ID indisponible';
    return v;
  }

  /// ✅ ID à copier sans le préfixe DP- / SYS-
  String get _copyableId {
    final v = userId.trim();
    if (v.isEmpty) return '';

    final upper = v.toUpperCase();
    if (upper.startsWith('DP-') || upper.startsWith('SYS-')) {
      final parts = v.split('-');
      if (parts.length > 1) {
        return parts.sublist(1).join('-').trim();
      }
    }
    return v;
  }

  String get _typeKey => accountTypeLabel.trim().toUpperCase();

  String get _displayAccountType {
    final v = _typeKey;
    if (v.isEmpty) return '...';

    switch (v) {
      case 'USER':
        return 'Personnel';
      case 'VIP':
        return 'VIP';
      case 'PHARMACY':
      case 'PH':
        return 'Pharmacie';
      case 'SUPERMARKET':
      case 'SHOP':
      case 'STORE':
        return 'Commerce';
      case 'CLINIC':
      case 'CL':
        return 'Clinique';
      case 'HOSP':
      case 'HOSPITAL':
        return 'Hôpital';
      case 'HOTEL':
        return 'Hôtel';
      case 'STATION':
        return 'Station';
      case 'GOV':
        return 'Gouvernement';
      case 'MUN':
        return 'Mairie';
      case 'AGP':
        return 'Agence publique';
      case 'SCH':
        return 'École';
      case 'UNI':
        return 'Université';
      case 'LT':
        return 'Lycée Tech.';
      case 'PTN':
        return 'Partenaire';
      case 'MER':
        return 'Marchand';
      case 'SYSTEM':
        return 'Système';
      default:
        return accountTypeLabel;
    }
  }

  IconData get _typeIcon {
    switch (_typeKey) {
      case 'VIP':
        return Icons.workspace_premium_rounded;
      case 'PHARMACY':
      case 'PH':
        return Icons.local_pharmacy_rounded;
      case 'CLINIC':
      case 'CL':
        return Icons.medical_services_rounded;
      case 'HOSP':
      case 'HOSPITAL':
        return Icons.local_hospital_rounded;
      case 'SUPERMARKET':
      case 'SHOP':
      case 'STORE':
        return Icons.storefront_rounded;
      case 'HOTEL':
        return Icons.hotel_rounded;
      case 'STATION':
        return Icons.local_gas_station_rounded;
      case 'GOV':
        return Icons.account_balance_rounded;
      case 'MUN':
        return Icons.location_city_rounded;
      case 'AGP':
        return Icons.apartment_rounded;
      case 'SCH':
      case 'UNI':
      case 'LT':
        return Icons.school_rounded;
      case 'PTN':
        return Icons.handshake_rounded;
      case 'MER':
        return Icons.verified_rounded;
      case 'SYSTEM':
        return Icons.security_rounded;
      default:
        return Icons.person_rounded;
    }
  }

  Color get _typeAccent {
    switch (_typeKey) {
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
      case 'GOV':
      case 'MUN':
      case 'AGP':
        return const Color(0xFF60A5FA);
      case 'MER':
      case 'PTN':
        return const Color(0xFF22C55E);
      case 'SYSTEM':
        return const Color(0xFF94A3B8);
      default:
        return const Color(0xFF5F9CFF);
    }
  }

  Future<void> _copyId(BuildContext context) async {
    final copyValue = _copyableId;
    if (copyValue.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: copyValue));
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("ID copié : $copyValue"),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  File? get _photoFile {
    final p = photoPath;
    if (p == null) return null;
    final s = p.trim();
    if (s.isEmpty) return null;
    return File(s);
  }

  bool get _hasPhoto {
    final f = _photoFile;
    if (f == null) return false;
    try {
      return f.existsSync();
    } catch (_) {
      return false;
    }
  }

  String _resolveRemoteUrl(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return '';

    final lower = value.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return value;
    }

    if (value.startsWith('/')) {
      return '${ApiClient.baseUrl}$value';
    }

    if (value.startsWith('uploads/')) {
      return '${ApiClient.baseUrl}/$value';
    }

    return value;
  }

  String get _safePhotoUrl => _resolveRemoteUrl(photoUrl);

  bool get _hasRemotePhoto => _safePhotoUrl.isNotEmpty;

  String get _photoCacheKey {
    final f = _photoFile;
    if (f != null) {
      int m = 0;
      try {
        m = f.lastModifiedSync().millisecondsSinceEpoch;
      } catch (_) {
        m = 0;
      }
      return 'avatar::$userId::${f.path}::$m';
    }

    if (_hasRemotePhoto) {
      return 'avatar::$userId::remote::$_safePhotoUrl';
    }

    return 'avatar::$userId::none';
  }

  Widget _buildAvatar(double size) {
    if (_hasPhoto) {
      return Image.file(
        _photoFile!,
        key: ValueKey(_photoCacheKey),
        fit: BoxFit.cover,
        width: size,
        height: size,
        gaplessPlayback: false,
        errorBuilder: (context, error, stackTrace) {
          if (_hasRemotePhoto) {
            return Image.network(
              _safePhotoUrl,
              key: ValueKey(_photoCacheKey),
              fit: BoxFit.cover,
              width: size,
              height: size,
              errorBuilder: (_, __, ___) {
                return _InitialsAvatar(
                  initials: initials,
                  fontSize: compactMode ? 18 : 20,
                );
              },
            );
          }
          return _InitialsAvatar(
            initials: initials,
            fontSize: compactMode ? 18 : 20,
          );
        },
      );
    }

    if (_hasRemotePhoto) {
      return Image.network(
        _safePhotoUrl,
        key: ValueKey(_photoCacheKey),
        fit: BoxFit.cover,
        width: size,
        height: size,
        errorBuilder: (_, __, ___) {
          return _InitialsAvatar(
            initials: initials,
            fontSize: compactMode ? 18 : 20,
          );
        },
      );
    }

    return _InitialsAvatar(
      initials: initials,
      fontSize: compactMode ? 18 : 20,
    );
  }

  @override
  Widget build(BuildContext context) {
    final showTopRight = onTapTopRight != null && topRightIcon != null;
    final displayName = userName.trim();
    final safeDisplayName = displayName.isEmpty ? '...' : displayName;

    final avatarSize = compactMode ? 84.0 : 76.0;
    final horizontalPadding = compactMode ? 18.0 : 16.0;
    final verticalTop = compactMode ? 18.0 : 16.0;
    final verticalBottom = compactMode ? 20.0 : 18.0;

    return Container(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        verticalTop,
        horizontalPadding,
        verticalBottom,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF15171C),
        borderRadius: BorderRadius.circular(compactMode ? 26 : 22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            blurRadius: compactMode ? 28 : 18,
            offset: const Offset(0, 12),
            color: Colors.black.withValues(alpha: compactMode ? 0.42 : 0.35),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showTopRight)
            Align(
              alignment: Alignment.topRight,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: onTapTopRight,
                child: Container(
                  height: compactMode ? 42 : 38,
                  width: compactMode ? 42 : 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.06),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                  child: Icon(
                    topRightIcon,
                    size: compactMode ? 20 : 18,
                    color: Colors.white.withValues(alpha: 0.86),
                  ),
                ),
              ),
            ),
          if (showTopRight) const SizedBox(height: 8),
          Container(
            height: avatarSize,
            width: avatarSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: (_hasPhoto || _hasRemotePhoto)
                  ? null
                  : const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF5F9CFF), Color(0xFF9B6BFF)],
                    ),
              boxShadow: [
                BoxShadow(
                  blurRadius: compactMode ? 22 : 18,
                  offset: const Offset(0, 10),
                  color: const Color(0xFF9B6BFF).withValues(alpha: 0.22),
                ),
              ],
            ),
            child: ClipOval(
              child: _buildAvatar(avatarSize),
            ),
          ),
          SizedBox(height: compactMode ? 14 : 12),
          Text(
            safeDisplayName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: compactMode ? 17.5 : 17,
              fontWeight: FontWeight.w700,
              height: 1.08,
            ),
          ),
          const SizedBox(height: 8),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _copyId(context),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      "ID : $_displayId",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.90),
                        fontSize: compactMode ? 13.4 : 13,
                        fontWeight: FontWeight.w600,
                        height: 1.0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.copy_rounded,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _PremiumBadge(
                icon: _typeIcon,
                label: _displayAccountType,
                accent: _typeAccent,
                compact: compactMode,
              ),
              if (loadingKyc)
                const PillBadge(
                  icon: Icons.hourglass_top,
                  label: "KYC…",
                  accent: Color(0xFF4DA3FF),
                )
              else if (isVerified)
                const PillBadge(
                  icon: Icons.verified,
                  label: "Vérifié",
                  accent: Color(0xFF5F9CFF),
                )
              else
                const PillBadge(
                  icon: Icons.verified_user_outlined,
                  label: "Non vérifié",
                  accent: Color(0xFF9B6BFF),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  final String initials;
  final double fontSize;

  const _InitialsAvatar({
    required this.initials,
    this.fontSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        initials.toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _PremiumBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final bool compact;

  const _PremiumBadge({
    required this.icon,
    required this.label,
    required this.accent,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: compact ? 8 : 9,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
        color: accent.withValues(alpha: 0.10),
        boxShadow: [
          BoxShadow(
            blurRadius: 18,
            offset: const Offset(0, 8),
            color: accent.withValues(alpha: 0.18),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: compact ? 15 : 16,
            color: accent.withValues(alpha: 0.95),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: compact ? 12.4 : 13,
              fontWeight: FontWeight.w700,
              height: 1.0,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileHeaderOverlay extends StatelessWidget {
  final String userName;
  final String userId;
  final String accountTypeLabel;
  final String initials;
  final KycStatus kycStatus;
  final bool loadingKyc;
  final String? photoPath;
  final String? photoUrl;
  final VoidCallback onTapEdit;

  const ProfileHeaderOverlay({
    super.key,
    required this.userName,
    required this.userId,
    required this.accountTypeLabel,
    required this.initials,
    required this.kycStatus,
    required this.loadingKyc,
    required this.onTapEdit,
    this.photoPath,
    this.photoUrl,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double availableWidth = size.width - 32;
    final double cardWidth = availableWidth.clamp(260.0, 330.0);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.34),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: cardWidth,
                  child: ProfileHeaderRef(
                    userName: userName,
                    userId: userId,
                    accountTypeLabel: accountTypeLabel,
                    initials: initials,
                    kycStatus: kycStatus,
                    loadingKyc: loadingKyc,
                    photoPath: photoPath,
                    photoUrl: photoUrl,
                    compactMode: true,
                    topRightIcon: Icons.close_rounded,
                    onTapTopRight: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> show(
    BuildContext context, {
    required String userName,
    required String userId,
    required String accountTypeLabel,
    required String initials,
    required KycStatus kycStatus,
    required bool loadingKyc,
    required VoidCallback onTapEdit,
    String? photoPath,
    String? photoUrl,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierDismissible: true,
        pageBuilder: (context, anim, secondaryAnim) {
          final t = Curves.easeOutCubic.transform(anim.value);
          return Opacity(
            opacity: t,
            child: Transform.scale(
              scale: 0.96 + (0.04 * t),
              child: ProfileHeaderOverlay(
                userName: userName,
                userId: userId,
                accountTypeLabel: accountTypeLabel,
                initials: initials,
                kycStatus: kycStatus,
                loadingKyc: loadingKyc,
                onTapEdit: onTapEdit,
                photoPath: photoPath,
                photoUrl: photoUrl,
              ),
            ),
          );
        },
      ),
    );
  }
}
