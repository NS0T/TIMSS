class StudentRecord {
  const StudentRecord({
    required this.id,
    required this.name,
    required this.grade,
    required this.section,
    this.score,
    this.photoUrl,
  });

  final String id;
  final String name;
  final int grade;
  final String section;
  final double? score; // null = ما قدّم امتحان
  final String? photoUrl;

  factory StudentRecord.fromJson(Map<String, dynamic> json) => StudentRecord(
    id: '${json['id']}',
    name: json['name'] as String,
    grade: json['grade'] as int,
    section: json['section'] as String,
    score: (json['score'] as num?)?.toDouble(),
    photoUrl: json['photo_url'] as String?,
  );
}

/// One submitted attempt in a student's detail view.
class StudentAttemptRecord {
  const StudentAttemptRecord({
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

  double get percentage => maximumScore == 0 ? 0 : score / maximumScore * 100;

  factory StudentAttemptRecord.fromJson(Map<String, dynamic> json) =>
      StudentAttemptRecord(
        attemptId: '${json['attempt_id']}',
        examTitle: json['exam_title'] as String,
        gradeLabel: json['grade_label'] as String? ?? '',
        completedAt: DateTime.parse(json['completed_at'] as String),
        score: json['score'] as num,
        maximumScore: json['maximum_score'] as num,
      );
}

/// Full detail of one student: profile plus every submitted attempt.
class StudentDetail {
  const StudentDetail({
    required this.id,
    required this.name,
    required this.grade,
    required this.section,
    required this.school,
    required this.totalExamsTaken,
    required this.attempts,
    this.score,
    this.photoUrl,
  });

  final String id;
  final String name;
  final int grade;
  final String section;
  final String school;
  final double? score;
  final String? photoUrl;
  final int totalExamsTaken;
  final List<StudentAttemptRecord> attempts;

  factory StudentDetail.fromJson(Map<String, dynamic> json) => StudentDetail(
    id: '${json['id']}',
    name: json['name'] as String,
    grade: (json['grade'] as num).toInt(),
    section: json['section'] as String? ?? '',
    school: json['school'] as String? ?? '',
    score: (json['score'] as num?)?.toDouble(),
    photoUrl: json['photo_url'] as String?,
    totalExamsTaken: (json['total_exams_taken'] as num?)?.toInt() ?? 0,
    attempts: [
      for (final a in json['attempts'] as List? ?? const [])
        StudentAttemptRecord.fromJson(a as Map<String, dynamic>),
    ],
  );
}

class SubjectAverage {
  const SubjectAverage(this.name, this.average);

  final String name;
  final double average;

  factory SubjectAverage.fromJson(Map<String, dynamic> json) => SubjectAverage(
    json['name'] as String,
    (json['average'] as num).toDouble(),
  );
}

class TeacherDashboard {
  const TeacherDashboard({
    required this.totalStudents,
    required this.grade4Count,
    required this.grade8Count,
    required this.topStudents,
    this.averageScore,
    this.weakestSubject,
    this.strongestSubject,
  });

  final int totalStudents;
  final int grade4Count;
  final int grade8Count;
  final List<StudentRecord> topStudents;
  final double? averageScore;
  final SubjectAverage? weakestSubject;
  final SubjectAverage? strongestSubject;

  factory TeacherDashboard.fromJson(Map<String, dynamic> json) {
    SubjectAverage? subject(String key) => json[key] == null
        ? null
        : SubjectAverage.fromJson(json[key] as Map<String, dynamic>);

    return TeacherDashboard(
      totalStudents: json['total_students'] as int,
      grade4Count: json['grade4_count'] as int,
      grade8Count: json['grade8_count'] as int,
      topStudents: [
        for (final s in json['top_students'] as List? ?? [])
          StudentRecord.fromJson(s as Map<String, dynamic>),
      ],
      averageScore: (json['average_score'] as num?)?.toDouble(),
      weakestSubject: subject('weakest_subject'),
      strongestSubject: subject('strongest_subject'),
    );
  }
}
