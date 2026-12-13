import 'package:material_ui/material_ui.dart';

import '../../core/network/api_config.dart';
import '../../core/localization/app_locale.dart';
import '../shared/timss_header.dart';
import 'teacher_async_view.dart';
import 'teacher_models.dart';
import 'teacher_repository.dart';

class TeacherStudentsPage extends StatelessWidget {
  const TeacherStudentsPage({super.key, required this.repository});

  final TeacherRepository repository;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TimssHeader(),
    body: SafeArea(
      top: false,
      child: AsyncView<List<StudentRecord>>(
        load: repository.fetchStudents,
        builder: (context, students) => [
          Text(context.tr('allStudents'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          if (students.isEmpty) const Center(child: Text('No students yet')),
          for (final student in students) StudentTile(student),
        ],
      ),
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
        backgroundImage: photo == null ? null : NetworkImage(_absolutePhotoUrl(photo)),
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

String _absolutePhotoUrl(String photoUrl) => photoUrl.startsWith('http')
    ? photoUrl
    : '${ApiConfig.baseUrl}$photoUrl';
