import 'package:flutter/material.dart';

import 'teacher_async_view.dart';
import 'teacher_models.dart';
import 'teacher_repository.dart';

class TeacherStudentsPage extends StatelessWidget {
  const TeacherStudentsPage({super.key, required this.repository});

  final TeacherRepository repository;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('All students')),
    body: AsyncView<List<StudentRecord>>(
      load: repository.fetchStudents,
      builder: (context, students) => [
        if (students.isEmpty) const Center(child: Text('No students yet')),
        for (final student in students) StudentTile(student),
      ],
    ),
  );
}

class StudentTile extends StatelessWidget {
  const StudentTile(this.student, {super.key});

  final StudentRecord student;

  @override
  Widget build(BuildContext context) {
    final photo = student.photoUrl;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundImage: photo == null ? null : NetworkImage(photo),
        child: photo == null ? const Icon(Icons.person_outline) : null,
      ),
      title: Text(student.name),
      subtitle: Text('Grade ${student.grade} • شعبة ${student.section}'),
      trailing: Text(
        student.score == null ? '—' : '${student.score!.toStringAsFixed(1)}%',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    );
  }
}
