import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_locale.dart';
import '../shared/timss_header.dart';
import 'teacher_async_view.dart';
import 'teacher_models.dart';
import 'teacher_repository.dart';

/// Supervisor view of one student's saved results: profile summary plus
/// every submitted attempt, newest first.
class TeacherStudentDetailPage extends StatelessWidget {
  const TeacherStudentDetailPage({
    super.key,
    required this.repository,
    required this.studentId,
  });

  final TeacherRepository repository;
  final String studentId;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TimssHeader(),
    body: SafeArea(
      top: false,
      child: AsyncView<StudentDetail>(
        load: () => repository.fetchStudentDetail(studentId),
        builder: (context, detail) => [
          Text(
            detail.name,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            [
              'Grade ${detail.grade}',
              if (detail.section.isNotEmpty) 'شعبة ${detail.section}',
              if (detail.school.isNotEmpty) detail.school,
            ].join(' • '),
            style: const TextStyle(color: Color(0xFF68738A)),
          ),
          const SizedBox(height: 6),
          Text(
            detail.score == null
                ? 'No exams taken yet'
                : 'Average: ${detail.score!.toStringAsFixed(1)}% • '
                      '${detail.totalExamsTaken} exams taken',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 18),
          if (detail.attempts.isEmpty)
            const Center(child: Text('No exams taken yet'))
          else
            for (final attempt in detail.attempts)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(localizedExamTitle(context, attempt.examTitle)),
                subtitle: Text(
                  '${attempt.gradeLabel} • ${_formatDate(attempt.completedAt)}',
                ),
                trailing: Text(
                  '${_formatNumber(attempt.score)} / '
                  '${_formatNumber(attempt.maximumScore)} '
                  '(${attempt.percentage.toStringAsFixed(0)}%)',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
        ],
      ),
    ),
  );
}

String _formatDate(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${date.year}-${two(date.month)}-${two(date.day)}';
}

String _formatNumber(num value) =>
    value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
