import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.userId,
    required this.email,
    required this.role,
  });

  final String accessToken;
  final int userId;
  final String email;
  final String role;
}

class AuthSessionStorage {
  static const _tokenKey = 'auth_access_token';
  static const _userKey = 'auth_user';

  Future<void> save(AuthSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, session.accessToken);
    await prefs.setString(
      _userKey,
      jsonEncode({
        'id': session.userId,
        'email': session.email,
        'role': session.role,
      }),
    );
  }

  Future<AuthSession?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final userJson = prefs.getString(_userKey);
    if (token == null || userJson == null) return null;

    try {
      final user = jsonDecode(userJson) as Map<String, dynamic>;
      return AuthSession(
        accessToken: token,
        userId: (user['id'] as num).toInt(),
        email: user['email'] as String,
        role: user['role'] as String,
      );
    } on FormatException {
      await clear();
      return null;
    } on TypeError {
      await clear();
      return null;
    }
  }

  Future<String?> accessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }
}
