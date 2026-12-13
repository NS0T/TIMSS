class StudentProfile {
  const StudentProfile({
    required this.fullName,
    required this.school,
    required this.section,
    required this.grade,
    this.photoUrl,
  });

  final String fullName;
  final String school;
  final String section;
  final int grade;
  final String? photoUrl;

  Map<String, Object?> toJson() => {
    'fullName': fullName,
    'school': school,
    'section': section,
    'grade': grade,
    'photoUrl': photoUrl,
  };

  factory StudentProfile.fromJson(Map<String, dynamic> json) => StudentProfile(
    fullName: json['fullName'] as String,
    school: json['school'] as String,
    section: json['section'] as String,
    grade: (json['grade'] as num?)?.toInt() ?? 8,
    photoUrl: json['photoUrl'] as String?,
  );
}
