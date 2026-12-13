import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_locale.dart';
import '../shared/timss_header.dart';
import 'add_question_page.dart';
import 'teacher_repository.dart';

class TeacherExamPage extends StatelessWidget {
  const TeacherExamPage({
    super.key,
    required this.repository,
    required this.examId,
    required this.onCreateQuestion,
  });

  final TeacherRepository repository;
  final String? examId;
  final Future<void> Function(String examId, Map<String, dynamic> payload)?
  onCreateQuestion;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TimssHeader(),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              context.tr('examQuestions'),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose an exam from the backend before adding a question.',
              style: TextStyle(color: Color(0xFF68738A)),
            ),
            const SizedBox(height: 24),
            _ExamSelector(
              repository: repository,
              initialExamId: examId,
              onCreateQuestion: onCreateQuestion,
            ),
          ],
        ),
      ),
    );
  }
}

class _ExamSelector extends StatefulWidget {
  const _ExamSelector({
    required this.repository,
    required this.initialExamId,
    required this.onCreateQuestion,
  });

  final TeacherRepository repository;
  final String? initialExamId;
  final Future<void> Function(String examId, Map<String, dynamic> payload)?
  onCreateQuestion;

  @override
  State<_ExamSelector> createState() => _ExamSelectorState();
}

class _ExamSelectorState extends State<_ExamSelector> {
  late Future<List<TeacherExam>> _exams = widget.repository.fetchExams();
  String? _selectedExamId;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<TeacherExam>>(
    future: _exams,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return _BackendExamRequiredPanel(
          message: snapshot.error.toString().replaceFirst('Exception: ', ''),
          onRetry: () {
            setState(() {
              _exams = widget.repository.fetchExams();
            });
          },
        );
      }
      final exams = snapshot.data!;
      if (exams.isEmpty) {
        return const _BackendExamRequiredPanel(
          message: 'No exams are available in the backend.',
        );
      }
      final selectedId = _selectedExamId ?? widget.initialExamId;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: exams.any((exam) => exam.id == selectedId)
                ? selectedId
                : null,
            decoration: const InputDecoration(
              labelText: 'Exam',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final exam in exams)
                DropdownMenuItem(
                  value: exam.id,
                  child: _ExamLabel(exam: exam),
                ),
            ],
            selectedItemBuilder: (context) => [
              for (final exam in exams) _ExamLabel(exam: exam),
            ],
            onChanged: (value) => setState(() => _selectedExamId = value),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: selectedId == null || widget.onCreateQuestion == null
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<bool>(
                      builder: (_) => AddQuestionPage(
                        onSubmit: (payload) =>
                            widget.onCreateQuestion!(selectedId, payload),
                      ),
                    ),
                  ),
            icon: const Icon(Icons.add),
            label: const Text('Add question'),
          ),
        ],
      );
    },
  );
}

class _ExamLabel extends StatelessWidget {
  const _ExamLabel({required this.exam});

  final TeacherExam exam;

  @override
  Widget build(BuildContext context) {
    final gradeLabel = switch (exam.grade) {
      4 => context.tr('grade4'),
      8 => context.tr('grade8'),
      _ => 'Grade ${exam.grade}',
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 230),
      child: Text(
        '${localizedExamTitle(context, exam.title)} ($gradeLabel)',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _BackendExamRequiredPanel extends StatelessWidget {
  const _BackendExamRequiredPanel({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFFEFF3FB),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFC6D2EA)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.cloud_outlined, color: Color(0xFF27448F)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message),
              if (onRetry != null)
                TextButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      ],
    ),
  );
}
