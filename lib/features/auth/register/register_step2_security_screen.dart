import 'package:flutter/material.dart';

import 'package:distribpay/features/auth/register/models/registration_data.dart';
import 'register_otp_pin_security_screen.dart';
import 'widgets/register_progress_indicator.dart';

/// ⚠️ OBSOLETE SCREEN
/// Conservé uniquement pour compatibilité.
/// Redirige vers RegisterOtpPinSecurityScreen
class RegisterStep2SecurityScreen extends StatefulWidget {
  final RegistrationData registrationData;

  const RegisterStep2SecurityScreen({
    super.key,
    required this.registrationData,
  });

  @override
  State<RegisterStep2SecurityScreen> createState() =>
      _RegisterStep2SecurityScreenState();
}

class _RegisterStep2SecurityScreenState
    extends State<RegisterStep2SecurityScreen> {
  bool _redirected = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_redirected) {
      _redirected = true;

      Future.delayed(const Duration(milliseconds: 800), () {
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
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFFF4F7FB),
        foregroundColor: Colors.black,
        title: const Text("Sécurisation du compte"),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            children: [
              /// HEADER ICON
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFF2962FF).withValues(alpha: 26),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: Color(0xFF2962FF),
                  size: 36,
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                "Sécurisation bancaire",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                "Préparation de votre environnement sécurisé",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: scheme.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 24),

              const RegisterProgressIndicator(step: 2),

              const SizedBox(height: 30),

              /// CARD PREMIUM
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                      color: Colors.black.withValues(alpha: 13),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 20),
                    const Text(
                      "Redirection sécurisée",
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Connexion au module de sécurité DistribPay...",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              /// SECURITY FOOTER
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock_outline,
                    size: 14,
                    color: Colors.green,
                  ),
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
