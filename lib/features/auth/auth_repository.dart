import 'dart:convert';

import '../../core/network/api_client.dart';
import 'auth_session.dart';

class AuthRepository {
  AuthRepository({ApiClient? apiClient, AuthSessionStorage? sessionStorage})
    : _apiClient = apiClient ?? ApiClient(),
      _sessionStorage = sessionStorage ?? AuthSessionStorage();

  final ApiClient _apiClient;
  final AuthSessionStorage _sessionStorage;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final data = await _apiClient.post(
      '/api/auth/login',
      body: <String, dynamic>{'email': email.trim(), 'password': password},
    );

    final user = data['user'] as Map<String, dynamic>;
    final session = AuthSession(
      accessToken: data['access_token'] as String,
      userId: (user['id'] as num).toInt(),
      email: user['email'] as String,
      role: user['role'] as String,
    );
    await _sessionStorage.save(session);
    return session;
  }

  Future<AuthSession> registerStudent({
    required String fullName,
    required String password,
    required String school,
    required String section,
    int grade = 8,
  }) async {
    final data = await _apiClient.post(
      '/api/auth/students/register',
      body: <String, dynamic>{
        'full_name': fullName.trim(),
        'password': password,
        'school': school,
        'section': section,
        'grade': grade,
      },
    );

    final user = data['user'] as Map<String, dynamic>;
    final session = AuthSession(
      accessToken: data['access_token'] as String,
      userId: (user['id'] as num).toInt(),
      email: user['email'] as String,
      role: user['role'] as String,
    );
    await _sessionStorage.save(session);
    return session;
  }

  Future<AuthSession> loginStudent({
    required String fullName,
    required String password,
  }) async {
    final data = await _apiClient.post(
      '/api/auth/students/login',
      body: {'full_name': fullName.trim(), 'password': password},
    );
    return _saveSession(data);
  }

  Future<AuthSession> _saveSession(Map<String, dynamic> data) async {
    final user = data['user'] as Map<String, dynamic>;
    final session = AuthSession(
      accessToken: data['access_token'] as String,
      userId: (user['id'] as num).toInt(),
      email: user['email'] as String,
      role: user['role'] as String,
    );
    await _sessionStorage.save(session);
    return session;
  }

  Future<void> logout() => _sessionStorage.clear();

  Future<String> uploadStudentPhoto(List<int> bytes) async {
    final token = await accessToken();
    final data = await _apiClient.post(
      '/api/students/me/photo',
      accessToken: token,
      body: <String, dynamic>{'data': base64Encode(bytes)},
    );
    return data['photo_url'] as String;
  }

  Future<String?> accessToken() => _sessionStorage.accessToken();
}
