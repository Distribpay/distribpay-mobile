// lib/features/auth/login/forgot_pin_flow/forgot_pin_step3_otp.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'forgot_pin_step4_new_pin.dart';
import '../services/forgot_pin_api_service.dart';
import '../login_screen.dart';

class ForgotPinStep3Otp extends StatefulWidget {
  final String contact;
  final String fullName;

  const ForgotPinStep3Otp({
    super.key,
    required this.contact,
    required this.fullName,
  });

  @override
  State<ForgotPinStep3Otp> createState() => _ForgotPinStep3OtpState();
}

class _ForgotPinStep3OtpState extends State<ForgotPinStep3Otp> {
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocus = FocusNode();

  static const int _otpLength = 6;

  bool _isVerifying = false;

  // Resend state
  bool _isResending = false;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;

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
      if (mounted) _otpFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _otpController.dispose();
    _otpFocus.dispose();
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

  void _startCooldown([int seconds = 30]) {
    _cooldownTimer?.cancel();

    setState(() => _cooldownSeconds = seconds);

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        t.cancel();
        setState(() => _cooldownSeconds = 0);
        return;
      }
      setState(() => _cooldownSeconds -= 1);
    });
  }

  Future<void> _resendOtp() async {
    if (_isResending || _isVerifying) return;
    if (_cooldownSeconds > 0) return;

    setState(() => _isResending = true);

    try {
      await ForgotPinApiService.resendOtp(contact: widget.contact);

      if (!mounted) return;
      setState(() => _isResending = false);

      _showSnack('Nouveau code envoyé ✅', error: false);

      _otpController.clear();
      _otpFocus.requestFocus();
      _startCooldown(30);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isResending = false);

      final msg = e.toString();

      if (msg.contains('ACCOUNT_NOT_FOUND')) {
        _showSnack('Compte introuvable.');
        return;
      }

      // ✅ mapping client: FORGOT_RESEND_RATE_LIMITED
      if (msg.contains('FORGOT_RESEND_RATE_LIMITED')) {
        _showSnack("Trop de demandes, réessayez plus tard.");
        _startCooldown(30);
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

      _showSnack("Impossible d'envoyer un nouveau code.");
    }
  }

  Future<void> _verifyOtp() async {
    if (_isVerifying || _isResending) return;

    final otp = _otpController.text.trim();
    if (otp.length != _otpLength) {
      _showSnack('Le code OTP doit contenir 6 chiffres');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isVerifying = true);

    try {
      await ForgotPinApiService.verifyOtp(
        contact: widget.contact,
        otp: otp,
      );

      if (!mounted) return;
      setState(() => _isVerifying = false);

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ForgotPinStep4NewPin(
            contact: widget.contact,
            fullName: widget.fullName,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isVerifying = false);

      final msg = e.toString();

      // ✅ backend: OTP_NOT_FOUND (404)
      if (msg.contains('OTP_NOT_FOUND')) {
        _otpController.clear();
        _otpFocus.requestFocus();
        _showSnack("OTP introuvable. Renvoyez un nouveau code.");
        return;
      }

      // ✅ backend: OTP_EXPIRED (410)
      if (msg.contains('OTP_EXPIRED')) {
        _otpController.clear();
        _otpFocus.requestFocus();
        _showSnack('Code expiré. Demandez un nouveau code.');
        return;
      }

      // ✅ backend: INVALID_OTP (401)
      if (msg.contains('INVALID_OTP')) {
        _otpController.clear();
        _otpFocus.requestFocus();
        _showSnack('Code OTP incorrect');
        return;
      }

      // ✅ mapping client: FORGOT_OTP_RATE_LIMITED
      if (msg.contains('FORGOT_OTP_RATE_LIMITED')) {
        _showSnack('Trop de tentatives, réessayez plus tard');
        return;
      }

      if (msg.contains('ACCOUNT_NOT_FOUND')) {
        _showSnack('Compte introuvable.');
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

      _showSnack('Impossible de vérifier le code');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final otpLen = _otpController.text.trim().length;
    final bool isComplete = otpLen == _otpLength;

    final bool canResend =
        !_isVerifying && !_isResending && _cooldownSeconds == 0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: _text,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: (_isVerifying || _isResending) ? null : _goBack,
          tooltip: "Retour",
        ),
        title: const Text(
          'Vérification OTP',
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
                  const Icon(Icons.lock_outline_rounded,
                      size: 44, color: _blue),
                  const SizedBox(height: 12),
                  const Text(
                    'Code de vérification',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _text,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Entrez le code à 6 chiffres reçu pour continuer.',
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
                      children: [
                        TextField(
                          controller: _otpController,
                          focusNode: _otpFocus,
                          enabled: !_isVerifying && !_isResending,
                          keyboardType: TextInputType.number,
                          maxLength: _otpLength,
                          textAlign: TextAlign.center,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(_otpLength),
                          ],
                          style: const TextStyle(
                            fontSize: 18,
                            letterSpacing: 10,
                            color: _text,
                            fontWeight: FontWeight.w600,
                          ),
                          cursorColor: _blue,
                          decoration: InputDecoration(
                            counterText: '',
                            filled: true,
                            fillColor: _fieldBg,
                            hintText: '••••••',
                            hintStyle:
                                const TextStyle(color: Color(0xFF9CA3AF)),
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
                          onChanged: (_) {
                            setState(() {});
                            if (_otpController.text.trim().length ==
                                    _otpLength &&
                                !_isVerifying &&
                                !_isResending) {
                              _verifyOtp();
                            }
                          },
                          onSubmitted: (_) => isComplete ? _verifyOtp() : null,
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 52,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed:
                                (isComplete && !_isVerifying && !_isResending)
                                    ? _verifyOtp
                                    : null,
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
                                : Text(
                                    otpLen == 0
                                        ? 'Valider le code'
                                        : 'Valider ($otpLen/$_otpLength)',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // ✅ RESEND
                        TextButton(
                          onPressed: canResend ? _resendOtp : null,
                          child: _isResending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(
                                  _cooldownSeconds > 0
                                      ? "Renvoyer le code ($_cooldownSeconds s)"
                                      : "Renvoyer le code",
                                  style: TextStyle(
                                    color: canResend ? _blue : _muted,
                                    fontWeight: FontWeight.w600,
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
    );
  }
}
