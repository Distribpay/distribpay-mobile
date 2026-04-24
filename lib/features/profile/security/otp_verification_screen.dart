import 'dart:async';
import 'package:flutter/material.dart';

import 'package:distribpay/core/security/otp_service.dart';
import 'package:distribpay/core/security/otp_service_mock.dart';
import 'package:distribpay/core/security/otp_result.dart';
import 'package:distribpay/features/profile/security/account_blocked_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final Widget nextRoute;

  const OtpVerificationScreen({
    super.key,
    required this.nextRoute,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final TextEditingController _otpController = TextEditingController();

  late final OtpService _otpService;

  static const int _otpLength = 6;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    _otpService = OtpServiceMock(); // 🔌 mock pour l’instant
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  // ─────────────────────────────
  // ✅ VALIDATION OTP — AVEC OtpResult
  // ─────────────────────────────
  Future<void> _verifyOtp() async {
    if (_otpController.text.length != _otpLength) return;

    setState(() => _isVerifying = true);

    final OtpResult result = await _otpService.verifyOtp(
      userId: 'DP-000847',
      code: _otpController.text,
    );

    if (!mounted) return;

    setState(() => _isVerifying = false);

    // 🔒 COMPTE BLOQUÉ
    if (result.isBlocked) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => AccountBlockedScreen(
            retryInSeconds: result.retryInSeconds ?? 300,
          ),
        ),
      );
      return;
    }

    // ✅ OTP VALIDE
    if (result.valid) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => widget.nextRoute,
        ),
      );
      return;
    }

    // ❌ OTP INCORRECT
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.attemptsLeft != null
              ? 'Code incorrect — ${result.attemptsLeft} tentative(s) restante(s)'
              : 'Code de vérification incorrect',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isComplete = _otpController.text.length == _otpLength;

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Vérification de sécurité'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              maxLength: _otpLength,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                letterSpacing: 6,
                color: Colors.white,
              ),
              decoration: const InputDecoration(
                counterText: '',
                hintText: '••••••',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: isComplete && !_isVerifying ? _verifyOtp : null,
                child: _isVerifying
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Continuer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
