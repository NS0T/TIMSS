import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/exam_history_models.dart';
import '../../domain/exam_models.dart';
import '../../domain/exam_review_models.dart';
import '../../domain/student_dashboard_models.dart';
import '../exam/exam_page.dart' show ExamResult;

/// Stores finished guest attempts on the device. Nothing is sent to the
/// backend, so the dashboard and history tabs can still show guest scores after
/// the exam page is closed.
class GuestResultsStore {
  const GuestResultsStore();

  static const _key = 'guest_attempts_v1';
  static const _gradeLabel = 'Grade 8';

  Future<List<_GuestAttempt>> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return [
        for (final item in decoded)
          if (item is Map<String, dynamic>) _GuestAttempt.fromJson(item),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<void> _save(List<_GuestAttempt> attempts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(attempts.map((attempt) => attempt.toJson()).toList()),
    );
  }

  Future<void> addExam(ExamDefinition exam, ExamResult result) async {
    final attempts = await _load();
    final isFull = exam.id == 'grade-8-full' || exam.kind == ExamKind.fullGrade;
    attempts.add(
      _GuestAttempt(
        id: 'guest-${DateTime.now().microsecondsSinceEpoch}',
        examKey: exam.id,
        title: exam.title,
        isFull: isFull,
        topicId: isFull ? null : exam.id.replaceFirst(RegExp(r'-exam$'), ''),
        completedAt: DateTime.now(),
        score: result.score,
        total: result.total,
        topics: result.topics,
        review: result.review?.withTitle(exam.title),
      ),
    );
    await _save(attempts);
  }

  /// Loads the locally saved review for a guest attempt.
  Future<ExamReview?> review(String attemptId) async {
    final attempts = await _load();
    for (final attempt in attempts) {
      if (attempt.id == attemptId) return attempt.review;
    }
    return null;
  }

  Future<StudentDashboardData> dashboard() async {
    final attempts = await _load();
    final topicLatest = <String, _GuestAttempt>{};
    _GuestAttempt? latestFull;
    for (final attempt in attempts) {
      if (attempt.isFull) {
        if (latestFull == null ||
            attempt.completedAt.isAfter(latestFull.completedAt)) {
          latestFull = attempt;
        }
      } else if (attempt.topicId != null) {
        final previous = topicLatest[attempt.topicId];
        if (previous == null ||
            attempt.completedAt.isAfter(previous.completedAt)) {
          topicLatest[attempt.topicId!] = attempt;
        }
      }
    }

    return StudentDashboardData(
      profile: StudentProfile(
        name: 'Guest',
        gradeLabel: _gradeLabel,
        section: '-',
        totalAverage: _averagePercentage(attempts),
      ),
      latestTopicScores: [
        for (final attempt in topicLatest.values)
          LatestTopicScore(
            topicId: attempt.topicId!,
            score: attempt.score,
            maximumScore: attempt.total,
            completedAt: attempt.completedAt,
          ),
      ],
      latestFullExam: latestFull == null
          ? null
          : FullExamResult(
              attemptId: latestFull.id,
              title: latestFull.title,
              score: latestFull.score,
              maximumScore: latestFull.total,
              completedAt: latestFull.completedAt,
              topics: latestFull.topics,
            ),
    );
  }

  Future<ExamHistoryData> history() async {
    final attempts = await _load();
    return ExamHistoryData(
      totalExamsTaken: attempts.length,
      averageScore: _averagePercentage(attempts),
      attempts: [
        for (final attempt in attempts)
          ExamHistoryEntry(
            attemptId: attempt.id,
            examTitle: attempt.title,
            gradeLabel: _gradeLabel,
            completedAt: attempt.completedAt,
            score: attempt.score,
            maximumScore: attempt.total,
          ),
      ],
    );
  }

  Future<void> clear() async {
    await (await SharedPreferences.getInstance()).remove(_key);
  }

  double? _averagePercentage(List<_GuestAttempt> attempts) {
    if (attempts.isEmpty) return null;
    var total = 0.0;
    for (final attempt in attempts) {
      if (attempt.total > 0) {
        total += attempt.score / attempt.total * 100;
      }
    }
    return double.parse((total / attempts.length).toStringAsFixed(1));
  }
}

class _GuestAttempt {
  const _GuestAttempt({
    required this.id,
    required this.examKey,
    required this.title,
    required this.isFull,
    required this.topicId,
    required this.completedAt,
    required this.score,
    required this.total,
    required this.topics,
    required this.review,
  });

  final String id;
  final String examKey;
  final String title;
  final bool isFull;
  final String? topicId;
  final DateTime completedAt;
  final num score;
  final num total;
  final List<FullExamTopicResult> topics;
  final ExamReview? review;

  Map<String, Object?> toJson() => {
    'id': id,
    'examKey': examKey,
    'title': title,
    'isFull': isFull,
    'topicId': topicId,
    'completedAt': completedAt.toIso8601String(),
    'score': score,
    'total': total,
    'topics': [
      for (final topic in topics)
        {
          'subject': topic.subject,
          'topic': topic.topic,
          'correct': topic.correct,
          'total': topic.total,
        },
    ],
    'review': review?.toJson(),
  };

  factory _GuestAttempt.fromJson(Map<String, dynamic> json) => _GuestAttempt(
    id: '${json['id'] ?? ''}',
    examKey: '${json['examKey'] ?? ''}',
    title: '${json['title'] ?? ''}',
    isFull: json['isFull'] == true,
    topicId: json['topicId'] is String ? json['topicId'] as String : null,
    completedAt:
        DateTime.tryParse('${json['completedAt'] ?? ''}') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    score: json['score'] is num ? json['score'] as num : 0,
    total: json['total'] is num ? json['total'] as num : 0,
    topics: [
      for (final raw in (json['topics'] as List? ?? const []))
        if (raw is Map<String, dynamic> &&
            raw['subject'] != null &&
            raw['topic'] != null &&
            raw['correct'] is num &&
            raw['total'] is num)
          FullExamTopicResult(
            subject: '${raw['subject']}',
            topic: '${raw['topic']}',
            correct: (raw['correct'] as num).toInt(),
            total: (raw['total'] as num).toInt(),
          ),
    ],
    review: json['review'] is Map<String, dynamic>
        ? ExamReview.fromJson(json['review'] as Map<String, dynamic>)
        : null,
  );
}
