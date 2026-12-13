import 'package:flutter/material.dart';

import 'add_question_page.dart';

class TeacherExamPage extends StatelessWidget {
  const TeacherExamPage({
    super.key,
    required this.examId,
    required this.onCreateQuestion,
  });

  final String? examId;
  final Future<void> Function(String examId, Map<String, dynamic> payload)?
  onCreateQuestion;

  @override
  Widget build(BuildContext context) {
    final canCreate =
        examId != null && examId!.isNotEmpty && onCreateQuestion != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Exam')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Exam questions',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            canCreate
                ? 'Choose a question type before sending the question to the backend.'
                : 'Select an exam from backend data before adding questions. No local exam or question data is used.',
            style: const TextStyle(color: Color(0xFF68738A)),
          ),
          const SizedBox(height: 24),
          if (canCreate)
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<bool>(
                  builder: (_) => AddQuestionPage(
                    onSubmit: (payload) => onCreateQuestion!(examId!, payload),
                  ),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add question'),
            )
          else
            const _BackendExamRequiredPanel(),
        ],
      ),
    );
  }
}

class _BackendExamRequiredPanel extends StatelessWidget {
  const _BackendExamRequiredPanel();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFFEFF3FB),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFC6D2EA)),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.cloud_outlined, color: Color(0xFF27448F)),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            'The exam id and create-question request must come from the repository/API.',
          ),
        ),
      ],
    ),
  );
}
