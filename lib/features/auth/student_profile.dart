class StudentProfile {
  const StudentProfile({
    required this.fullName,
    required this.school,
    required this.section,
  });

  final String fullName;
  final String school;
  final String section;

  Map<String, Object> toJson() => {
    'fullName': fullName,
    'school': school,
    'section': section,
  };

  factory StudentProfile.fromJson(Map<String, dynamic> json) => StudentProfile(
    fullName: json['fullName'] as String,
    school: json['school'] as String,
    section: json['section'] as String,
  );
}
