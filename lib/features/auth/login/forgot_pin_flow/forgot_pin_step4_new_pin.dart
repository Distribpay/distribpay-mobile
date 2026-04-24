// lib/features/auth/login/forgot_pin_flow/forgot_pin_step4_new_pin.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'forgot_pin_step3_otp.dart';
import '../login_pin_screen.dart';
import '../services/forgot_pin_api_service.dart';

class ForgotPinStep4NewPin extends StatefulWidget {
  final String contact;
  final String fullName;

  const ForgotPinStep4NewPin({
    super.key,
    required this.contact,
    required this.fullName,
  });

  @override
  State<ForgotPinStep4NewPin> createState() => _ForgotPinStep4NewPinState();
}

class _ForgotPinStep4NewPinState extends State<ForgotPinStep4NewPin> {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();

  final FocusNode _pinFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  static const int _pinLength = 5;
  bool _isSaving = false;

  // ✅ UX : bloc visuel OTP required
  bool _otpRequiredUi = false;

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
      if (mounted) _pinFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
    _pinFocus.dispose();
    _confirmFocus.dispose();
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

  bool _isValidPin(String value) => RegExp(r'^\d{5}$').hasMatch(value.trim());

  void _clearInputs() {
    _pinController.clear();
    _confirmPinController.clear();
  }

  Future<void> _goBack() async {
    if (!mounted) return;

    // Normalement on revient à Step3 OTP
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }

    // Fallback : retour login PIN
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => LoginPinScreen(
          contact: widget.contact,
          fullName: widget.fullName,
        ),
      ),
      (_) => false,
    );
  }

  void _resumeOtpVerification() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ForgotPinStep3Otp(
          contact: widget.contact,
          fullName: widget.fullName,
        ),
      ),
    );
  }

  void _onPinTypingChanged() {
    if (!mounted) return;
    if (_otpRequiredUi) {
      setState(() => _otpRequiredUi = false);
      return;
    }
    setState(() {});
  }

  Future<void> _saveNewPin() async {
    if (_isSaving) return;

    final pin = _pinController.text.trim();
    final confirmPin = _confirmPinController.text.trim();

    if (!_isValidPin(pin)) {
      _showSnack('Le PIN doit contenir exactement 5 chiffres');
      _pinFocus.requestFocus();
      return;
    }

    if (pin != confirmPin) {
      _confirmPinController.clear();
      _showSnack('Les codes PIN ne correspondent pas');
      _confirmFocus.requestFocus();
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    try {
      await ForgotPinApiService.resetPin(
        contact: widget.contact,
        newPin: pin,
      );

      if (!mounted) return;
      setState(() => _isSaving = false);

      _clearInputs();
      if (_otpRequiredUi) setState(() => _otpRequiredUi = false);

      _showSnack('PIN réinitialisé avec succès 🎉', error: false);

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => LoginPinScreen(
            contact: widget.contact,
            fullName: widget.fullName,
          ),
        ),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);

      final msg = e.toString();

      // ✅ backend: OTP_REQUIRED (403) -> UI bloc propre + CTA
      if (msg.contains('OTP_REQUIRED')) {
        _clearInputs();
        setState(() => _otpRequiredUi = true);
        _pinFocus.requestFocus();
        return;
      }

      if (msg.contains('ACCOUNT_NOT_FOUND')) {
        _showSnack("Aucun compte associé à ce contact.");
        return;
      }

      if (msg.contains('FORGOT_RESET_RATE_LIMITED')) {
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

      _clearInputs();
      _pinFocus.requestFocus();
      _showSnack("Impossible de réinitialiser le PIN.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final pin = _pinController.text.trim();
    final confirm = _confirmPinController.text.trim();
    final bool isValid = _isValidPin(pin) && pin == confirm;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: _text,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: _isSaving ? null : _goBack,
          tooltip: "Retour",
        ),
        title: const Text(
          'Nouveau code PIN',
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
                  const Icon(Icons.lock_reset_rounded, size: 44, color: _blue),
                  const SizedBox(height: 12),
                  const Text(
                    'Définissez un nouveau PIN',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _text,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Le PIN doit contenir exactement 5 chiffres.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _muted,
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w400,
                    ),
                  ),

                  // ✅ Bloc UX "OTP requis"
                  if (_otpRequiredUi) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFD1D5DB)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: _text,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  "Vérification OTP requise",
                                  style: TextStyle(
                                    color: _text,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: _isSaving
                                    ? null
                                    : () =>
                                        setState(() => _otpRequiredUi = false),
                                icon: const Icon(Icons.close_rounded, size: 18),
                                splashRadius: 18,
                                tooltip: "Fermer",
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            "Votre session de vérification a expiré. Reprenez la vérification OTP pour pouvoir définir un nouveau PIN.",
                            style: TextStyle(
                              color: _muted,
                              fontSize: 13,
                              height: 1.35,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 46,
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed:
                                  _isSaving ? null : _resumeOtpVerification,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _blue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(Icons.lock_clock_rounded,
                                  size: 18),
                              label: const Text(
                                "Reprendre la vérification OTP",
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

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
                        _pinField(
                          controller: _pinController,
                          focusNode: _pinFocus,
                          label: 'Nouveau PIN',
                          enabled: !_isSaving,
                          onSubmitted: (_) => _confirmFocus.requestFocus(),
                          onChanged: _onPinTypingChanged,
                        ),
                        const SizedBox(height: 12),
                        _pinField(
                          controller: _confirmPinController,
                          focusNode: _confirmFocus,
                          label: 'Confirmer le PIN',
                          enabled: !_isSaving,
                          onSubmitted: (_) => isValid ? _saveNewPin() : null,
                          onChanged: _onPinTypingChanged,
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 52,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed:
                                (isValid && !_isSaving) ? _saveNewPin : null,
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
                            child: _isSaving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Enregistrer le nouveau PIN',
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
    );
  }

  Widget _pinField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required bool enabled,
    required void Function(String) onSubmitted,
    required VoidCallback onChanged,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      keyboardType: TextInputType.number,
      maxLength: _pinLength,
      obscureText: true,
      obscuringCharacter: '•',
      textAlign: TextAlign.center,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(_pinLength),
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
        labelText: label,
        labelStyle: const TextStyle(
          color: _muted,
          fontWeight: FontWeight.w600,
        ),
        filled: true,
        fillColor: _fieldBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _blue, width: 1.6),
        ),
      ),
      onChanged: (_) => onChanged(),
      onSubmitted: onSubmitted,
    );
  }
}
