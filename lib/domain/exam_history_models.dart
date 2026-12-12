/// Backend-provided history for the authenticated student.
/// Every submitted attempt is represented separately, including retakes.
class ExamHistoryData {
  const ExamHistoryData({
    required this.totalExamsTaken,
    required this.averageScore,
    required this.attempts,
  });

  final int totalExamsTaken;
  final num? averageScore;
  final List<ExamHistoryEntry> attempts;
}

class ExamHistoryEntry {
  const ExamHistoryEntry({
    required this.attemptId,
    required this.examTitle,
    required this.gradeLabel,
    required this.completedAt,
    required this.score,
    required this.maximumScore,
  });

  final String attemptId;
  final String examTitle;
  final String gradeLabel;
  final DateTime completedAt;
  final num score;
  final num maximumScore;
}
