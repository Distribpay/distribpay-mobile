// lib/features/auth/login/forgot_pin_flow/forgot_pin_step2_question.dart
import 'package:flutter/material.dart';

import 'forgot_pin_step3_otp.dart';
import '../login_screen.dart';

// ✅ ApiClient service
import '../services/forgot_pin_api_service.dart';

class ForgotPinStep2Question extends StatefulWidget {
  final String contact;
  final String fullName;
  final String securityQuestion;

  const ForgotPinStep2Question({
    super.key,
    required this.contact,
    required this.fullName,
    required this.securityQuestion,
  });

  @override
  State<ForgotPinStep2Question> createState() => _ForgotPinStep2QuestionState();
}

class _ForgotPinStep2QuestionState extends State<ForgotPinStep2Question> {
  final TextEditingController _answerController = TextEditingController();
  final FocusNode _answerFocus = FocusNode();

  bool _isVerifying = false;

  // White UI colors
  static const Color _blue = Color(0xFF2563EB);
  static const Color _text = Color(0xFF111827);
  static const Color _muted = Color(0xFF6B7280);
  static const Color _border = Color(0xFFE5E7EB);
  static const Color _fieldBg = Color(0xFFF3F4F6);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _answerFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _answerController.dispose();
    _answerFocus.dispose();
    super.dispose();
  }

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

  Future<void> _continue() async {
    if (_isVerifying) return;

    final answer = _answerController.text.trim();
    if (answer.isEmpty) {
      _showSnack('Veuillez répondre à la question de sécurité');
      _answerFocus.requestFocus();
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isVerifying = true);

    try {
      await ForgotPinApiService.verifyQuestion(
        contact: widget.contact,
        answer: answer,
      );

      if (!mounted) return;
      setState(() => _isVerifying = false);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ForgotPinStep3Otp(
            contact: widget.contact,
            fullName: widget.fullName,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isVerifying = false);

      final msg = e.toString();

      // ✅ backend: INVALID_ANSWER
      if (msg.contains('INVALID_ANSWER')) {
        _answerController.clear();
        _showSnack("Réponse incorrecte. Réessayez.");
        _answerFocus.requestFocus();
        return;
      }

      // ✅ backend: MISSING_FIELDS / FORGOT_VERIFY_BAD_REQUEST
      if (msg.contains('MISSING_FIELDS') ||
          msg.contains('FORGOT_VERIFY_BAD_REQUEST')) {
        _showSnack("Veuillez entrer une réponse valide.");
        _answerFocus.requestFocus();
        return;
      }

      if (msg.contains('ACCOUNT_NOT_FOUND')) {
        _showSnack("Aucun compte associé à ce contact.");
        return;
      }

      // ✅ backend: RECOVERY_NOT_AVAILABLE
      if (msg.contains('RECOVERY_NOT_AVAILABLE')) {
        _showSnack("La récupération du PIN n’est pas activée pour ce compte.");
        return;
      }

      // ✅ backend: SECURITY_MISCONFIGURED
      if (msg.contains('SECURITY_MISCONFIGURED')) {
        _showSnack("Sécurité mal configurée. Contactez le support.");
        return;
      }

      if (msg.contains('FORGOT_VERIFY_RATE_LIMITED')) {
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

      _showSnack("Impossible de vérifier la réponse.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final name = widget.fullName.trim();
    final hello = name.isEmpty ? 'Salut' : 'Salut $name';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: _text,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: _isVerifying ? null : _goBack,
          tooltip: "Retour",
        ),
        title: const Text(
          'Vérification de sécurité',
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
                  const Icon(Icons.security_rounded, size: 44, color: _blue),
                  const SizedBox(height: 12),
                  Text(
                    hello,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _text,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Pour continuer, répondez à votre question de sécurité.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _muted,
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 16),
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
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          widget.securityQuestion,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _text,
                            fontSize: 14,
                            height: 1.35,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _answerController,
                          focusNode: _answerFocus,
                          enabled: !_isVerifying,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _isVerifying ? null : _continue(),
                          style: const TextStyle(
                            color: _text,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                          cursorColor: _blue,
                          decoration: InputDecoration(
                            labelText: 'Votre réponse',
                            labelStyle: const TextStyle(
                              color: _muted,
                              fontWeight: FontWeight.w600,
                            ),
                            hintText: 'Saisissez votre réponse',
                            hintStyle: const TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontWeight: FontWeight.w500,
                            ),
                            filled: true,
                            fillColor: _fieldBg,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: _border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: _blue, width: 1.6),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isVerifying ? null : _continue,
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
                            child: _isVerifying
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
                  TextButton(
                    onPressed: _isVerifying ? null : _goBack,
                    child: const Text(
                      "Retour",
                      style: TextStyle(
                        color: _blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
