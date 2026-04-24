// lib/features/auth/login/login_pin_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:distribpay/core/auth/auto_login_service.dart';
import 'package:distribpay/core/device/device_service.dart';

import 'package:distribpay/features/dashboard/dashboard_screen.dart';
import 'package:distribpay/features/auth/user_api_service.dart';
import 'forgot_pin_flow/forgot_pin_step1_contact.dart';
import 'services/login_api_service.dart';

import 'package:distribpay/core/ui/light_screen.dart';

class LoginPinScreen extends StatefulWidget {
  final String contact;
  final String fullName;

  const LoginPinScreen({
    super.key,
    required this.contact,
    required this.fullName,
  });

  @override
  State<LoginPinScreen> createState() => _LoginPinScreenState();
}

class _LoginPinScreenState extends State<LoginPinScreen> {
  static const int _pinLength = 5;

  final TextEditingController _pinController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  bool _isVerifying = false;

  bool _cooldown = false;
  int _cooldownRemaining = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });

    _pinController.addListener(() {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _pinController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool error = true}) {
    if (!mounted) return;

    final scheme = Theme.of(context).colorScheme;
    final bg = error ? scheme.error : scheme.primary;
    final fg = error ? scheme.onError : scheme.onPrimary;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: bg,
        content: Text(
          message,
          style: TextStyle(color: fg),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _startCooldown(int seconds, {String? message}) {
    _cooldownTimer?.cancel();

    if (!mounted) return;

    setState(() {
      _cooldown = true;
      _cooldownRemaining = seconds;
      _isVerifying = false;
    });

    if (message != null && message.trim().isNotEmpty) {
      _showMessage(message);
    }

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_cooldownRemaining <= 1) {
        timer.cancel();
        setState(() {
          _cooldown = false;
          _cooldownRemaining = 0;
        });
        _focusNode.requestFocus();
        return;
      }

      setState(() {
        _cooldownRemaining--;
      });
    });
  }

  bool _isValidPin(String value) => RegExp(r'^\d{5}$').hasMatch(value.trim());

  Map<String, dynamic>? _pickUserMap(Map<String, dynamic> data) {
    final u = data['user'];
    if (u is Map<String, dynamic>) return u;
    if (u is Map) return Map<String, dynamic>.from(u);
    return null;
  }

  String _computeFullNameFromUser(Map<String, dynamic>? user) {
    if (user == null) {
      return widget.fullName.trim().isEmpty ? 'Utilisateur' : widget.fullName;
    }

    final full = (user['full_name'] ?? user['fullName'])?.toString().trim();
    if (full != null && full.isNotEmpty) return full;

    final fn =
        (user['first_name'] ?? user['firstName'] ?? '').toString().trim();
    final ln = (user['last_name'] ?? user['lastName'] ?? '').toString().trim();

    final name = ('$fn $ln').trim();
    if (name.isNotEmpty) return name;

    return widget.fullName.trim().isEmpty ? 'Utilisateur' : widget.fullName;
  }

  String _extractErrorCode(Object e) {
    final s = e.toString();

    final m1 = RegExp(r'Exception\(([^)]+)\)').firstMatch(s);
    if (m1 != null) {
      return (m1.group(1) ?? s).trim();
    }

    final m2 = RegExp(r'Exception:\s*(.+)$').firstMatch(s);
    if (m2 != null) {
      return (m2.group(1) ?? s).trim();
    }

    return s.trim();
  }

  bool _containsCode(String raw, String code) {
    return raw.toUpperCase().contains(code.toUpperCase());
  }

  Future<void> _verifyPin() async {
    if (_isVerifying || _cooldown) return;

    final rawPin = _pinController.text.trim();
    if (!_isValidPin(rawPin)) {
      _showMessage('Code PIN invalide.');
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isVerifying = true;
    });

    try {
      final device = await DeviceService.getDevicePayload();

      final Map<String, dynamic> data = await LoginApiService.loginWithPin(
        contact: widget.contact,
        pin: rawPin,
        device: device,
      );

      final user = _pickUserMap(data);
      final fullName = _computeFullNameFromUser(user);

      await AutoLoginService.setDeviceRecognized(true);

      UserApiService.clearCache();
      await UserApiService.fetchMe(forceRefresh: true);

      await AutoLoginService.saveFullName(fullName);

      if (!mounted) return;

      setState(() {
        _isVerifying = false;
      });

      _showMessage('Connexion réussie.', error: false);

      await Future.delayed(const Duration(milliseconds: 180));
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;

      final code = _extractErrorCode(e);

      setState(() {
        _isVerifying = false;
      });

      if (_containsCode(code, 'ACCOUNT_LOCKED') ||
          _containsCode(code, 'PIN_LOCKED')) {
        _pinController.clear();
        _startCooldown(
          60,
          message: 'Compte temporairement verrouillé. Réessayez dans 60 s.',
        );
        return;
      }

      if (_containsCode(code, 'LOGIN_PIN_RATE_LIMITED')) {
        _pinController.clear();
        _startCooldown(
          30,
          message: 'Trop de tentatives. Réessayez dans 30 s.',
        );
        return;
      }

      if (_containsCode(code, 'SESSION_REVOKED')) {
        _pinController.clear();
        await AutoLoginService.setDeviceRecognized(false);
        _showMessage('Cette session n’est plus valide. Reprenez la connexion.');
        _focusNode.requestFocus();
        return;
      }

      if (_containsCode(code, 'INVALID_PIN')) {
        _pinController.clear();
        _showMessage(_mapError(code));
        _focusNode.requestFocus();
        return;
      }

      _showMessage(_mapError(code));
      _focusNode.requestFocus();
    }
  }

  String _mapError(String error) {
    final raw = error.toUpperCase();

    if (raw.contains('LOGIN_PIN_BAD_REQUEST')) {
      return 'PIN invalide.';
    }

    if (raw.contains('LOGIN_PIN_FORBIDDEN')) {
      return 'Accès refusé.';
    }

    if (raw.contains('LOGIN_PIN_NOT_FOUND') ||
        raw.contains('ACCOUNT_NOT_FOUND') ||
        raw.contains('USER_NOT_FOUND')) {
      return 'Compte introuvable.';
    }

    if (raw.contains('LOGIN_PIN_RATE_LIMITED')) {
      return 'Trop de tentatives, réessayez plus tard.';
    }

    if (raw.contains('INVALID_PIN')) {
      return 'Code PIN incorrect.';
    }

    if (raw.contains('ACCOUNT_LOCKED') || raw.contains('PIN_LOCKED')) {
      return 'Compte temporairement verrouillé.';
    }

    if (raw.contains('SESSION_REVOKED')) {
      return 'Session invalide ou révoquée.';
    }

    if (raw.contains('TOKEN_EXPIRED') ||
        raw.contains('SESSION_EXPIRED') ||
        raw.contains('UNAUTHENTICATED')) {
      return 'Session expirée. Reprenez la connexion.';
    }

    if (raw.contains('INVALID_ACCESS_TOKEN') ||
        raw.contains('INVALID_REFRESH_TOKEN') ||
        raw.contains('TOKEN_MISSING')) {
      return 'Erreur de session.';
    }

    if (raw.contains('USER_ID_MISSING')) {
      return 'Erreur serveur : identifiant utilisateur manquant.';
    }

    if (raw.contains('NO_INTERNET')) {
      return 'Pas de connexion internet.';
    }

    if (raw.contains('REQUEST_TIMEOUT')) {
      return 'Serveur indisponible.';
    }

    return 'Connexion impossible.';
  }

  void _goToForgotPin() {
    if (_isVerifying || _cooldown) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPinStep1Contact()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final size = MediaQuery.of(context).size;
    final isCompact = size.width < 390;

    final isComplete = _pinController.text.trim().length == _pinLength;
    final disabled = _isVerifying || _cooldown;
    final safeName =
        widget.fullName.trim().isEmpty ? 'Utilisateur' : widget.fullName.trim();

    return PopScope(
      canPop: false,
      child: LightScreen(
        child: Scaffold(
          backgroundColor: const Color(0xFFF7F8FC),
          body: Stack(
            children: [
              const _PinLoginBackground(),
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      isCompact ? 18 : 24,
                      8,
                      isCompact ? 18 : 24,
                      18,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 390),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 2),
                          Center(
                            child: Container(
                              width: isCompact ? 60 : 66,
                              height: isCompact ? 60 : 66,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFD9E6FF),
                                    Color(0xFFB8CCFF),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                    color: const Color(0xFF8FA8FF)
                                        .withValues(alpha: 0.18),
                                  ),
                                ],
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.90),
                                  width: 1.2,
                                ),
                              ),
                              child: const Icon(
                                Icons.lock_outline_rounded,
                                size: 29,
                                color: Color(0xFF5E7DFF),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Salut $safeName',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: const Color(0xFF121826),
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                              fontSize: isCompact ? 18 : 20,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Heureux de vous revoir.\nEntrez votre code PIN',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF6B7280),
                              height: 1.35,
                              fontWeight: FontWeight.w500,
                              fontSize: isCompact ? 12.5 : 13.2,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            padding: EdgeInsets.all(isCompact ? 16 : 18),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.95),
                                width: 1.1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  blurRadius: 24,
                                  offset: const Offset(0, 12),
                                  color: const Color(0xFF5E7DFF)
                                      .withValues(alpha: 0.08),
                                ),
                                const BoxShadow(
                                  blurRadius: 14,
                                  offset: Offset(0, 6),
                                  color: Color(0x12000000),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  focusNode: _focusNode,
                                  controller: _pinController,
                                  obscureText: true,
                                  enabled: !disabled,
                                  textAlign: TextAlign.center,
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.done,
                                  style: TextStyle(
                                    color: const Color(0xFF111827),
                                    fontSize: isCompact ? 18 : 19,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 4,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(
                                        _pinLength),
                                  ],
                                  onSubmitted: (_) {
                                    if (isComplete && !disabled) {
                                      _verifyPin();
                                    }
                                  },
                                  decoration: InputDecoration(
                                    hintText: '•••••',
                                    counterText: '',
                                    filled: true,
                                    fillColor: const Color(0xFFF8FAFF),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: isCompact ? 14 : 15,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(18),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFD8E1F0),
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(18),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFD8E1F0),
                                        width: 1.1,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(18),
                                      borderSide: BorderSide(
                                        color: scheme.primary,
                                        width: 1.4,
                                      ),
                                    ),
                                    disabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(18),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE5E7EB),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  child: _cooldown
                                      ? Text(
                                          'Réessayez dans $_cooldownRemaining s',
                                          key: const ValueKey('cooldown'),
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: const Color(0xFFCC3A3A),
                                            fontWeight: FontWeight.w700,
                                            fontSize: isCompact ? 11.6 : 12,
                                          ),
                                        )
                                      : SizedBox(
                                          key: const ValueKey('spacer'),
                                          height: isCompact ? 4 : 6,
                                        ),
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  height: isCompact ? 50 : 52,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(18),
                                      gradient: LinearGradient(
                                        colors: (isComplete &&
                                                !_isVerifying &&
                                                !_cooldown)
                                            ? const [
                                                Color(0xFF86A8FF),
                                                Color(0xFF6B86FF),
                                              ]
                                            : [
                                                const Color(0xFF86A8FF)
                                                    .withValues(alpha: 0.35),
                                                const Color(0xFF6B86FF)
                                                    .withValues(alpha: 0.35),
                                              ],
                                      ),
                                      boxShadow: (isComplete &&
                                              !_isVerifying &&
                                              !_cooldown)
                                          ? [
                                              BoxShadow(
                                                blurRadius: 16,
                                                offset: const Offset(0, 8),
                                                color: const Color(
                                                  0xFF6B86FF,
                                                ).withValues(alpha: 0.20),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: ElevatedButton(
                                      onPressed: (isComplete &&
                                              !_isVerifying &&
                                              !_cooldown)
                                          ? _verifyPin
                                          : null,
                                      style: ElevatedButton.styleFrom(
                                        elevation: 0,
                                        shadowColor: Colors.transparent,
                                        backgroundColor: Colors.transparent,
                                        disabledBackgroundColor:
                                            Colors.transparent,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(18),
                                        ),
                                      ),
                                      child: _isVerifying
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Text(
                                              'Accéder',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize:
                                                    isCompact ? 14.2 : 14.8,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextButton(
                                  onPressed:
                                      (!disabled) ? _goToForgotPin : null,
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFF5E7DFF),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                  ),
                                  child: Text(
                                    'PIN oublié',
                                    style: TextStyle(
                                      fontSize: isCompact ? 12.2 : 12.6,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinLoginBackground extends StatelessWidget {
  const _PinLoginBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          color: const Color(0xFFF7F8FC),
        ),
        Positioned(
          top: -140,
          left: -80,
          child: Container(
            width: 270,
            height: 270,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF93A7FF).withValues(alpha: 0.16),
              boxShadow: [
                BoxShadow(
                  blurRadius: 110,
                  spreadRadius: 10,
                  color: const Color(0xFF93A7FF).withValues(alpha: 0.20),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 160,
          right: -85,
          child: Container(
            width: 210,
            height: 210,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFC5B7FF).withValues(alpha: 0.12),
              boxShadow: [
                BoxShadow(
                  blurRadius: 95,
                  spreadRadius: 8,
                  color: const Color(0xFFC5B7FF).withValues(alpha: 0.16),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: -90,
          left: -40,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFB9D5FF).withValues(alpha: 0.10),
              boxShadow: [
                BoxShadow(
                  blurRadius: 90,
                  spreadRadius: 8,
                  color: const Color(0xFFB9D5FF).withValues(alpha: 0.14),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
