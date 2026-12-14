import 'package:material_ui/material_ui.dart';

import '../../core/network/api_config.dart';
import '../../core/localization/app_locale.dart';
import '../shared/timss_header.dart';
import 'teacher_async_view.dart';
import 'teacher_models.dart';
import 'teacher_repository.dart';
import 'teacher_student_detail_page.dart';

class TeacherStudentsPage extends StatefulWidget {
  const TeacherStudentsPage({super.key, required this.repository});

  final TeacherRepository repository;

  @override
  State<TeacherStudentsPage> createState() => _TeacherStudentsPageState();
}

class _TeacherStudentsPageState extends State<TeacherStudentsPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matches(StudentRecord student) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return true;
    return student.name.toLowerCase().contains(query) ||
        student.section.toLowerCase().contains(query) ||
        '${student.grade}'.contains(query);
  }

  void _openDetail(StudentRecord student) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TeacherStudentDetailPage(
          repository: widget.repository,
          studentId: student.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TimssHeader(),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                labelText: 'Search students',
                hintText: 'Name, grade, or section',
                prefixIcon: Icon(Icons.search_rounded),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: AsyncView<List<StudentRecord>>(
              load: widget.repository.fetchStudents,
              builder: (context, students) {
                final filtered = students.where(_matches).toList();
                return [
                  Text(
                    context.tr('allStudents'),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (students.isEmpty)
                    const Center(child: Text('No students yet'))
                  else if (filtered.isEmpty)
                    const Center(child: Text('No students match your search'))
                  else
                    for (final student in filtered)
                      StudentTile(student, onTap: () => _openDetail(student)),
                ];
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class StudentTile extends StatelessWidget {
  const StudentTile(this.student, {super.key, this.onTap});

  final StudentRecord student;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final photo = student.photoUrl;
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundImage: photo == null
            ? null
            : NetworkImage(_absolutePhotoUrl(photo)),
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

String _absolutePhotoUrl(String photoUrl) =>
    photoUrl.startsWith('http') ? photoUrl : '${ApiConfig.baseUrl}$photoUrl';
