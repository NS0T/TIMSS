class StudentDashboardData {
  const StudentDashboardData({
    required this.profile,
    required this.latestTopicScores,
  });

  final StudentProfile profile;
  final List<LatestTopicScore> latestTopicScores;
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
