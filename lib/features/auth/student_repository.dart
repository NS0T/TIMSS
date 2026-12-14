import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/network/api_config.dart';
import '../../domain/exam_history_models.dart';
import '../../domain/exam_review_models.dart';
import '../../domain/student_dashboard_models.dart' as dashboard_models;
import 'auth_repository.dart';
import 'student_profile.dart';

class StudentRepository {
  const StudentRepository();
  Future<Map<String, dynamic>> _request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final token = await AuthRepository().accessToken();
    final response = method == 'GET'
        ? await http
              .get(
                Uri.parse('${ApiConfig.baseUrl}$path'),
                headers: {'Authorization': 'Bearer $token'},
              )
              .timeout(const Duration(seconds: 15))
        : await http
              .put(
                Uri.parse('${ApiConfig.baseUrl}$path'),
                headers: {
                  'Authorization': 'Bearer $token',
                  'Content-Type': 'application/json',
                },
                body: jsonEncode(body),
              )
              .timeout(const Duration(seconds: 15));
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data['error'] ?? 'Request failed');
    }
    return data;
  }

  Future<StudentProfile> updateProfile(StudentProfile profile) async {
    final data = await _request('PUT', '/api/students/me', {
      'full_name': profile.fullName,
      'school': profile.school,
      'section': profile.section,
      'grade': profile.grade,
    });
    return StudentProfile(
      fullName: data['full_name'],
      school: data['school'],
      section: data['section'],
      grade: data['grade'],
      photoUrl: data['photo_url'],
    );
  }

  Future<StudentProfile> fetchProfile() async {
    final data = await _request('GET', '/api/students/me');
    return StudentProfile(
      fullName: data['full_name'],
      school: data['school'],
      section: data['section'],
      grade: (data['grade'] as num).toInt(),
      photoUrl: data['photo_url'],
    );
  }

  Future<dashboard_models.StudentDashboardData> dashboard() async {
    final data = await _request('GET', '/api/students/me/dashboard');
    final p = data['profile'] as Map<String, dynamic>;
    final fullExam = data['latest_full_exam'] as Map<String, dynamic>?;
    return dashboard_models.StudentDashboardData(
      profile: dashboard_models.StudentProfile(
        name: p['name'],
        gradeLabel: p['grade_label'],
        section: p['section'],
        totalAverage: (p['total_average'] as num?)?.toDouble(),
      ),
      latestTopicScores: [
        for (final x in data['latest_topic_scores'] as List)
          if (x['score'] is num && x['maximum_score'] is num)
            dashboard_models.LatestTopicScore(
              topicId: x['topic_id'],
              score: x['score'] as num,
              maximumScore: x['maximum_score'] as num,
              completedAt: DateTime.parse(x['completed_at']),
            ),
      ],
      latestFullExam:
          fullExam == null ||
              fullExam['score'] is! num ||
              fullExam['maximum_score'] is! num
          ? null
          : dashboard_models.FullExamResult(
              attemptId: '${fullExam['attempt_id']}',
              title: '${fullExam['title']}',
              score: fullExam['score'] as num,
              maximumScore: fullExam['maximum_score'] as num,
              completedAt: DateTime.parse(fullExam['completed_at']),
              topics: [
                for (final topic in (fullExam['topics'] as List? ?? const []))
                  if (topic is Map<String, dynamic> &&
                      topic['correct'] is num &&
                      topic['total'] is num)
                    dashboard_models.FullExamTopicResult(
                      subject: '${topic['subject']}',
                      topic: '${topic['topic']}',
                      correct: (topic['correct'] as num).toInt(),
                      total: (topic['total'] as num).toInt(),
                    ),
              ],
            ),
    );
  }

  Future<ExamHistoryData> history() async {
    final data = await _request('GET', '/api/students/me/history');
    return ExamHistoryData(
      totalExamsTaken: (data['total_exams_taken'] as num?)?.toInt() ?? 0,
      averageScore: data['average_score'] as num?,
      attempts: [
        for (final x in data['attempts'] as List)
          if (x['score'] is num && x['maximum_score'] is num)
            ExamHistoryEntry(
              attemptId: '${x['attempt_id']}',
              examTitle: x['exam_title'],
              gradeLabel: x['grade_label'],
              completedAt: DateTime.parse(x['completed_at']),
              score: x['score'] as num,
              maximumScore: x['maximum_score'] as num,
            ),
      ],
    );
  }

  Future<ExamReview> review(String attemptId) async {
    final data = await _request(
      'GET',
      '/api/student/attempts/$attemptId/review',
    );
    return ExamReview.fromJson(data);
  }
}
