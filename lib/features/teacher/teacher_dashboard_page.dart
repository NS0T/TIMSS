import 'package:material_ui/material_ui.dart';

import '../shared/timss_header.dart';
import 'teacher_async_view.dart';
import 'teacher_models.dart';
import 'teacher_repository.dart';
import 'teacher_students_page.dart';

const _blue = Color(0xFF05019B);

class TeacherDashboardPage extends StatelessWidget {
  const TeacherDashboardPage({super.key, required this.repository});

  final TeacherRepository repository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TimssHeader(),
      body: SafeArea(
        top: false,
        child: AsyncView<TeacherDashboard>(
          load: repository.fetchDashboard,
          builder: (context, data) => [
            Text(
              'Teacher’s Dashboard',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 18),
            _row(
              _StatCard('Total students', '${data.totalStudents}'),
              _StatCard('Average score', _percent(data.averageScore)),
            ),
            const SizedBox(height: 10),
            _row(
              _StatCard('8th graders', '${data.grade8Count}'),
              _StatCard('4th graders', '${data.grade4Count}'),
            ),
            const SizedBox(height: 10),
            _StatCard(
              'Best student',
              data.topStudents.isEmpty
                  ? '—'
                  : '${data.topStudents.first.name} (${_percent(data.topStudents.first.score)})',
              color: const Color(0xFFA5B4F3),
              textColor: Colors.black,
            ),
            const SizedBox(height: 18),
            const Text(
              'Students performance list:',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            if (data.topStudents.isEmpty) const Text('No results yet'),
            for (final student in data.topStudents.take(3))
              StudentTile(student),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TeacherStudentsPage(repository: repository),
                  ),
                ),
                child: const Text('View full list'),
              ),
            ),
            const SizedBox(height: 12),
            _StatCard('Weakest subject', _subject(data.weakestSubject)),
            const SizedBox(height: 10),
            _StatCard('Strongest subject', _subject(data.strongestSubject)),
          ],
        ),
      ),
    );
  }

  String _percent(double? v) => v == null ? '—' : '${v.toStringAsFixed(1)}%';

  String _subject(SubjectAverage? s) =>
      s == null ? '—' : '${s.name}: ${_percent(s.average)}';

  Widget _row(Widget a, Widget b) => Row(
    children: [
      Expanded(child: a),
      const SizedBox(width: 10),
      Expanded(child: b),
    ],
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard(
    this.label,
    this.value, {
    this.color = _blue,
    this.textColor = Colors.white,
  });

  final String label;
  final String value;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label:', style: TextStyle(color: textColor)),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: textColor,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
