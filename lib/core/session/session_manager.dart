class SessionManager {
  static String? _userId;

  static void startSession(String userId) {
    _userId = userId;
  }

  static String? get userId => _userId;

  static bool get isLoggedIn => _userId != null;

  static void clear() {
    _userId = null;
  }
}
