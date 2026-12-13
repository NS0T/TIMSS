import 'dart:convert';

import 'package:http/http.dart' as http;

import 'teacher_models.dart';

abstract class TeacherRepository {
  Future<TeacherDashboard> fetchDashboard();
  Future<List<StudentRecord>> fetchStudents();
  Future<void> createQuestion(String examId, Map<String, dynamic> payload);
}

class ApiTeacherRepository implements TeacherRepository {
  const ApiTeacherRepository({this.token});

  // flutter run --dart-define=API_URL=http://10.0.2.2:8080
  static const baseUrl = String.fromEnvironment('API_URL');

  final String? token;

  Future<dynamic> _get(String path) async {
    if (baseUrl.isEmpty) throw Exception('API_URL is not set');
    final response = await http
        .get(
          Uri.parse('$baseUrl$path'),
          headers: {if (token != null) 'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Server error ${response.statusCode}');
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<void> _post(String path, Map<String, dynamic> body) async {
    if (baseUrl.isEmpty) throw Exception('API_URL is not set');
    final response = await http
        .post(
          Uri.parse('$baseUrl$path'),
          headers: {
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Server error ${response.statusCode}');
    }
  }

  @override
  Future<TeacherDashboard> fetchDashboard() async => TeacherDashboard.fromJson(
    await _get('/api/teacher/dashboard') as Map<String, dynamic>,
  );

  @override
  Future<List<StudentRecord>> fetchStudents() async => [
    for (final s in await _get('/api/teacher/students') as List)
      StudentRecord.fromJson(s as Map<String, dynamic>),
  ];

  @override
  Future<void> createQuestion(String examId, Map<String, dynamic> payload) =>
      _post('/api/teacher/exams/$examId/questions', payload);
}
