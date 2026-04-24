class RegistrationData {
  // ─────────────────────────────
  // 🆔 DRAFT ID (BACKEND FLOW)
  // ─────────────────────────────
  String? _draftId;

  // ─────────────────────────────
  // 🧍 IDENTITÉ — STEP 1
  // ─────────────────────────────
  String? _firstName;
  String? _lastName;

  String? _countryCode;
  String? _countryLabel;

  String? _city;
  String? _birthPlace;
  String? _address;
  String? _idNumber;
  String? _referralCode;

  String? _accountType;
  String? _businessType;

  // ─────────────────────────────
  // 🔐 SÉCURITÉ — STEP 2
  // ─────────────────────────────
  String? _phone;
  String? _email;
  String? _hashedPin;

  String? _securityQuestion1;
  String? _securityAnswer1;

  // ─────────────────────────────
  // 🔐 VALIDATION — STEP 3
  // ─────────────────────────────
  String? _securityQuestion2;
  String? _securityAnswer2;

  // ─────────────────────────────
  // 🧠 MÉTADONNÉES
  // ─────────────────────────────
  bool _acceptedTerms = false;
  final DateTime createdAt = DateTime.now();

  // ─────────────────────────────
  // GETTERS / SETTERS
  // ─────────────────────────────

  String? get draftId => _draftId;
  set draftId(String? v) => _draftId = _clean(v);

  String? get firstName => _firstName;
  set firstName(String? v) => _firstName = _clean(v);

  String? get lastName => _lastName;
  set lastName(String? v) => _lastName = _clean(v);

  String? get countryCode => _countryCode;
  set countryCode(String? v) => _countryCode = _upperIso2(v);

  String? get countryLabel => _countryLabel;
  set countryLabel(String? v) => _countryLabel = _clean(v);

  String? get city => _city;
  set city(String? v) => _city = _clean(v);

  String? get birthPlace => _birthPlace;
  set birthPlace(String? v) => _birthPlace = _clean(v);

  String? get address => _address;
  set address(String? v) => _address = _clean(v);

  String? get idNumber => _idNumber;
  set idNumber(String? v) => _idNumber = _clean(v);

  String? get referralCode => _referralCode;
  set referralCode(String? v) {
    final clean = _clean(v);
    _referralCode = clean == null ? null : clean.toLowerCase();
  }

  String? get accountType => _accountType;
  set accountType(String? v) => _accountType = _upper(_clean(v));

  String? get businessType => _businessType;
  set businessType(String? v) => _businessType = _upper(_clean(v));

  // ─────────────────────────────
  // CONTACT: phone/email
  // ─────────────────────────────

  static String? normalizeBeninPhoneStrict(String input) {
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

  set phone(String? value) {
    final raw = _clean(value);

    if (raw == null) {
      _phone = null;
      return;
    }

    _phone = normalizeBeninPhoneStrict(raw);
  }

  String? get phone => _phone;

  String? get email => _email;
  set email(String? v) {
    final raw = _clean(v);
    _email = raw == null ? null : raw.toLowerCase();
  }

  String? get hashedPin => _hashedPin;
  set hashedPin(String? v) => _hashedPin = v;

  String? get securityQuestion1 => _securityQuestion1;
  set securityQuestion1(String? v) => _securityQuestion1 = _clean(v);

  String? get securityAnswer1 => _securityAnswer1;
  set securityAnswer1(String? v) => _securityAnswer1 = _clean(v);

  String? get securityQuestion2 => _securityQuestion2;
  set securityQuestion2(String? v) => _securityQuestion2 = _clean(v);

  String? get securityAnswer2 => _securityAnswer2;
  set securityAnswer2(String? v) => _securityAnswer2 = _clean(v);

  bool get acceptedTerms => _acceptedTerms;
  set acceptedTerms(bool v) => _acceptedTerms = v;

  // ─────────────────────────────
  // UTILITAIRES
  // ─────────────────────────────

  bool get hasPhone => _phone != null && _phone!.isNotEmpty;
  bool get hasEmail => _email != null && _email!.isNotEmpty;

  String? get contact {
    if (hasPhone) return _phone;
    if (hasEmail) return _email;
    return null;
  }

  String? get normalizedPhone => _phone;

  bool get isStep1Complete =>
      _notEmpty(_firstName) &&
      _notEmpty(_lastName) &&
      _notEmpty(_countryCode) &&
      _notEmpty(_city);

  bool get isStep2Complete =>
      contact != null &&
      _notEmpty(_hashedPin) &&
      _notEmpty(_securityQuestion1) &&
      _notEmpty(_securityAnswer1);

  bool get isStep3Complete =>
      _notEmpty(_securityQuestion2) && _notEmpty(_securityAnswer2);

  Map<String, dynamic> toJson() {
    return {
      'draftId': draftId,
      'first_name': firstName,
      'last_name': lastName,
      'country': countryCode,
      'city': city,
      'birth_place': birthPlace,
      'address': address,
      'id_number': idNumber,
      'referral_code': referralCode,
      'account_type': accountType,
      'business_type': businessType,
      'phone': phone,
      'email': email,
      'contact': contact,
      'hashed_pin': hashedPin,
      'security_question_1': securityQuestion1,
      'security_answer_1': securityAnswer1,
      'security_question_2': securityQuestion2,
      'security_answer_2': securityAnswer2,
      'accepted_terms': acceptedTerms,
      'created_at': createdAt.toIso8601String(),
    };
  }

  // ─────────────────────────────
  // HELPERS
  // ─────────────────────────────

  static bool _notEmpty(String? v) => v != null && v.trim().isNotEmpty;

  static String? _clean(String? v) {
    final s = v?.trim();
    if (s == null || s.isEmpty) return null;
    return s;
  }

  static String? _upper(String? v) => v == null ? null : v.toUpperCase();

  static String? _upperIso2(String? v) {
    final s = _clean(v);
    if (s == null) return null;
    return s.toUpperCase();
  }
}
