// lib/core/auth/session_guard.dart
import 'package:flutter/material.dart';

import 'auto_login_service.dart';
import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/features/auth/user_api_service.dart';
import 'package:distribpay/features/auth/login/login_screen.dart';

@immutable
class SessionData {
  final String fullName;
  final String contact;
  final bool deviceRecognized;
  final bool hasToken;

  final String? userId;
  final String? kycStatus;
  final String? avatarUrl;
  final bool isKycApproved;
  final bool kycRestricted;

  const SessionData({
    required this.fullName,
    required this.contact,
    required this.deviceRecognized,
    required this.hasToken,
    this.userId,
    this.kycStatus,
    this.avatarUrl,
    required this.isKycApproved,
    required this.kycRestricted,
  });

  const SessionData.empty()
      : fullName = "Utilisateur",
        contact = "",
        deviceRecognized = false,
        hasToken = false,
        userId = null,
        kycStatus = null,
        avatarUrl = null,
        isKycApproved = false,
        kycRestricted = false;
}

class SessionScope extends InheritedWidget {
  final SessionData data;

  const SessionScope({
    super.key,
    required this.data,
    required super.child,
  });

  static SessionData of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    return scope?.data ?? const SessionData.empty();
  }

  @override
  bool updateShouldNotify(covariant SessionScope oldWidget) {
    return oldWidget.data.fullName != data.fullName ||
        oldWidget.data.contact != data.contact ||
        oldWidget.data.deviceRecognized != data.deviceRecognized ||
        oldWidget.data.hasToken != data.hasToken ||
        oldWidget.data.userId != data.userId ||
        oldWidget.data.kycStatus != data.kycStatus ||
        oldWidget.data.avatarUrl != data.avatarUrl ||
        oldWidget.data.isKycApproved != data.isKycApproved ||
        oldWidget.data.kycRestricted != data.kycRestricted;
  }
}

class SessionGuard extends StatefulWidget {
  final Widget child;

  const SessionGuard({
    super.key,
    required this.child,
  });

  @override
  State<SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends State<SessionGuard> {
  bool _isChecking = true;
  bool _didNavigate = false;
  SessionData _session = const SessionData.empty();

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  void _nav(Widget page) {
    if (!mounted || _didNavigate) return;
    _didNavigate = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => page),
        (_) => false,
      );
    });
  }

  Future<void> _forceLogoutToLogin() async {
    await ApiClient.clearAuth();
    await AutoLoginService.logoutCurrentUser(keepPrefill: true);

    if (!mounted) return;

    setState(() {
      _isChecking = false;
      _session = const SessionData.empty();
    });

    _nav(const LoginScreen());
  }

  Future<void> _checkSession() async {
    try {
      final token = await AutoLoginService.getToken();
      final hasToken = token != null && token.trim().isNotEmpty;

      final contact = (await AutoLoginService.getSavedContact())?.trim() ?? "";
      final fullName = (await AutoLoginService.getFullName())?.trim() ?? "";
      final storedUserId = (await AutoLoginService.getUserId())?.trim();
      final storedAvatarUrl = (await AutoLoginService.getAvatarUrl())?.trim();

      final rawStoredKycStatus = await AutoLoginService.getKycStatus();
      final storedKycStatus = rawStoredKycStatus.trim();

      final storedKycApproved = await AutoLoginService.isKycApproved();
      final storedKycRestricted = await AutoLoginService.isKycRestricted();
      final deviceRecognized = await AutoLoginService.isDeviceRecognized();

      if (!mounted) return;

      if (!hasToken) {
        _session = SessionData(
          fullName: fullName.isNotEmpty ? fullName : "Utilisateur",
          contact: contact,
          deviceRecognized: deviceRecognized,
          hasToken: false,
          userId: storedUserId,
          kycStatus: storedKycStatus.isNotEmpty ? storedKycStatus : null,
          avatarUrl: storedAvatarUrl,
          isKycApproved: storedKycApproved,
          kycRestricted: storedKycRestricted,
        );

        setState(() {
          _isChecking = false;
        });

        _nav(const LoginScreen());
        return;
      }

      final me = await UserApiService.fetchMe();

      final apiName = (me['full_name'] ??
              me['fullName'] ??
              me['display_name'] ??
              me['displayName'] ??
              '')
          .toString()
          .trim();

      final apiContact = (me['contact'] ?? '').toString().trim();

      final apiUserId = (me['public_id'] ??
              me['display_id'] ??
              me['dp_id'] ??
              me['user_id'] ??
              me['userId'] ??
              me['id'])
          ?.toString()
          .trim();

      final apiKyc = (me['kyc_status'] ?? me['kycStatus'])?.toString().trim();

      final apiAvatar = (me['avatar_url'] ??
              me['avatarUrl'] ??
              me['photo'] ??
              me['profile_image_url'])
          ?.toString()
          .trim();

      final apiIsKycApproved = me['is_kyc_approved'] == true ||
          me['isKycApproved'] == true ||
          apiKyc?.toLowerCase() == 'approved';

      final apiKycRestricted =
          me['kyc_restricted'] == true || me['kycRestricted'] == true;

      if (!mounted) return;

      _session = SessionData(
        fullName: apiName.isNotEmpty
            ? apiName
            : (fullName.isNotEmpty ? fullName : "Utilisateur"),
        contact: apiContact.isNotEmpty ? apiContact : contact,
        deviceRecognized: deviceRecognized,
        hasToken: true,
        userId: (apiUserId != null && apiUserId.isNotEmpty)
            ? apiUserId
            : storedUserId,
        kycStatus: (apiKyc != null && apiKyc.isNotEmpty)
            ? apiKyc
            : (storedKycStatus.isNotEmpty ? storedKycStatus : null),
        avatarUrl: (apiAvatar != null && apiAvatar.isNotEmpty)
            ? apiAvatar
            : storedAvatarUrl,
        isKycApproved: apiIsKycApproved,
        kycRestricted: apiKycRestricted,
      );

      setState(() {
        _isChecking = false;
      });
    } catch (e) {
      final raw = e.toString().replaceFirst('Exception: ', '').trim();

      if (raw == 'SESSION_EXPIRED' ||
          raw == 'UNAUTHENTICATED' ||
          raw == 'TOKEN_EXPIRED' ||
          raw == 'REFRESH_TOKEN_REUSE' ||
          raw == 'INVALID_REFRESH_TOKEN' ||
          raw == 'REFRESH_TOKEN_EXPIRED') {
        await _forceLogoutToLogin();
        return;
      }

      await _forceLogoutToLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return SessionScope(
      data: _session,
      child: widget.child,
    );
  }
}
