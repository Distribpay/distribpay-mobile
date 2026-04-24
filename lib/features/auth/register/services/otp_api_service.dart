import 'package:distribpay/core/api/api_client.dart';

class OtpApiService {
  // ─────────────────────────────
  // STEP 3 — FINALISATION + ENVOI OTP INITIAL
  // ─────────────────────────────
  static Future<void> registerStep3({
    required String draftId,
    required String securityQuestion,
    required String securityAnswer,
  }) async {
    final Map<String, dynamic> data = await ApiClient.post(
      '/auth/register/step-3',
      body: {
        'draftId': draftId,
        'security_question': securityQuestion,
        'security_answer': securityAnswer,
        'accepted_terms': true,
      },
    );

    // Correction null-safety : data ne peut pas être null
    if (data['otpSent'] != true) {
      throw Exception('OTP_NOT_SENT');
    }
  }

  // ─────────────────────────────
  // VERIFY OTP (activation compte)
  // ─────────────────────────────
  static Future<void> verifyOtp({
    required String contact,
    required String otp,
  }) async {
    await ApiClient.post(
      '/auth/register/verify-otp',
      body: {
        'contact': contact,
        'otp': otp,
      },
    );
  }

  // ─────────────────────────────
  // RESEND OTP — VERSION CONTACT
  // ─────────────────────────────
  static Future<void> resendOtp({
    required String contact,
  }) async {
    await ApiClient.post(
      '/auth/register/resend-otp',
      body: {
        'contact': contact,
      },
    );
  }

  // ─────────────────────────────
  // RESEND OTP — VERSION REGISTRATION DRAFT
  // ─────────────────────────────
  static Future<void> resendOtpForRegistration({
    required String draftId,
    required String securityQuestion,
    required String securityAnswer,
  }) async {
    await registerStep3(
      draftId: draftId,
      securityQuestion: securityQuestion,
      securityAnswer: securityAnswer,
    );
  }

  // ─────────────────────────────
  // ALIAS COMPATIBILITÉ
  // ─────────────────────────────
  static Future<void> sendOtp({
    required String contact,
  }) async {
    return resendOtp(contact: contact);
  }
}
