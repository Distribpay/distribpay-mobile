// lib/features/dashboard/header/header_widget.dart
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'avatar_widget.dart';

class DashboardHeader extends StatelessWidget {
  final String userName;
  final String? accountTypeLabel;
  final String? photoPath;
  final String? photoUrl;
  final int unreadCount;
  final VoidCallback onTapAvatar;
  final VoidCallback onTapNotif;

  const DashboardHeader({
    super.key,
    required this.userName,
    this.accountTypeLabel,
    this.photoPath,
    this.photoUrl,
    this.unreadCount = 0,
    required this.onTapAvatar,
    required this.onTapNotif,
  });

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

  bool get _hasRemotePhoto {
    final v = photoUrl?.trim() ?? '';
    return v.isNotEmpty;
  }

  String get _safePhotoUrl => (photoUrl ?? '').trim();

  String get _photoCacheKey {
    final safeName = userName.trim().isEmpty ? 'U' : userName.trim();

    final f = _photoFile;
    if (f == null) {
      if (_hasRemotePhoto) {
        return 'dash_avatar::$safeName::remote::$_safePhotoUrl';
      }
      return 'dash_avatar::$safeName::none';
    }

    int m = 0;
    try {
      m = f.lastModifiedSync().millisecondsSinceEpoch;
    } catch (_) {
      m = 0;
    }

    return 'dash_avatar::$safeName::${f.path}::$m';
  }

  ImageProvider? get _imageProvider {
    if (_hasPhoto) {
      return FileImage(_photoFile!);
    }
    if (_hasRemotePhoto) {
      return NetworkImage(_safePhotoUrl);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = (accountTypeLabel ?? '').trim();
    final showSubtitle = subtitle.isNotEmpty;

    final topInset = MediaQuery.of(context).padding.top;
    final provider = _imageProvider;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, topInset + 6, 16, 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF17191F).withValues(alpha: 0.92),
                  const Color(0xFF101115).withValues(alpha: 0.96),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.06),
              ),
              boxShadow: [
                BoxShadow(
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                  color: Colors.black.withValues(alpha: 0.40),
                ),
              ],
            ),
            child: Row(
              children: [
                _AvatarShell(
                  child: AvatarWidget(
                    key: ValueKey(_photoCacheKey),
                    cacheKey: _photoCacheKey,
                    size: 42,
                    ringWidth: 0,
                    onTap: onTapAvatar,
                    imageProvider: provider,
                    initials: _initials(userName),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _UserText(
                    userName: userName,
                    subtitle: showSubtitle ? subtitle : null,
                  ),
                ),
                const SizedBox(width: 8),
                _HeaderIcon(
                  icon: Icons.notifications_none_rounded,
                  onTap: onTapNotif,
                  badgeCount: unreadCount,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();

    if (parts.isEmpty) return 'U';

    String firstChar(String s) {
      final r = s.runes;
      return r.isEmpty ? 'U' : String.fromCharCode(r.first);
    }

    if (parts.length == 1) {
      return firstChar(parts.first).toUpperCase();
    }

    return (firstChar(parts.first) + firstChar(parts.last)).toUpperCase();
  }
}

class _AvatarShell extends StatelessWidget {
  final Widget child;

  const _AvatarShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      width: 48,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1A2234).withValues(alpha: 0.75),
            const Color(0xFF111318).withValues(alpha: 0.95),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 14,
            offset: const Offset(0, 6),
            color: Colors.black.withValues(alpha: 0.28),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _UserText extends StatelessWidget {
  final String userName;
  final String? subtitle;

  const _UserText({
    required this.userName,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final hasSubtitle = (subtitle ?? '').trim().isNotEmpty;
    final safeName = userName.trim();

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          safeName.isEmpty ? '...' : safeName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14.8,
            fontWeight: FontWeight.w700,
            height: 1.0,
            letterSpacing: 0.1,
          ),
        ),
        if (hasSubtitle) ...[
          const SizedBox(height: 5),
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 12.2,
              fontWeight: FontWeight.w500,
              height: 1.0,
            ),
          ),
        ],
      ],
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final int badgeCount;

  const _HeaderIcon({
    required this.icon,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    const double size = 26;
    const double iconSize = 13;

    final safeBadgeCount = badgeCount < 0 ? 0 : badgeCount;
    final showBadge = safeBadgeCount > 0;
    final badgeText = safeBadgeCount > 99 ? '99+' : '$safeBadgeCount';

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: SizedBox(
        height: 30,
        width: 30,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Align(
              child: Container(
                height: size,
                width: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.045),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                    width: 1,
                  ),
                ),
                child: Icon(
                  icon,
                  size: iconSize,
                  color: Colors.white.withValues(alpha: 0.94),
                ),
              ),
            ),
            if (showBadge)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 15,
                    minHeight: 15,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF4D6D),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFF0F0F0F),
                      width: 1.2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      badgeText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 7.8,
                        fontWeight: FontWeight.w700,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
