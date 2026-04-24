import 'models/login_precheck_response.dart';

abstract class AuthService {
  Future<LoginPrecheckResponse> precheckLogin({
    required String identifier,
    required String deviceId,
  });
}
