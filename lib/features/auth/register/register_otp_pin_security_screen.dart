// lib/features/auth/register/register_otp_pin_security_screen.dart

import 'dart:math';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/features/auth/register/models/registration_data.dart';
import 'package:distribpay/features/dashboard/dashboard_screen.dart';

enum RegisterVerificationStep { otp, pin }

class RegisterOtpPinSecurityScreen extends StatefulWidget {
  final RegistrationData registrationData;

  const RegisterOtpPinSecurityScreen({
    super.key,
    required this.registrationData,
  });

  @override
  State<RegisterOtpPinSecurityScreen> createState() =>
      _RegisterOtpPinSecurityScreenState();
}

class _RegisterOtpPinSecurityScreenState
    extends State<RegisterOtpPinSecurityScreen> with TickerProviderStateMixin {
  RegisterVerificationStep step = RegisterVerificationStep.otp;

  static const int otpLength = 6;
  static const int pinLength = 5;

  bool isLoading = false;

  // ✅ Anti double-submit
  bool _submitLock = false;
  bool _done = false;

  // PIN
  final pinController = TextEditingController();
  final confirmPinController = TextEditingController();

  // ✅ 2 réponses distinctes
  final loginAnswerController = TextEditingController();
  final recoveryAnswerController = TextEditingController();

  // Focus nodes (PIN + QA)
  final _pinFocus = FocusNode();
  final _confirmPinFocus = FocusNode();
  final _loginAnswerFocus = FocusNode();
  final _recoveryAnswerFocus = FocusNode();

  // ✅ Catégories + questions (LOGIN)
  late final List<String> _categories;
  String? selectedLoginCategory;
  String? selectedLoginQuestion;

  // ✅ Catégories + questions (RECOVERY)
  String? selectedRecoveryCategory;
  String? selectedRecoveryQuestion;

  // OTP Controllers
  final List<TextEditingController> otpControllers =
      List.generate(otpLength, (_) => TextEditingController());
  final List<FocusNode> otpFocusNodes =
      List.generate(otpLength, (_) => FocusNode());

  // Validation live
  bool _pinOk = false;
  bool _confirmOk = false;
  bool _loginQaOk = false;
  bool _recoveryQaOk = false;

  // ✅ SecureStorage (tokens + device fingerprint)
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  // Keys (alignés avec ApiClient / AutoLoginService)
  static const String _kAccessToken = 'access_token';
  static const String _kRefreshToken = 'refresh_token';
  static const String _kDeviceFingerprint = 'device_fingerprint';

  @override
  void initState() {
    super.initState();

    _categories = _questionCategories.keys.toList();

    // Valeurs par défaut sûres
    if (_categories.isNotEmpty) {
      final c0 = _categories.first;
      final qs0 = _questionCategories[c0] ?? const <String>[];

      selectedLoginCategory = c0;
      selectedLoginQuestion = qs0.isNotEmpty ? qs0.first : null;

      selectedRecoveryCategory = c0;
      selectedRecoveryQuestion = qs0.isNotEmpty ? qs0.first : null;
    }

    pinController.addListener(_recomputeValidation);
    confirmPinController.addListener(_recomputeValidation);

    loginAnswerController.addListener(_recomputeValidation);
    recoveryAnswerController.addListener(_recomputeValidation);

    _recomputeValidation();
  }

  @override
  void dispose() {
    for (final c in otpControllers) {
      c.dispose();
    }
    for (final f in otpFocusNodes) {
      f.dispose();
    }

    pinController.dispose();
    confirmPinController.dispose();

    loginAnswerController.dispose();
    recoveryAnswerController.dispose();

    _pinFocus.dispose();
    _confirmPinFocus.dispose();
    _loginAnswerFocus.dispose();
    _recoveryAnswerFocus.dispose();

    super.dispose();
  }

  // ===============================
  // THEME / STYLE HELPERS
  // ===============================
  Color get _bg => const Color(0xFFF4F7FF);
  Color get _primary => const Color(0xFF2962FF);
  Color get _success => const Color(0xFF16C784);

  static const TextStyle _inputTextStyle = TextStyle(
    color: Colors.black87,
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle _hintStyle = TextStyle(
    color: Colors.black38,
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle _labelStyle = TextStyle(
    color: Colors.black87,
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );

  InputDecoration _fieldDeco(
    String label, {
    String? hint,
    IconData? icon,
    String? helper,
    String? errorText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      errorText: errorText,
      labelStyle: _labelStyle,
      floatingLabelStyle: _labelStyle,
      hintStyle: _hintStyle,
      helperStyle: const TextStyle(color: Colors.black45),
      errorStyle: const TextStyle(color: Color(0xFFCC3A3A)),
      prefixIcon: icon == null ? null : Icon(icon, color: Colors.black54),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF1F4F8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.transparent),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _primary, width: 2),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
    );
  }

  void showMessage(String msg, {bool error = true}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: error ? Colors.redAccent : _success,
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ===============================
  // HELPERS
  // ===============================
  String getOtp() => otpControllers.map((c) => c.text).join();

  String _normalizeContact(String input) {
    final c = input.trim().replaceAll(RegExp(r'\s+'), '');

    if (c.contains('@')) return c.toLowerCase();

    if (RegExp(r'^\+2290\d{9}$').hasMatch(c)) return c;
    if (RegExp(r'^0\d{9}$').hasMatch(c)) return '+229$c';
    if (RegExp(r'^\+229\d{9}$').hasMatch(c)) {
      return c.replaceFirst('+229', '+2290');
    }
    if (c.startsWith('00')) return '+${c.substring(2)}';

    return c;
  }

  bool _isValidContact(String? contact) {
    if (contact == null || contact.trim().isEmpty) return false;

    final c = contact.trim().replaceAll(RegExp(r'\s+'), '');

    final phoneRegexLocalBJ = RegExp(r'^0\d{9}$');
    final phoneRegexIntlBJ = RegExp(r'^\+2290\d{9}$');
    final phoneRegexIntlBJNo0 = RegExp(r'^\+229\d{9}$');

    if (phoneRegexLocalBJ.hasMatch(c) ||
        phoneRegexIntlBJ.hasMatch(c) ||
        phoneRegexIntlBJNo0.hasMatch(c)) {
      return true;
    }

    final emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$');
    return emailRegex.hasMatch(c);
  }

  String? _tryGetDraftId() {
    try {
      final dynamic d = widget.registrationData;
      final v = d.draftId ?? d.draft_id ?? d.draftID;
      if (v == null) return null;
      final s = v.toString().trim();
      return s.isEmpty ? null : s;
    } catch (_) {
      return null;
    }
  }

  String? _tryGetContact() {
    try {
      final dynamic d = widget.registrationData;
      final v = d.contact;
      if (v is String && v.trim().isNotEmpty) return v.trim();
    } catch (_) {}

    try {
      final email = widget.registrationData.email;
      if (email != null && email.trim().isNotEmpty) return email.trim();
    } catch (_) {}

    try {
      final phone = widget.registrationData.phone;
      if (phone != null && phone.trim().isNotEmpty) return phone.trim();
    } catch (_) {}

    return null;
  }

  bool _isValidPin(String pin) => RegExp(r'^\d{5}$').hasMatch(pin);

  String _normalizeAnswer(String v) =>
      v.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  void _recomputeValidation() {
    final pin = pinController.text.trim();
    final confirm = confirmPinController.text.trim();

    final loginAns = _normalizeAnswer(loginAnswerController.text);
    final recoveryAns = _normalizeAnswer(recoveryAnswerController.text);

    final pinOk = _isValidPin(pin);
    final confirmOk = pinOk && confirm == pin;

    final loginQaOk = (selectedLoginCategory != null &&
            selectedLoginCategory!.trim().isNotEmpty &&
            selectedLoginQuestion != null &&
            selectedLoginQuestion!.trim().isNotEmpty) &&
        loginAns.length >= 2;

    final recoveryQaOk = (selectedRecoveryCategory != null &&
            selectedRecoveryCategory!.trim().isNotEmpty &&
            selectedRecoveryQuestion != null &&
            selectedRecoveryQuestion!.trim().isNotEmpty) &&
        recoveryAns.length >= 2;

    final changed = pinOk != _pinOk ||
        confirmOk != _confirmOk ||
        loginQaOk != _loginQaOk ||
        recoveryQaOk != _recoveryQaOk;

    if (changed && mounted) {
      setState(() {
        _pinOk = pinOk;
        _confirmOk = confirmOk;
        _loginQaOk = loginQaOk;
        _recoveryQaOk = recoveryQaOk;
      });
    }
  }

  bool get _canSubmitPin =>
      _pinOk &&
      _confirmOk &&
      _loginQaOk &&
      _recoveryQaOk &&
      !isLoading &&
      !_submitLock &&
      !_done;

  // ===============================
  // DEVICE
  // ===============================
  Future<String> _getOrCreateDeviceFingerprint() async {
    final existing = await _storage.read(key: _kDeviceFingerprint);
    if (existing != null && existing.trim().isNotEmpty) return existing.trim();

    final r = Random.secure();
    final v =
        '${DateTime.now().microsecondsSinceEpoch}-${r.nextInt(1 << 32)}-${r.nextInt(1 << 32)}';
    await _storage.write(key: _kDeviceFingerprint, value: v);
    return v;
  }

  String _deviceType() {
    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux)
      return 'desktop';
    return 'mobile';
  }

  // ===============================
  // AUTH RESET
  // ===============================
  Future<void> _clearAuthStorage() async {
    await _storage.delete(key: _kAccessToken);
    await _storage.delete(key: _kRefreshToken);
  }

  Future<void> _saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _kAccessToken, value: accessToken);
    await _storage.write(key: _kRefreshToken, value: refreshToken);
  }

  // ===============================
  // VERIFY OTP
  // ===============================
  Future<void> verifyOtp() async {
    if (isLoading || _submitLock || _done) return;

    final otp = getOtp();
    final rawContact = _tryGetContact();

    if (otp.length != otpLength) {
      showMessage("Code incomplet");
      return;
    }

    if (!_isValidContact(rawContact)) {
      showMessage("Contact invalide");
      return;
    }

    final contact = _normalizeContact(rawContact!);
    final draftId = _tryGetDraftId();

    setState(() => isLoading = true);

    try {
      final Map<String, dynamic> body = {"contact": contact, "otp": otp};

      if (draftId != null) {
        body["draftId"] = draftId;
        body["draft_id"] = draftId;
      }

      await ApiClient.post(
        "/auth/register/verify-otp",
        body: body,
        auth: false,
      );

      if (!mounted) return;

      setState(() {
        step = RegisterVerificationStep.pin;
        isLoading = false;
      });

      Future.microtask(() {
        if (mounted) _pinFocus.requestFocus();
      });

      showMessage("OTP vérifié", error: false);
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);

      final msg = e.toString();

      if (msg.contains('DRAFT_NOT_FOUND')) {
        showMessage("Inscription introuvable. Recommencez.");
        return;
      }
      if (msg.contains('OTP_EXPIRED')) {
        showMessage("OTP expiré. Redemandez un code.");
        return;
      }
      if (msg.contains('OTP_INVALID')) {
        showMessage("OTP incorrect");
        return;
      }

      showMessage("OTP incorrect");
    }
  }

  // ===============================
  // AUTO LOGIN AFTER REGISTER
  // ===============================
  Future<void> _autoLoginAfterRegister({
    required String contact,
    required String pin,
  }) async {
    final fingerprint = await _getOrCreateDeviceFingerprint();

    final data = await ApiClient.post(
      "/auth/login/verify-pin",
      auth: false,
      body: {
        "contact": contact,
        "pin": pin,
        "device": {"type": _deviceType(), "fingerprint": fingerprint},
      },
    );

    String? pick(Map<String, dynamic> bag, String a, String b) {
      final v1 = bag[a];
      if (v1 is String && v1.isNotEmpty) return v1;
      final v2 = bag[b];
      if (v2 is String && v2.isNotEmpty) return v2;
      return null;
    }

    final access =
        pick(data, 'access_token', 'accessToken') ?? (data['token'] as String?);
    final refresh = pick(data, 'refresh_token', 'refreshToken');

    if (access == null ||
        access.isEmpty ||
        refresh == null ||
        refresh.isEmpty) {
      throw Exception('TOKENS_MISSING_AFTER_LOGIN');
    }

    await _saveTokens(accessToken: access, refreshToken: refresh);
  }

  // ===============================
  // CREATE PIN (avec 2 QA ✅)
  // ===============================
  Future<void> _createPin() async {
    if (!_canSubmitPin) return;

    _submitLock = true;

    final rawContact = _tryGetContact();
    final draftId = _tryGetDraftId();

    if (!_isValidContact(rawContact)) {
      _submitLock = false;
      showMessage("Contact invalide");
      return;
    }

    if (draftId == null || draftId.trim().isEmpty) {
      _submitLock = false;
      showMessage("DraftId manquant");
      return;
    }

    final contact = _normalizeContact(rawContact!);
    final pin = pinController.text.trim();

    final loginQuestion = (selectedLoginQuestion ?? '').trim();
    final recoveryQuestion = (selectedRecoveryQuestion ?? '').trim();

    final loginAnswer = _normalizeAnswer(loginAnswerController.text);
    final recoveryAnswer = _normalizeAnswer(recoveryAnswerController.text);

    FocusScope.of(context).unfocus();
    setState(() => isLoading = true);

    try {
      await ApiClient.post(
        "/auth/register/create-pin",
        auth: false,
        body: {
          "contact": contact,
          "draftId": draftId,
          "draft_id": draftId,
          "pin": pin,

          // compat legacy (1 seule question) -> login
          "security_question": loginQuestion,
          "security_answer": loginAnswer,

          // nouveau (2 questions)
          "login_security_question": loginQuestion,
          "login_security_answer": loginAnswer,
          "recovery_security_question": recoveryQuestion,
          "recovery_security_answer": recoveryAnswer,
        },
      );

      await _clearAuthStorage();
      await _autoLoginAfterRegister(contact: contact, pin: pin);

      if (!mounted) return;

      setState(() {
        isLoading = false;
        _done = true;
      });

      showMessage("Compte créé ✅", error: false);

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);
      _submitLock = false;

      final msg = e.toString();

      if (msg.contains('OTP_NOT_VERIFIED')) {
        showMessage("OTP non vérifié. Reprenez l’étape OTP.");
        setState(() => step = RegisterVerificationStep.otp);
        return;
      }

      if (msg.contains('DUPLICATE_KEY')) {
        showMessage("Donnée déjà utilisée (contact)");
        return;
      }

      if (msg.contains('INVALID_PIN') ||
          msg.contains('INVALID_PIN_FORMAT') ||
          msg.contains('PIN_NOT_SET')) {
        showMessage("PIN invalide");
        return;
      }

      if (msg.contains('TOKENS_MISSING_AFTER_LOGIN')) {
        await _clearAuthStorage();
        showMessage(
            "Compte créé, mais auto-connexion échouée. Reconnectez-vous.");
        return;
      }

      showMessage("Création du compte impossible");
    }
  }

  // ===============================
  // OTP UI
  // ===============================
  Widget buildOtpBox(int index) {
    final bool hasFocus = otpFocusNodes[index].hasFocus;

    return Focus(
      onFocusChange: (_) {
        if (mounted) setState(() {});
      },
      child: AspectRatio(
        aspectRatio: 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasFocus ? _primary : Colors.grey.shade300,
              width: 2,
            ),
            boxShadow: [
              if (hasFocus)
                BoxShadow(
                  color: _primary.withValues(alpha: 0.18),
                  blurRadius: 12,
                ),
            ],
          ),
          child: Center(
            child: TextField(
              controller: otpControllers[index],
              focusNode: otpFocusNodes[index],
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              cursorColor: _primary,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(1),
              ],
              decoration: const InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (value) {
                if (value.isEmpty) {
                  if (index > 0) otpFocusNodes[index - 1].requestFocus();
                  return;
                }

                if (index < otpLength - 1) {
                  otpFocusNodes[index + 1].requestFocus();
                } else {
                  otpFocusNodes[index].unfocus();
                }
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _progressHeader() {
    final isOtp = step == RegisterVerificationStep.otp;
    final title = isOtp ? "Vérification" : "Sécurisation";
    final subtitle = isOtp ? "Entrez le code OTP" : "PIN + Questions";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 13.5,
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: isOtp ? 0.5 : 1.0,
            backgroundColor: Colors.black12,
            color: _primary,
          ),
        ),
      ],
    );
  }

  Widget buildOtp() {
    final raw = _tryGetContact();
    final displayContact = raw == null ? null : _normalizeContact(raw);

    return _Card(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _progressHeader(),
          const SizedBox(height: 18),
          _HeaderIcon(
            icon: Icons.lock_outline,
            color: _primary,
            bg: _primary.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 14),
          const Text(
            "Vérification OTP",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 6),
          Text("Entrez le code reçu",
              style: TextStyle(color: Colors.grey.shade700)),
          const SizedBox(height: 6),
          if (displayContact != null && displayContact.isNotEmpty)
            Text(
              displayContact,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Colors.black87,
                fontSize: 14.5,
              ),
            ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final bool compact = constraints.maxWidth < 330;
              final double gap = compact ? 8 : 10;

              return Row(
                children: List.generate(otpLength, (i) {
                  return Expanded(
                    child: Padding(
                      padding:
                          EdgeInsets.only(right: i == otpLength - 1 ? 0 : gap),
                      child: buildOtpBox(i),
                    ),
                  );
                }),
              );
            },
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: isLoading ? null : verifyOtp,
              child: isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      "Vérifier",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ===============================
  // PIN UI
  // ===============================
  Widget buildPin() {
    final loginQuestions = selectedLoginCategory == null
        ? <String>[]
        : (_questionCategories[selectedLoginCategory] ?? <String>[]);

    final recoveryQuestions = selectedRecoveryCategory == null
        ? <String>[]
        : (_questionCategories[selectedRecoveryCategory] ?? <String>[]);

    final pin = pinController.text.trim();
    final confirm = confirmPinController.text.trim();

    final pinError =
        pin.isEmpty ? null : (_isValidPin(pin) ? null : "5 chiffres requis");
    final confirmError =
        confirm.isEmpty ? null : (confirm == pin ? null : "Ne correspond pas");

    final bool fieldsEnabled = !(isLoading || _done);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _progressHeader(),
          const SizedBox(height: 18),
          Center(
            child: _HeaderIcon(
              icon: Icons.verified_user_outlined,
              color: _success,
              bg: _success.withValues(alpha: 0.12),
            ),
          ),
          const SizedBox(height: 14),
          const Center(
            child: Text(
              "Sécurisez votre compte",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.black,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              "PIN + 2 questions (connexion & récupération)",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ),
          const SizedBox(height: 18),
          const _SectionTitle("1) Code PIN"),
          const SizedBox(height: 10),
          TextField(
            controller: pinController,
            focusNode: _pinFocus,
            style: _inputTextStyle,
            cursorColor: _primary,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: pinLength,
            enabled: fieldsEnabled,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(pinLength),
            ],
            decoration: _fieldDeco(
              "PIN (5 chiffres)",
              icon: Icons.pin_outlined,
              helper: "Choisissez un code difficile à deviner.",
              errorText: pinError,
            ).copyWith(counterText: ''),
            onChanged: (v) {
              if (v.trim().length == pinLength) _confirmPinFocus.requestFocus();
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: confirmPinController,
            focusNode: _confirmPinFocus,
            style: _inputTextStyle,
            cursorColor: _primary,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: pinLength,
            enabled: fieldsEnabled,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(pinLength),
            ],
            decoration: _fieldDeco(
              "Confirmer le PIN",
              icon: Icons.pin_outlined,
              errorText: confirmError,
            ).copyWith(counterText: ''),
            onChanged: (v) {
              if (v.trim().length == pinLength) {
                _loginAnswerFocus.requestFocus();
              }
            },
          ),
          const SizedBox(height: 18),
          _MiniCard(
            title: "2) Sécurité (connexion)",
            subtitle: "Demandée quand vous vous connectez.",
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  key: ValueKey('login_cat_${selectedLoginCategory ?? ''}'),
                  isExpanded: true,
                  initialValue: selectedLoginCategory,
                  style: _inputTextStyle,
                  dropdownColor: Colors.white,
                  items: _categories
                      .map((c) => DropdownMenuItem<String>(
                            value: c,
                            child: Text(
                              c,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _inputTextStyle,
                            ),
                          ))
                      .toList(),
                  onChanged: fieldsEnabled
                      ? (v) {
                          if (v == null) return;
                          final qs = _questionCategories[v] ?? <String>[];
                          setState(() {
                            selectedLoginCategory = v;
                            selectedLoginQuestion =
                                qs.isNotEmpty ? qs.first : null;
                          });
                          _recomputeValidation();
                        }
                      : null,
                  decoration:
                      _fieldDeco("Catégorie", icon: Icons.category_outlined),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  key: ValueKey(
                      'login_q_${selectedLoginCategory ?? ''}_${selectedLoginQuestion ?? ''}'),
                  isExpanded: true,
                  initialValue: selectedLoginQuestion,
                  style: _inputTextStyle,
                  dropdownColor: Colors.white,
                  items: loginQuestions
                      .map((q) => DropdownMenuItem<String>(
                            value: q,
                            child: Text(
                              q,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _inputTextStyle,
                            ),
                          ))
                      .toList(),
                  onChanged: fieldsEnabled
                      ? (v) {
                          if (v == null) return;
                          setState(() => selectedLoginQuestion = v);
                          _recomputeValidation();
                        }
                      : null,
                  decoration: _fieldDeco("Question", icon: Icons.help_outline),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: loginAnswerController,
                  focusNode: _loginAnswerFocus,
                  style: _inputTextStyle,
                  cursorColor: _primary,
                  enabled: fieldsEnabled,
                  decoration: _fieldDeco(
                    "Réponse",
                    icon: Icons.edit_outlined,
                    hint: "Ex: sossou",
                  ),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _recoveryAnswerFocus.requestFocus(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _MiniCard(
            title: "3) Sécurité (récupération PIN)",
            subtitle: "Utilisée uniquement si vous oubliez votre PIN.",
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  key: ValueKey('rec_cat_${selectedRecoveryCategory ?? ''}'),
                  isExpanded: true,
                  initialValue: selectedRecoveryCategory,
                  style: _inputTextStyle,
                  dropdownColor: Colors.white,
                  items: _categories
                      .map((c) => DropdownMenuItem<String>(
                            value: c,
                            child: Text(
                              c,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _inputTextStyle,
                            ),
                          ))
                      .toList(),
                  onChanged: fieldsEnabled
                      ? (v) {
                          if (v == null) return;
                          final qs = _questionCategories[v] ?? <String>[];
                          setState(() {
                            selectedRecoveryCategory = v;
                            selectedRecoveryQuestion =
                                qs.isNotEmpty ? qs.first : null;
                          });
                          _recomputeValidation();
                        }
                      : null,
                  decoration:
                      _fieldDeco("Catégorie", icon: Icons.category_outlined),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  key: ValueKey(
                      'rec_q_${selectedRecoveryCategory ?? ''}_${selectedRecoveryQuestion ?? ''}'),
                  isExpanded: true,
                  initialValue: selectedRecoveryQuestion,
                  style: _inputTextStyle,
                  dropdownColor: Colors.white,
                  items: recoveryQuestions
                      .map((q) => DropdownMenuItem<String>(
                            value: q,
                            child: Text(
                              q,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _inputTextStyle,
                            ),
                          ))
                      .toList(),
                  onChanged: fieldsEnabled
                      ? (v) {
                          if (v == null) return;
                          setState(() => selectedRecoveryQuestion = v);
                          _recomputeValidation();
                        }
                      : null,
                  decoration: _fieldDeco("Question", icon: Icons.help_outline),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: recoveryAnswerController,
                  focusNode: _recoveryAnswerFocus,
                  style: _inputTextStyle,
                  cursorColor: _primary,
                  enabled: fieldsEnabled,
                  decoration: _fieldDeco(
                    "Réponse",
                    icon: Icons.edit_outlined,
                    hint: "Ex: maison verte",
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _canSubmitPin ? _primary : Colors.grey.shade400,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _canSubmitPin ? _createPin : null,
              child: isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      "Créer mon compte",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ===============================
  // MAIN BUILD
  // ===============================
  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        colorSchemeSeed: _primary,
      ),
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.black,
          title: const Text(
            "Activation",
            style: TextStyle(color: Colors.black),
          ),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      child: step == RegisterVerificationStep.otp
                          ? buildOtp()
                          : buildPin(),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ===============================
// SMALL UI WIDGETS
// ===============================
class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      constraints: const BoxConstraints(maxWidth: 560),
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
      child: child,
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bg;

  const _HeaderIcon({
    required this.icon,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, color: color, size: 36),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: Colors.black,
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _MiniCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: Colors.black,
              )),
          const SizedBox(height: 4),
          Text(subtitle,
              style: TextStyle(
                fontSize: 12.5,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

// ✅ Questions (catégories → liste)
final Map<String, List<String>> _questionCategories = {
  'Famille & enfance (classiques)': [
    'Quel est le prénom de votre mère ?',
    'Quel est le prénom de votre père ?',
    'Quel est le prénom de votre grand-mère maternelle ?',
    'Quel est le prénom de votre grand-père paternel ?',
    'Quel est votre surnom d’enfance ?',
    'Avec qui avez-vous le plus grandi ?',
    'Quel est le prénom de votre meilleur ami d’enfance ?',
    'Quel était le nom de votre jouet préféré enfant ?',
    'Quel souvenir d’enfance vous marque le plus ?',
  ],
  'École & formation (recommandé fintech)': [
    'Quel est le nom de votre première école ?',
    'Quel était le prénom de votre instituteur(trice) en primaire ?',
    'Quel était votre surnom à l’école ?',
    'Dans quelle classe étiez-vous lors de votre premier examen important ?',
    'Quel est le nom de votre lycée ?',
    'Quelle était votre matière préférée à l’école ?',
  ],
  'Origines & lieux (précis)': [
    'Dans quelle ville êtes-vous né(e) ?',
    'Dans quel quartier ou village avez-vous grandi ?',
    'Quel est le nom de la rue ou zone où vous avez grandi ?',
    'Quel lieu vous apaise le plus ?',
    'Où vous sentez-vous vraiment chez vous ?',
    'Quelle ville représente le plus votre enfance ?',
  ],
  'Souvenirs personnels (moins devinables)': [
    'Quel est le prénom d’un professeur qui vous a marqué ?',
    'Quel est le nom du premier téléphone que vous avez eu ?',
    'Quel est le nom de votre premier employeur ou activité professionnelle ?',
    'Quelle personne a le plus influencé votre parcours ?',
    'Quel défi personnel vous a le plus forgé ?',
  ],
  'Préférences (moins sécurisé)': [
    'Quelle couleur préférez-vous ?',
    'Quel plat africain aimez-vous le plus ?',
    'Quel sport ou loisir vous détend le plus ?',
    'Quel type de musique vous inspire le plus ?',
  ],
};
