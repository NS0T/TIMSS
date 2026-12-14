class StudentDashboardData {
  const StudentDashboardData({
    required this.profile,
    required this.latestTopicScores,
    this.latestFullExam,
  });

  final StudentProfile profile;
  final List<LatestTopicScore> latestTopicScores;

  /// Latest attempt of the Grade 8 comprehensive exam, when the student has
  /// completed one. It is shown as a separate card on the dashboard.
  final FullExamResult? latestFullExam;
}

class StudentProfile {
  const StudentProfile({
    required this.name,
    required this.gradeLabel,
    required this.section,
    this.totalAverage,
  });

  final String name;
  final String gradeLabel;
  final String section;
  final double? totalAverage;
}

class LatestTopicScore {
  const LatestTopicScore({
    required this.topicId,
    required this.score,
    required this.maximumScore,
    required this.completedAt,
  });

  final String topicId;
  final num score;
  final num maximumScore;
  final DateTime completedAt;
}

class FullExamResult {
  const FullExamResult({
    required this.attemptId,
    required this.title,
    required this.score,
    required this.maximumScore,
    required this.completedAt,
    required this.topics,
  });

  final String attemptId;
  final String title;
  final num score;
  final num maximumScore;
  final DateTime completedAt;
  final List<FullExamTopicResult> topics;

  double get percentage => maximumScore == 0 ? 0 : score / maximumScore * 100;
}

class FullExamTopicResult {
  const FullExamTopicResult({
    required this.subject,
    required this.topic,
    required this.correct,
    required this.total,
  });

  final String subject;
  final String topic;
  final int correct;
  final int total;
}
