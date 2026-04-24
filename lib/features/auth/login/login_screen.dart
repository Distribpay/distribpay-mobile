// lib/features/auth/login/login_screen.dart
import 'package:flutter/material.dart';

import 'package:distribpay/core/auth/auto_login_service.dart';
import 'package:distribpay/core/device/device_service.dart';
import 'package:distribpay/features/support/support_screen.dart';

import 'login_security_question_screen.dart';
import 'login_pin_screen.dart';
import 'forgot_pin_flow/forgot_pin_step1_contact.dart';
import '../register/register_step1_identity_screen.dart';

// ✅ Service (aligné backend: /auth/login/check)
import 'services/login_api_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _identifierController = TextEditingController();

  bool _isLoading = false;
  bool _isAutoChecking = true;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    _restoreRecognizedDevice();
  }

  @override
  void dispose() {
    _identifierController.dispose();
    super.dispose();
  }

  // ─────────────────────────────
  // HELPERS
  // ─────────────────────────────

  /// Normalisation BJ (alignée backend normalizeContact):
  /// - Email -> lowercase
  /// - 0XXXXXXXXX           -> +2290XXXXXXXXX
  /// - +2290XXXXXXXXX       -> stays
  /// - 002290XXXXXXXXX      -> +2290XXXXXXXXX
  /// - 2290XXXXXXXXX        -> +2290XXXXXXXXX
  String _normalizeContact(String raw) {
    var s = raw.trim().replaceAll(RegExp(r'\s+'), '');
    if (s.isEmpty) return s;

    if (s.contains('@')) return s.toLowerCase();

    if (s.startsWith('00')) {
      s = '+${s.substring(2)}';
    }

    if (RegExp(r'^2290\d{9}$').hasMatch(s)) {
      return '+$s';
    }

    if (RegExp(r'^\+2290\d{9}$').hasMatch(s)) {
      return s;
    }

    if (RegExp(r'^0\d{9}$').hasMatch(s)) {
      return '+229$s';
    }

    return s;
  }

  bool _isValidIdentifier(String value) {
    final v = value.trim();
    if (v.isEmpty) return false;

    final isEmail = v.contains('@') && v.contains('.');
    if (isEmail) return true;

    final raw = v.replaceAll(' ', '');

    final isBjPhone = RegExp(r'^0\d{9}$').hasMatch(raw) ||
        RegExp(r'^\+2290\d{9}$').hasMatch(raw) ||
        RegExp(r'^002290\d{9}$').hasMatch(raw) ||
        RegExp(r'^2290\d{9}$').hasMatch(raw);

    return isBjPhone;
  }

  void _showMessage(String message, {bool error = true}) {
    if (!mounted) return;

    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: error ? scheme.error : scheme.primary,
        content: Text(
          message,
          style: TextStyle(
            color: error ? scheme.onError : scheme.onPrimary,
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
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

  String _buildFullNameFromUser(
    dynamic user, {
    String fallback = 'Utilisateur',
  }) {
    if (user is Map) {
      final fn = (user['first_name'] ?? '').toString().trim();
      final ln = (user['last_name'] ?? '').toString().trim();
      final full = ('$fn $ln').trim();
      if (full.isNotEmpty) return full;

      final top =
          (user['full_name'] ?? user['display_name'] ?? '').toString().trim();
      if (top.isNotEmpty) return top;
    }

    return fallback;
  }

  bool _isKnownDevice(Map<String, dynamic> data) {
    return data['knownDevice'] == true;
  }

  String _readNextStep(Map<String, dynamic> data) {
    return (data['next'] ?? '').toString().trim().toUpperCase();
  }

  Future<void> _openPinScreen({
    required String contact,
    required String fullName,
  }) async {
    if (!mounted || _navigating) return;

    _navigating = true;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoginPinScreen(
          contact: contact,
          fullName: fullName,
        ),
      ),
    );
    _navigating = false;
  }

  Future<void> _openSecurityQuestionScreen({
    required String contact,
    required String fullName,
    required String securityQuestion,
  }) async {
    if (!mounted || _navigating) return;

    _navigating = true;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoginSecurityQuestionScreen(
          contact: contact,
          fullName: fullName,
          securityQuestion: securityQuestion,
        ),
      ),
    );
    _navigating = false;
  }

  Future<void> _openSupport() async {
    if (!mounted || _navigating) return;

    _navigating = true;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SupportScreen(),
      ),
    );
    _navigating = false;
  }

  Future<void> _handleLoginCheckResult({
    required String contact,
    required Map<String, dynamic> data,
    String? fallbackFullName,
    bool fromAutoRestore = false,
  }) async {
    final next = _readNextStep(data);
    final knownDevice = _isKnownDevice(data);
    final fullName = _buildFullNameFromUser(
      data['user'],
      fallback: fallbackFullName ?? 'Utilisateur',
    );
    final securityQuestion = (data['question'] ?? '').toString().trim();

    await AutoLoginService.saveContact(contact);
    await AutoLoginService.saveFullName(fullName);

    if (next == 'SECURITY_QUESTION') {
      await AutoLoginService.setDeviceRecognized(false);

      if (!mounted) return;
      if (fromAutoRestore) {
        setState(() => _isAutoChecking = false);
      }

      await _openSecurityQuestionScreen(
        contact: contact,
        fullName: fullName,
        securityQuestion: securityQuestion,
      );
      return;
    }

    if (next == 'PIN_ONLY') {
      if (!knownDevice) {
        await AutoLoginService.setDeviceRecognized(false);

        if (!mounted) return;
        if (fromAutoRestore) {
          setState(() => _isAutoChecking = false);
        }

        _showMessage(
          "Nouvel appareil détecté. La question de sécurité doit être demandée avant le PIN.",
        );
        return;
      }

      await AutoLoginService.setDeviceRecognized(true);

      if (!mounted) return;
      if (fromAutoRestore) {
        setState(() => _isAutoChecking = false);
      }

      await _openPinScreen(
        contact: contact,
        fullName: fullName,
      );
      return;
    }

    if (!mounted) return;
    if (fromAutoRestore) {
      setState(() => _isAutoChecking = false);
    }
    _showMessage('Réponse serveur inattendue');
  }

  // ─────────────────────────────
  // RESTORE (AUTO CHECK SAFE)
  // ─────────────────────────────
  Future<void> _restoreRecognizedDevice() async {
    try {
      final savedContact = await AutoLoginService.getSavedContact();
      final savedFullName = await AutoLoginService.getFullName();
      final deviceRecognized = await AutoLoginService.isDeviceRecognized();

      if (!mounted) return;

      if (savedContact != null && savedContact.trim().isNotEmpty) {
        _identifierController.text = savedContact.trim();
      }

      if (!deviceRecognized) {
        setState(() => _isAutoChecking = false);
        return;
      }

      if (savedContact != null && savedContact.trim().isNotEmpty) {
        final device = await DeviceService.getDevicePayload();

        final data = await LoginApiService.loginCheck(
          contact: savedContact.trim(),
          device: device,
        );

        await AutoLoginService.saveDeviceMeta(
          type: device['type']?.toString(),
          fingerprint: device['fingerprint']?.toString(),
        );

        await _handleLoginCheckResult(
          contact: savedContact.trim(),
          data: data,
          fallbackFullName: savedFullName ?? 'Utilisateur',
          fromAutoRestore: true,
        );
        return;
      }
    } catch (_) {
      // ignore
    }

    if (mounted) {
      setState(() => _isAutoChecking = false);
    }
  }

  // ─────────────────────────────
  // CONTINUE LOGIN
  // ─────────────────────────────
  Future<void> _continue() async {
    if (_isLoading || _navigating) return;

    final identifierRaw = _identifierController.text.trim();

    if (!_isValidIdentifier(identifierRaw)) {
      _showMessage('Téléphone ou e-mail invalide (format BJ requis)');
      return;
    }

    final identifier = _normalizeContact(identifierRaw);

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      final device = await DeviceService.getDevicePayload();

      final data = await LoginApiService.loginCheck(
        contact: identifier,
        device: device,
      );

      await AutoLoginService.saveDeviceMeta(
        type: device['type']?.toString(),
        fingerprint: device['fingerprint']?.toString(),
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      await _handleLoginCheckResult(
        contact: identifier,
        data: data,
        fallbackFullName: 'Utilisateur',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      final code = _extractErrorCode(e).toUpperCase();

      if (code.contains('ACCOUNT_NOT_FOUND') ||
          code.contains('USER_NOT_FOUND') ||
          code.contains('LOGIN_CHECK_NOT_FOUND')) {
        _showMessage('Compte inexistant');
        return;
      }

      if (code.contains('INVALID_CONTACT') ||
          code.contains('LOGIN_CHECK_BAD_REQUEST')) {
        _showMessage('Contact invalide (format BJ requis)');
        return;
      }

      if (code.contains('SECURITY_SETUP_REQUIRED') ||
          code.contains('SECURITY_QUESTION_MISSING')) {
        _showMessage(
          "Aucune question de sécurité n’est configurée sur ce compte. Configure-la d’abord avant de te connecter sur un nouvel appareil.",
        );
        return;
      }

      if (code.contains('SECURITY_QUESTION_REQUIRED')) {
        final fullName = await AutoLoginService.getFullName() ?? 'Utilisateur';
        await AutoLoginService.saveContact(identifier);
        await AutoLoginService.setDeviceRecognized(false);

        if (!mounted) return;
        await _openSecurityQuestionScreen(
          contact: identifier,
          fullName: fullName,
          securityQuestion: '',
        );
        return;
      }

      if (code.contains('HTTP_401') ||
          code.contains('LOGIN_CHECK_UNAUTHENTICATED')) {
        _showMessage(
          "Serveur: /auth/login/check ne doit pas exiger d’authentification.",
        );
        return;
      }

      if (code.contains('LOGIN_CHECK_RATE_LIMITED')) {
        _showMessage('Trop de tentatives. Réessaie plus tard.');
        return;
      }

      if (code.contains('NO_INTERNET')) {
        _showMessage("Pas d'internet");
        return;
      }

      if (code.contains('REQUEST_TIMEOUT')) {
        _showMessage('Délai dépassé, réessayez');
        return;
      }

      _showMessage('Connexion impossible');
    }
  }

  void _goToForgotPin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPinStep1Contact()),
    );
  }

  void _goToRegister() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RegisterStep1IdentityScreen(),
      ),
    );
  }

  // ─────────────────────────────
  // SUPPORT BUTTON
  // ─────────────────────────────
  Widget _buildSupportButton(BuildContext context) {
    const double outerSize = 58;
    const double innerSize = 50;
    const brandBlue = Color(0xFF2563EB);

    return Column(
      children: [
        const SizedBox(height: 16),
        InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: _openSupport,
          child: Container(
            width: outerSize,
            height: outerSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  brandBlue.withValues(alpha: 0.14),
                  const Color(0xFF60A5FA).withValues(alpha: 0.08),
                ],
              ),
              border: Border.all(
                color: brandBlue.withValues(alpha: 0.32),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                  color: brandBlue.withValues(alpha: 0.18),
                ),
              ],
            ),
            child: Center(
              child: Container(
                width: innerSize,
                height: innerSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(
                    color: brandBlue.withValues(alpha: 0.14),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  'assets/images/logo/support.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Service client',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF374151),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────
  // FOOTER
  // ─────────────────────────────
  Widget _buildFooter(BuildContext context) {
    const footerColor = Color(0xFF6B7280);
    const dividerColor = Color(0xFFD1D5DB);

    return Column(
      children: [
        const SizedBox(height: 20),
        Container(
          height: 1,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          color: dividerColor.withValues(alpha: 0.7),
        ),
        const SizedBox(height: 14),
        const Text(
          'DistribPay protège vos fonds avec une sécurité bancaire avancée',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.2,
            color: footerColor,
            height: 1.35,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: const Color(0xFFE5E7EB),
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_rounded, size: 15, color: footerColor),
              SizedBox(width: 6),
              Text(
                'Connexion sécurisée',
                style: TextStyle(
                  fontSize: 12,
                  color: footerColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 6,
          children: const [
            Text(
              'Conditions générales',
              style: TextStyle(
                fontSize: 11,
                color: footerColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text('•', style: TextStyle(color: footerColor)),
            Text(
              'Politique de confidentialité',
              style: TextStyle(
                fontSize: 11,
                color: footerColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text('•', style: TextStyle(color: footerColor)),
            Text(
              'Cookies',
              style: TextStyle(
                fontSize: 11,
                color: footerColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'DistribPay © 2026',
          style: TextStyle(
            fontSize: 11,
            color: footerColor,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  // ─────────────────────────────
  // UI
  // ─────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isAutoChecking) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final theme = Theme.of(context);

    const brandBlue = Color(0xFF2563EB);
    const brandBlueDark = Color(0xFF1D4ED8);
    const textDark = Color(0xFF111827);
    const textMuted = Color(0xFF6B7280);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFEFF6FF),
              const Color(0xFFF8FAFC),
              Colors.white,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 370),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white,
                            const Color(0xFFF8FBFF),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.90),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            blurRadius: 26,
                            offset: Offset(0, 16),
                            color: Color(0x12000000),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 6),
                          Center(
                            child: Container(
                              width: 88,
                              height: 88,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    brandBlue.withValues(alpha: 0.10),
                                    const Color(0xFF60A5FA)
                                        .withValues(alpha: 0.06),
                                  ],
                                ),
                                border: Border.all(
                                  color: brandBlue.withValues(alpha: 0.10),
                                ),
                              ),
                              child: Center(
                                child: Image.asset(
                                  'assets/images/logo/logo.png',
                                  width: 58,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Bienvenue sur DistribPay',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: MediaQuery.of(context).size.width < 360
                                  ? 20
                                  : 23,
                              color: textDark,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 7),
                          const Text(
                            'La discipline financière, simplifiée.',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.8,
                              fontWeight: FontWeight.w600,
                              color: brandBlue,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 22),
                          Container(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: const Color(0xFFE5E7EB),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  blurRadius: 18,
                                  offset: Offset(0, 10),
                                  color: Color(0x12000000),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'Connexion',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                    color: textDark,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextField(
                                  controller: _identifierController,
                                  keyboardType: TextInputType.emailAddress,
                                  style: const TextStyle(
                                    color: textDark,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14.5,
                                  ),
                                  cursorColor: brandBlue,
                                  decoration: InputDecoration(
                                    labelText: 'Téléphone ou e-mail',
                                    labelStyle: const TextStyle(
                                      color: textMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    hintText: '+2290… ou email@exemple.com',
                                    hintStyle: const TextStyle(
                                      color: Color(0xFF9CA3AF),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.person_outline_rounded,
                                    ),
                                    prefixIconColor: brandBlue,
                                    filled: true,
                                    fillColor: const Color(0xFFF3F4F6),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 15,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE5E7EB),
                                        width: 1,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: const BorderSide(
                                        color: brandBlue,
                                        width: 1.6,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  height: 54,
                                  width: double.infinity,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      gradient: const LinearGradient(
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                        colors: [brandBlueDark, brandBlue],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          blurRadius: 18,
                                          offset: const Offset(0, 10),
                                          color:
                                              brandBlue.withValues(alpha: 0.26),
                                        ),
                                      ],
                                    ),
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        foregroundColor: Colors.white,
                                        shadowColor: Colors.transparent,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                      ),
                                      onPressed: _isLoading ? null : _continue,
                                      child: _isLoading
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Text(
                                              'Se connecter',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 15,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextButton(
                                  onPressed: _goToForgotPin,
                                  child: const Text(
                                    'PIN oublié ?',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: _goToRegister,
                                  child: const Text(
                                    'Créer un compte',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _buildSupportButton(context),
                          _buildFooter(context),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
