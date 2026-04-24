import 'dart:async';

import 'otp_service.dart';
import 'otp_result.dart';

class OtpServiceApi implements OtpService {
  @override
  Future<void> sendOtp({
    required String userId,
    required OtpChannel channel,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));
    // Appel API réel ici
  }

  @override
  Future<OtpResult> verifyOtp({
    required String userId,
    required String code,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));

    if (code == '123456') {
      return OtpResult(valid: true);
    }

    return OtpResult(
      valid: false,
      attemptsLeft: 2,
    );
  }
}
