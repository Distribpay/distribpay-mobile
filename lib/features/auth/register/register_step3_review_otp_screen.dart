import 'package:flutter/material.dart';

import 'package:distribpay/features/auth/register/models/registration_data.dart';
import 'register_otp_pin_security_screen.dart';
import 'widgets/register_progress_indicator.dart';

/// ✅ COMPAT SCREEN (Modernisé)
/// Ancien step 3, conservé pour compatibilité.
/// Redirige vers RegisterOtpPinSecurityScreen avec une UI moderne.
class RegisterStep3ReviewOtpScreen extends StatefulWidget {
  final RegistrationData registrationData;

  const RegisterStep3ReviewOtpScreen({
    super.key,
    required this.registrationData,
  });

  @override
  State<RegisterStep3ReviewOtpScreen> createState() =>
      _RegisterStep3ReviewOtpScreenState();
}

class _RegisterStep3ReviewOtpScreenState
    extends State<RegisterStep3ReviewOtpScreen> {
  bool _redirected = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_redirected) return;
    _redirected = true;

    // petite pause UX + évite push avant build stable
    Future.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => RegisterOtpPinSecurityScreen(
            registrationData: widget.registrationData,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
        title: const Text("Activation sécurisée"),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            children: [
              const RegisterProgressIndicator(step: 3),
              const SizedBox(height: 18),

              // HERO
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFF2962FF).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  size: 36,
                  color: Color(0xFF2962FF),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                "Activation en cours",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                "Nous préparons votre vérification et l’espace sécurisé.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 22),

              // CARD
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Redirection sécurisée",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Connexion au module OTP / PIN…",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Mini “steps” UX
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Dot(ok: true, label: "Identité"),
                        const SizedBox(width: 10),
                        _Dot(ok: true, label: "OTP"),
                        const SizedBox(width: 10),
                        const _Dot(ok: false, label: "PIN"),
                      ],
                    ),
                  ],
                ),
              ),

              const Spacer(),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_outline, size: 14, color: Colors.green),
                  const SizedBox(width: 6),
                  Text(
                    "Protection bancaire active",
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                "DistribPay ©️ 2026",
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final bool ok;
  final String label;

  const _Dot({required this.ok, required this.label});

  @override
  Widget build(BuildContext context) {
    final color = ok ? const Color(0xFF16C784) : const Color(0xFF2962FF);

    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: ok ? color : color.withValues(alpha : 0.25),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
