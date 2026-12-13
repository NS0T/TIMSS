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
