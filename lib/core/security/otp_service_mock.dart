import 'dart:async';
import 'otp_service.dart';
import 'otp_result.dart';

class OtpServiceMock implements OtpService {
  int _attempts = 0;
  static const int _maxAttempts = 3;

  @override
  Future<void> sendOtp({
    required String userId,
    required OtpChannel channel,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));
    // ignore: avoid_print
    print('📨 [MOCK] OTP envoyé à $userId via $channel');
  }

  @override
  Future<OtpResult> verifyOtp({
    required String userId,
    required String code,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));

    if (_attempts >= _maxAttempts) {
      return const OtpResult(
        valid: false,
        isBlocked: true,
        retryInSeconds: 300, // 5 minutes
      );
    }

    if (code == '123456') {
      _attempts = 0;
      return const OtpResult(valid: true);
    }

    _attempts++;

    if (_attempts >= _maxAttempts) {
      return const OtpResult(
        valid: false,
        isBlocked: true,
        retryInSeconds: 300,
      );
    }

    return OtpResult(
      valid: false,
      attemptsLeft: _maxAttempts - _attempts,
    );
  }
}
