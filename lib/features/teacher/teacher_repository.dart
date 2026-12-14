import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/network/api_config.dart';
import '../auth/auth_repository.dart';
import 'teacher_models.dart';

class TeacherProfile {
  const TeacherProfile({
    required this.name,
    required this.email,
    required this.phone,
    this.photoUrl,
  });

  final String name;
  final String email;
  final String phone;
  final String? photoUrl;
}

class TeacherExam {
  const TeacherExam({
    required this.id,
    required this.title,
    required this.grade,
  });

  final String id;
  final String title;
  final int grade;

  factory TeacherExam.fromJson(Map<String, dynamic> json) => TeacherExam(
    id: json['id'].toString(),
    title: json['title'] as String,
    grade: (json['grade'] as num).toInt(),
  );
}

abstract class TeacherRepository {
  Future<TeacherProfile> fetchProfile();
  Future<TeacherProfile> updateProfile({
    required String email,
    required String phone,
    String currentPassword,
    String newPassword,
    String confirmPassword,
  });
  Future<String> uploadPhoto(List<int> bytes);
  Future<TeacherDashboard> fetchDashboard();
  Future<List<TeacherExam>> fetchExams();
  Future<List<StudentRecord>> fetchStudents();
  Future<StudentDetail> fetchStudentDetail(String studentId);
  Future<void> createQuestion(String examId, Map<String, dynamic> payload);
}

class ApiTeacherRepository implements TeacherRepository {
  const ApiTeacherRepository();

  Future<Map<String, String>> _headers() async {
    final token = await AuthRepository().accessToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> _get(String path) async {
    final response = await http
        .get(Uri.parse('${ApiConfig.baseUrl}$path'), headers: await _headers())
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('GET $path failed: ${response.statusCode}');
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<dynamic> _send(
    String method,
    String path,
    Map<String, dynamic> body,
  ) async {
    final request = http.Request(method, Uri.parse('${ApiConfig.baseUrl}$path'))
      ..headers.addAll(await _headers())
      ..body = jsonEncode(body);
    final response = await http.Response.fromStream(
      await request.send().timeout(const Duration(seconds: 20)),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final data = response.body.isEmpty ? null : jsonDecode(response.body);
      throw Exception(
        data is Map ? data['error'] ?? 'Request failed' : 'Request failed',
      );
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  @override
  Future<TeacherProfile> fetchProfile() async {
    final data = await _get('/api/teacher/me') as Map<String, dynamic>;
    return TeacherProfile(
      name: data['name'] as String,
      email: data['email'] as String,
      phone: data['phone'] as String? ?? '',
      photoUrl: data['photo_url'] as String?,
    );
  }

  @override
  Future<TeacherProfile> updateProfile({
    required String email,
    required String phone,
    String currentPassword = '',
    String newPassword = '',
    String confirmPassword = '',
  }) async {
    final data = await _send('PUT', '/api/teacher/me', {
      'email': email,
      'phone': phone,
      'current_password': currentPassword,
      'new_password': newPassword,
      'confirm_password': confirmPassword,
    }) as Map<String, dynamic>;
    return TeacherProfile(
      name: data['name'] as String,
      email: data['email'] as String,
      phone: data['phone'] as String? ?? '',
      photoUrl: data['photo_url'] as String?,
    );
  }

  @override
  Future<String> uploadPhoto(List<int> bytes) async {
    final data = await _send('POST', '/api/teacher/me/photo', {
      'data': base64Encode(bytes),
    }) as Map<String, dynamic>;
    return data['photo_url'] as String;
  }

  @override
  Future<TeacherDashboard> fetchDashboard() async => TeacherDashboard.fromJson(
    await _get('/api/teacher/dashboard') as Map<String, dynamic>,
  );

  @override
  Future<List<TeacherExam>> fetchExams() async => [
    for (final exam in await _get('/api/teacher/exams') as List)
      TeacherExam.fromJson(exam as Map<String, dynamic>),
  ];

  @override
  Future<List<StudentRecord>> fetchStudents() async => [
    for (final s in await _get('/api/teacher/students') as List)
      StudentRecord.fromJson(s as Map<String, dynamic>),
  ];

  @override
  Future<StudentDetail> fetchStudentDetail(String studentId) async =>
      StudentDetail.fromJson(
        await _get('/api/teacher/students/$studentId') as Map<String, dynamic>,
      );

  @override
  Future<void> createQuestion(
    String examId,
    Map<String, dynamic> payload,
  ) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/teacher/exams/$examId/questions'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Server error ${response.statusCode}');
    }
  }
}
