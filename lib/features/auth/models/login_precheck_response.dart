class LoginPrecheckResponse {
  final String userId;
  final String fullName;
  final bool deviceRecognized;
  final String? securityQuestion;

  const LoginPrecheckResponse({
    required this.userId,
    required this.fullName,
    required this.deviceRecognized,
    this.securityQuestion,
  });

  static String _pickString(Map<String, dynamic> json, List<String> keys) {
    for (final k in keys) {
      final v = json[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return '';
  }

  static bool _pickBool(Map<String, dynamic> json, List<String> keys) {
    for (final k in keys) {
      final v = json[k];
      if (v is bool) return v;
      if (v is String) {
        final s = v.trim().toLowerCase();
        if (s == 'true') return true;
        if (s == 'false') return false;
      }
      if (v is num) return v != 0;
    }
    return false;
  }

  factory LoginPrecheckResponse.fromJson(Map<String, dynamic> json) {
    final userId = _pickString(json, const ['user_id', 'userId', 'id', '_id']);
    final fullName = _pickString(json, const [
      'full_name',
      'fullName',
      'name',
    ]);

    final deviceRecognized = _pickBool(json, const [
      'device_recognized',
      'deviceRecognized',
      'recognized',
    ]);

    final securityQuestion = _pickString(json, const [
      'security_question',
      'securityQuestion',
      'question',
    ]);

    return LoginPrecheckResponse(
      userId: userId,
      fullName: fullName.isNotEmpty ? fullName : 'Utilisateur',
      deviceRecognized: deviceRecognized,
      securityQuestion: securityQuestion.isNotEmpty ? securityQuestion : null,
    );
  }
}
