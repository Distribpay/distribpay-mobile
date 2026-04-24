// lib/features/auth/login/forgot_pin_flow/forgot_pin_step1_contact.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'forgot_pin_step2_question.dart';
import '../login_screen.dart';
import '../services/forgot_pin_api_service.dart';

class ForgotPinStep1Contact extends StatefulWidget {
  const ForgotPinStep1Contact({super.key});

  @override
  State<ForgotPinStep1Contact> createState() => _ForgotPinStep1ContactState();
}

class _ForgotPinStep1ContactState extends State<ForgotPinStep1Contact> {
  final TextEditingController _contactController = TextEditingController();
  final FocusNode _contactFocus = FocusNode();

  bool _isLoading = false;

  // White UI colors
  static const Color _blue = Color(0xFF2563EB);
  static const Color _text = Color(0xFF111827);
  static const Color _muted = Color(0xFF6B7280);
  static const Color _border = Color(0xFFE5E7EB);
  static const Color _fieldBg = Color(0xFFF3F4F6);
  static const Color _hint = Color(0xFF9CA3AF);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _contactFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _contactController.dispose();
    _contactFocus.dispose();
    super.dispose();
  }

  // ─────────────────────────────
  // CONTACT HELPERS
  // ─────────────────────────────
  bool _isEmail(String v) => v.contains('@') && v.contains('.');

  String _normalizeContact(String input) {
    var v = input.trim().replaceAll(RegExp(r'\s+'), '').replaceAll('-', '');

    // email
    if (_isEmail(v)) return v.toLowerCase();

    // phone: 00xxx => +xxx
    if (v.startsWith('00')) v = '+${v.substring(2)}';

    // BJ: 0XXXXXXXXX => +2290XXXXXXXXX
    if (RegExp(r'^0\d{9}$').hasMatch(v)) return '+229$v';

    // BJ already: +2290XXXXXXXXX
    if (RegExp(r'^\+2290\d{9}$').hasMatch(v)) return v;

    // generic E164
    return v;
  }

  bool _isValidContact(String value) {
    final v = value.trim();
    if (v.isEmpty) return false;

    if (_isEmail(v)) return RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$').hasMatch(v);

    final raw = v.replaceAll(' ', '');
    final n = _normalizeContact(raw);

    // accepte BJ strict + generic phone
    final isBenin = RegExp(r'^\+2290\d{9}$').hasMatch(n) ||
        RegExp(r'^0\d{9}$').hasMatch(raw);
    final isGeneric = RegExp(r'^\+?\d{8,15}$').hasMatch(raw) ||
        RegExp(r'^\+?\d{8,15}$').hasMatch(n);

    return isBenin || isGeneric;
  }

  // ─────────────────────────────
  // UI HELPERS
  // ─────────────────────────────
  void _showSnack(String message, {bool error = true}) {
    if (!mounted) return;

    final w = MediaQuery.of(context).size.width;
    final snackWidth = w > 420 ? 420.0 : (w - 28).clamp(260.0, 420.0);

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        width: snackWidth,
        behavior: SnackBarBehavior.floating,
        showCloseIcon: true,
        closeIconColor: Colors.white.withValues(alpha: 0.9),
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        backgroundColor: error ? const Color(0xFF111827) : _blue,
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco() {
    return InputDecoration(
      labelText: 'Téléphone ou e-mail',
      labelStyle: const TextStyle(
        color: _muted,
        fontWeight: FontWeight.w600,
      ),
      hintText: '+2290XXXXXXXXX ou email@exemple.com',
      hintStyle: const TextStyle(
        color: _hint,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: const Icon(Icons.person_outline_rounded),
      prefixIconColor: _blue,
      filled: true,
      fillColor: _fieldBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _blue, width: 1.6),
      ),
    );
  }

  // ─────────────────────────────
  // NAV
  // ─────────────────────────────
  Future<void> _goBack() async {
    if (!mounted) return;

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  // ─────────────────────────────
  // CONTINUE
  // ─────────────────────────────
  Future<void> _continue() async {
    if (_isLoading) return;

    final raw = _contactController.text.trim();

    if (!_isValidContact(raw)) {
      _showSnack('Numéro de téléphone ou e-mail invalide');
      _contactFocus.requestFocus();
      return;
    }

    final contact = _normalizeContact(raw);

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      final payload = await ForgotPinApiService.precheck(contact: contact);

      if (!mounted) return;
      setState(() => _isLoading = false);

      final nextContact = (payload['contact'] ?? contact).toString();
      final fullName = (payload['fullName'] ?? '').toString();
      final question = (payload['securityQuestion'] ?? '').toString();

      if (question.trim().isEmpty) {
        _showSnack("Réponse serveur invalide (question manquante).");
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ForgotPinStep2Question(
            contact: nextContact,
            fullName: fullName,
            securityQuestion: question,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      final msg = e.toString();

      // 400
      if (msg.contains('FORGOT_PRECHECK_BAD_REQUEST')) {
        _showSnack("Contact invalide.");
        return;
      }

      // 404
      if (msg.contains('ACCOUNT_NOT_FOUND')) {
        _showSnack('Aucun compte associé à ce contact');
        return;
      }

      // 409
      if (msg.contains('RECOVERY_NOT_AVAILABLE') ||
          msg.contains('RECOVERY_NOT_CONFIGURED')) {
        _showSnack(
          "Récupération PIN non disponible pour ce compte.\n"
          "➡️ Vérifie que l’inscription crée bien security_questions avec usage=online_recovery côté backend.",
        );
        return;
      }

      // 429
      if (msg.contains('FORGOT_PRECHECK_RATE_LIMITED')) {
        _showSnack("Trop de tentatives, réessayez plus tard.");
        return;
      }

      if (msg.contains('NO_INTERNET')) {
        _showSnack("Pas d'internet");
        return;
      }

      if (msg.contains('REQUEST_TIMEOUT')) {
        _showSnack("Délai dépassé, réessayez");
        return;
      }

      _showSnack("Impossible de continuer");
    }
  }

  // ─────────────────────────────
  // UI
  // ─────────────────────────────
  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    // ✅ Force un thème LIGHT local pour éviter le “texte blanc sur fond blanc”
    return Theme(
      data: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _blue,
          brightness: Brightness.light,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          foregroundColor: _text,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: _isLoading ? null : _goBack,
            tooltip: "Retour",
          ),
          title: const Text(
            'PIN oublié',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: _text,
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + bottomInset),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 6),
                    const Icon(Icons.lock_reset_rounded,
                        size: 44, color: _blue),
                    const SizedBox(height: 12),
                    const Text(
                      'Récupération du code PIN',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _text,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Entrez le numéro ou l’adresse e-mail associés à votre compte.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _border),
                        boxShadow: const [
                          BoxShadow(
                            blurRadius: 18,
                            offset: Offset(0, 10),
                            color: Color(0x14000000),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          TextField(
                            controller: _contactController,
                            focusNode: _contactFocus,
                            enabled: !_isLoading,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _continue(),
                            cursorColor: _blue,
                            style: const TextStyle(
                              color: _text, // ✅ visible
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.deny(
                                  RegExp(r'\s{2,}')),
                            ],
                            decoration: _inputDeco(),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 52,
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _continue,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _blue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                disabledBackgroundColor:
                                    _blue.withValues(alpha: 0.35),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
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
                                      'Continuer',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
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
