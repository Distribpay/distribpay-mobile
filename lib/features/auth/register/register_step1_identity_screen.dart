import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/features/auth/register/models/registration_data.dart';
import 'register_otp_pin_security_screen.dart';
import 'widgets/register_progress_indicator.dart';

class RegisterStep1IdentityScreen extends StatefulWidget {
  const RegisterStep1IdentityScreen({super.key});

  @override
  State<RegisterStep1IdentityScreen> createState() =>
      _RegisterStep1IdentityScreenState();
}

class _RegisterStep1IdentityScreenState
    extends State<RegisterStep1IdentityScreen> {
  final _formKey = GlobalKey<FormState>();
  final RegistrationData _data = RegistrationData();

  bool _isSubmitting = false;

  static const Duration _timeout = Duration(seconds: 15);

  String get _baseUrl => ApiClient.baseUrl;

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _countryController = TextEditingController(text: 'BJ');
  final _cityController = TextEditingController();
  final _contactController = TextEditingController();
  final _referralController = TextEditingController();

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _countryController.dispose();
    _cityController.dispose();
    _contactController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  bool _isValidIso2(String value) => RegExp(r'^[A-Za-z]{2}$').hasMatch(value);

  bool _isEmail(String value) => value.contains('@');

  bool _isValidEmail(String value) =>
      RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$').hasMatch(value);

  String? _normalizeBeninPhoneStrict(String input) {
    var v = input.trim().replaceAll(RegExp(r'\s+'), '').replaceAll('-', '');

    if (v.startsWith('00')) {
      v = '+${v.substring(2)}';
    }

    if (RegExp(r'^\+2290\d{9}$').hasMatch(v)) {
      return v;
    }

    if (RegExp(r'^\+229\d{9}$').hasMatch(v)) {
      return v.replaceFirst('+229', '+2290');
    }

    if (RegExp(r'^0\d{9}$').hasMatch(v)) {
      return '+229$v';
    }

    return null;
  }

  String? _normalizeContactStrict(String input) {
    final raw = input.trim();
    if (raw.isEmpty) return null;

    if (_isEmail(raw)) return raw.toLowerCase();
    return _normalizeBeninPhoneStrict(raw);
  }

  String? _validateRequired(String? v) {
    if (v == null || v.trim().isEmpty) return 'Champ obligatoire';
    return null;
  }

  String? _validateCountry(String? v) {
    final value = (v ?? '').trim().toUpperCase();
    if (value.isEmpty) return 'Champ obligatoire';
    if (!_isValidIso2(value)) return 'Ex: BJ';
    return null;
  }

  String? _validateContact(String? v) {
    final value = (v ?? '').trim();

    if (value.isEmpty) return 'Champ obligatoire';

    if (_isEmail(value)) {
      if (!_isValidEmail(value)) return 'Email invalide';
      return null;
    }

    final normalized = _normalizeBeninPhoneStrict(value);

    if (normalized == null) {
      return 'Téléphone invalide (ex: 0196285601 ou +2290196285601)';
    }

    return null;
  }

  String? _validateReferralCode(String? v) {
    final value = (v ?? '').trim();

    if (value.isEmpty) return null;

    if (value.length < 3) {
      return 'Code trop court';
    }

    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(value)) {
      return 'Code invalide';
    }

    return null;
  }

  void _showSnack(String message, {bool error = true}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor:
            error ? const Color(0xFF111827) : const Color(0xFF2962FF),
        behavior: SnackBarBehavior.floating,
        content: Text(message),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _mapRegisterStartError({
    required String code,
    required String message,
  }) {
    switch (code) {
      case 'MISSING_FIELDS':
        return 'Champs requis manquants.';
      case 'INVALID_CONTACT':
        return 'Contact invalide.';
      case 'CONTACT_ALREADY_EXISTS':
        return 'Un compte existe déjà avec ce contact.';
      case 'SELF_REFERRAL_FORBIDDEN':
        return 'Tu ne peux pas utiliser ton propre code de parrainage.';
      case 'REFERRAL_CODE_NOT_FOUND':
      case 'INVALID_REFERRAL_CODE':
        return 'Code de parrainage invalide.';
      default:
        if (message.trim().isNotEmpty) return message;
        return 'Erreur serveur.';
    }
  }

  Future<void> _continue() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;
    if (_isSubmitting) return;

    final countryIso2 = _countryController.text.trim().toUpperCase();
    final rawContact = _contactController.text.trim();
    final referralCode = _referralController.text.trim();

    final normalizedContact = _normalizeContactStrict(rawContact);

    if (normalizedContact == null) {
      _showSnack('Téléphone ou email invalide');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final uri = Uri.parse('$_baseUrl/auth/register/start');

      final body = <String, dynamic>{
        'first_name': _firstNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'country': countryIso2,
        'city': _cityController.text.trim(),
        'contact': normalizedContact,
        if (referralCode.isNotEmpty) 'referral_code': referralCode,
        if (referralCode.isNotEmpty) 'referralCode': referralCode,
      };

      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_timeout);

      Map<String, dynamic> decoded;

      try {
        final v = jsonDecode(res.body);

        if (v is! Map<String, dynamic>) {
          throw Exception('INVALID_SERVER_RESPONSE');
        }

        decoded = v;
      } catch (_) {
        throw Exception('INVALID_SERVER_RESPONSE');
      }

      final status = (decoded['status'] ?? 'ERROR').toString();
      final code = (decoded['code'] ?? '').toString();
      final message = (decoded['message'] ?? '').toString();

      if (res.statusCode < 200 || res.statusCode >= 300 || status != 'OK') {
        final uiMsg = _mapRegisterStartError(code: code, message: message);
        throw Exception('REGISTER_START::$code::$uiMsg');
      }

      final data = decoded['data'];
      final draftId = (data is Map<String, dynamic>) ? data['draftId'] : null;

      if (draftId == null) {
        throw Exception(
          'REGISTER_START::DRAFT_ID_MISSING::Réponse serveur invalide.',
        );
      }

      _data.draftId = draftId.toString();
      _data.firstName = _firstNameController.text.trim();
      _data.lastName = _lastNameController.text.trim();
      _data.countryCode = countryIso2;
      _data.city = _cityController.text.trim();
      _data.referralCode = referralCode.isEmpty ? null : referralCode;

      if (normalizedContact.contains('@')) {
        _data.email = normalizedContact;
      } else {
        _data.phone = normalizedContact;
      }

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RegisterOtpPinSecurityScreen(
            registrationData: _data,
          ),
        ),
      );
    } on TimeoutException {
      _showSnack('Serveur indisponible');
    } on http.ClientException {
      _showSnack('Connexion impossible');
    } catch (e) {
      final raw = e.toString();

      if (raw.contains('REGISTER_START::')) {
        final parts = raw.split('::');
        final uiMsg = parts.length >= 3 ? parts[2] : 'Erreur serveur.';
        _showSnack(uiMsg);
      } else if (raw.contains('INVALID_SERVER_RESPONSE')) {
        _showSnack('Réponse serveur invalide');
      } else {
        _showSnack('Erreur serveur');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  InputDecoration _inputDecoration(String label) {
    const textColor = Colors.black87;
    const hintColor = Colors.black54;

    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: textColor),
      floatingLabelStyle: const TextStyle(color: Color(0xFF2962FF)),
      hintStyle: const TextStyle(color: hintColor),
      filled: true,
      fillColor: const Color(0xFFF7F9FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _requiredField(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    String? hintText,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator ?? _validateRequired,
        cursorColor: const Color(0xFF2962FF),
        textCapitalization: textCapitalization,
        style: const TextStyle(color: Colors.black87),
        decoration: _inputDecoration(label).copyWith(hintText: hintText),
      ),
    );
  }

  Widget _optionalField(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
    String? hintText,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        validator: validator,
        cursorColor: const Color(0xFF2962FF),
        style: const TextStyle(color: Colors.black87),
        decoration: _inputDecoration(label).copyWith(hintText: hintText),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2962FF),
      ),
      child: Builder(
        builder: (context) {
          return Scaffold(
            backgroundColor: const Color(0xFFF4F7FB),
            appBar: AppBar(
              elevation: 0,
              backgroundColor: const Color(0xFFF4F7FB),
              foregroundColor: Colors.black,
              title: const Text('Créer votre compte'),
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color:
                            const Color(0xFF2962FF).withValues(alpha: 26 / 255),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet,
                        color: Color(0xFF2962FF),
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Créer votre compte',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Sécurisé • Rapide • Fiable',
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 18),
                    const RegisterProgressIndicator(step: 1),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 13 / 255),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            _requiredField(
                              _firstNameController,
                              'Prénom',
                              validator: _validateRequired,
                              keyboardType: TextInputType.name,
                              textCapitalization: TextCapitalization.words,
                            ),
                            _requiredField(
                              _lastNameController,
                              'Nom',
                              validator: _validateRequired,
                              keyboardType: TextInputType.name,
                              textCapitalization: TextCapitalization.words,
                            ),
                            _requiredField(
                              _countryController,
                              'Pays (ISO2)',
                              validator: _validateCountry,
                              keyboardType: TextInputType.text,
                              hintText: 'BJ',
                              textCapitalization: TextCapitalization.characters,
                            ),
                            _requiredField(
                              _cityController,
                              'Ville',
                              validator: _validateRequired,
                              keyboardType: TextInputType.text,
                              textCapitalization: TextCapitalization.words,
                            ),
                            _requiredField(
                              _contactController,
                              'Téléphone ou Email',
                              validator: _validateContact,
                              keyboardType: TextInputType.text,
                              hintText: '0196285601 ou email@domaine.com',
                            ),
                            _optionalField(
                              _referralController,
                              'Code parrainage (optionnel)',
                              validator: _validateReferralCode,
                              hintText: 'ex : jean500',
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF2962FF),
                                      Color(0xFF5F9CFF),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    disabledBackgroundColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: _isSubmitting ? null : _continue,
                                  child: _isSubmitting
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
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock, size: 14, color: Colors.green),
                        SizedBox(width: 6),
                        Text(
                          'Chiffrement bancaire 256-bit',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'DistribPay ©️ 2026',
                      style: TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
