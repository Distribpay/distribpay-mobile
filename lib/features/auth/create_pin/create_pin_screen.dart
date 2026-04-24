import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/auth/auto_login_service.dart';

import 'package:distribpay/features/dashboard/dashboard_screen.dart';

class CreatePinScreen extends StatefulWidget {
  final String contact;

  /// ✅ IMPORTANT pour ton backend register flow
  final String? draftId;

  /// ✅ sécurité (si tu fais PIN + question dans cette page)
  final String? securityQuestion;
  final String? securityAnswer;

  /// ✅ identité (si requis par ton User model)
  final String? birthPlace;
  final String? address;
  final String? identityNumber;

  const CreatePinScreen({
    super.key,
    required this.contact,
    this.draftId,
    this.securityQuestion,
    this.securityAnswer,
    this.birthPlace,
    this.address,
    this.identityNumber,
  });

  @override
  State<CreatePinScreen> createState() => _CreatePinScreenState();
}

class _CreatePinScreenState extends State<CreatePinScreen> {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  static const int _pinLength = 5;

  bool _isLoading = false;
  bool _isSuccess = false;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  /* =====================================================
     NORMALIZE CONTACT
     Backend canonical: +2290XXXXXXXXX (ex: +2290196285601)
     - Local BJ: 0XXXXXXXXX (10 digits)
     - Intl BJ : +2290XXXXXXXXX
  ===================================================== */
  String _normalizeContact(String input) {
    final c = input.trim().replaceAll(RegExp(r'\s+'), '');

    // email
    if (c.contains('@')) return c.toLowerCase();

    // intl BJ format: +2290 + 9 digits
    if (RegExp(r'^\+2290\d{9}$').hasMatch(c)) return c;

    // local BJ format: 0 + 9 digits  => +2290 + 9 digits
    if (RegExp(r'^0\d{9}$').hasMatch(c)) return '+229$c';

    // 00xxx => +xxx
    if (c.startsWith('00')) return '+${c.substring(2)}';

    return c;
  }

  bool _isValidPin(String pin) => RegExp(r'^\d{5}$').hasMatch(pin);

