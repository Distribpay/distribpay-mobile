import 'otp_result.dart';

enum OtpChannel { sms, email }

abstract class OtpService {
  Future<void> sendOtp({
    required String userId,
    required OtpChannel channel,
  });

  Future<OtpResult> verifyOtp({
    required String userId,
    required String code,
  });
}
