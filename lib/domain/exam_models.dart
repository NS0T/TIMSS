/// Frontend entities mirror the planned backend contract. They intentionally
/// contain no question content, attempts, or calculated results.
enum SubjectArea { science, mathematics }

enum ExamKind { topic, fullGrade }

class Grade {
  const Grade({required this.id, required this.label, required this.number});

  final String id;
  final String label;
  final int number;
}

class Subject {
  const Subject({required this.id, required this.name, required this.area});

  final String id;
  final String name;
  final SubjectArea area;
}

class Topic {
  const Topic({required this.id, required this.name, required this.subjectId});

  final String id;
  final String name;
  final String subjectId;
}

class ExamDefinition {
  const ExamDefinition({
    required this.id,
    required this.title,
    required this.grade,
    required this.kind,
    this.subject,
    this.topic,
  });

  final String id;
  final String title;
  final Grade grade;
  final ExamKind kind;
  final Subject? subject;
  final Topic? topic;
}

const gradeEight = Grade(id: 'grade-8', label: '8th Grade', number: 8);
const science = Subject(
  id: 'science',
  name: 'Science',
  area: SubjectArea.science,
);
const mathematics = Subject(
  id: 'mathematics',
  name: 'Mathematics',
  area: SubjectArea.mathematics,
);