  /* =====================================================
     MESSAGE
  ===================================================== */
  void _showMessage(String message, {bool error = true}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: error ? Colors.redAccent : const Color(0xFF16C784),
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /* =====================================================
     SAVE SESSION SECURE
  ===================================================== */
  Future<void> _saveSession(String token) async {
    await AutoLoginService.saveToken(token);
  }

  /* =====================================================
     EXTRACT TOKEN (SAFE)
     Supporte plusieurs formats backend:
     - { data: { accessToken } }
     - { accessToken }
     - { access_token }
     - { token }
  ===================================================== */
  String? _extractToken(dynamic resp) {
    try {
      final d = resp is Map<String, dynamic> ? resp : <String, dynamic>{};

      final t1 = d['data'] is Map ? (d['data']['accessToken']) : null;
      final t2 = d['accessToken'];
      final t3 = d['access_token'];
      final t4 = d['token'];

      final token = (t1 ?? t2 ?? t3 ?? t4)?.toString().trim();
      return (token == null || token.isEmpty) ? null : token;
    } catch (_) {
      return null;
    }
  }

  /* =====================================================
     CREATE PIN (REGISTER) + AUTO LOGIN
     1) POST /auth/register/create-pin
     2) POST /auth/login  => récup token
  ===================================================== */
  Future<void> _createPin() async {
    if (_isLoading || _isSuccess) return;

    final pin = _pinController.text.trim();
    final confirm = _confirmController.text.trim();

    if (!_isValidPin(pin)) {
      _showMessage('PIN invalide (5 chiffres)');
      return;
    }

    if (pin != confirm) {
      _showMessage('Les PIN ne correspondent pas');
      return;
    }

    final normalizedContact = _normalizeContact(widget.contact);

    // ✅ draftId recommandé
    final draftId = widget.draftId?.trim();
    if (draftId == null || draftId.isEmpty) {
      _showMessage('DraftId manquant (reprends le flow OTP)');
      return;
    }

    // ✅ sécurité (si tu la fais ici)
    final q = widget.securityQuestion?.trim();
    final a = widget.securityAnswer?.trim();
    if (q == null || q.isEmpty || a == null || a.isEmpty) {
      _showMessage('Question/Réponse de sécurité manquante');
      return;
    }

    // ✅ identité (ton backend les exige)
    final birthPlace = widget.birthPlace?.trim();
    final address = widget.address?.trim();
    final identityNumber = widget.identityNumber?.trim();

    final missingIdentity = <String>[];
    if (birthPlace == null || birthPlace.isEmpty)
      missingIdentity.add('birth_place');
    if (address == null || address.isEmpty) missingIdentity.add('address');
    if (identityNumber == null || identityNumber.isEmpty)
      missingIdentity.add('identity_number');

    if (missingIdentity.isNotEmpty) {
      _showMessage('Champs identité manquants: ${missingIdentity.join(', ')}');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      // 1) create-pin register (backend hash le pin)
      await ApiClient.post(
        '/auth/register/create-pin',
        body: {
          'contact': normalizedContact,
          'draftId': draftId,
          'draft_id': draftId,
          'pin': pin,
          'security_question': q,
          'security_answer': a,
          'birth_place': birthPlace,
          'address': address,
          'identity_number': identityNumber,
        },
      );

      // 2) login pour obtenir token
      final loginResp = await ApiClient.post(
        '/auth/login',
        body: {
          'contact': normalizedContact,
          'pin': pin,
        },
      );

      final token = _extractToken(loginResp);

      if (token == null) {
        throw Exception('TOKEN_MISSING');
      }

      await _saveSession(token);

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _isSuccess = true;
      });

      _showMessage('Compte sécurisé avec succès', error: false);

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const DashboardScreen(),
        ),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      final msg = e.toString();

      // backend register
      if (msg.contains('OTP_NOT_VERIFIED')) {
        _showMessage('OTP non vérifié. Reprenez l’étape OTP.');
        return;
      }
      if (msg.contains('MISSING_IDENTITY_FIELDS') ||
          msg.contains('MISSING_FIELDS')) {
        _showMessage('Champs identité manquants (naissance/adresse/pièce)');
        return;
      }
      if (msg.contains('DUPLICATE_KEY')) {
        _showMessage('Donnée déjà utilisée (contact ou NPI/ID)');
        return;
      }

      // login
      if (msg.contains('INVALID_CREDENTIALS') || msg.contains('PIN_INVALID')) {
        _showMessage('PIN incorrect');
        return;
      }
      if (msg.contains('TOKEN_MISSING')) {
        _showMessage('Erreur session (token absent)');
        return;
      }

      _showMessage('Création PIN impossible');
    }
  }

  /* =====================================================
     UI
  ===================================================== */
  @override
  Widget build(BuildContext context) {
    final bool valid = _pinController.text.length == _pinLength &&
        _confirmController.text.length == _pinLength;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FF),
      appBar: AppBar(
        title: const Text('Sécurisation du compte'),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 20),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFF2962FF).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline,
                  color: Color(0xFF2962FF),
                  size: 36,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Créer votre PIN DistribPay',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ce code protège votre argent',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 30),
              TextField(
                controller: _pinController,
                obscureText: true,
                enabled: !_isLoading,
                keyboardType: TextInputType.number,
                maxLength: _pinLength,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(_pinLength),
                ],
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'PIN (5 chiffres)',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _confirmController,
                obscureText: true,
                enabled: !_isLoading,
                keyboardType: TextInputType.number,
                maxLength: _pinLength,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(_pinLength),
                ],
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Confirmer PIN',
                  counterText: '',
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: valid && !_isLoading ? _createPin : null,
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Sécuriser mon compte'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
