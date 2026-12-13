import 'package:flutter/material.dart';

import 'teacher_dashboard_page.dart';
import 'teacher_exam_page.dart';
import 'teacher_repository.dart';

class TeacherAppShell extends StatefulWidget {
  const TeacherAppShell({
    super.key,
    this.repository = const ApiTeacherRepository(),
    this.examId,
    this.onCreateQuestion,
  });

  final TeacherRepository repository;
  final String? examId;
  final Future<void> Function(String examId, Map<String, dynamic> payload)?
  onCreateQuestion;

  @override
  State<TeacherAppShell> createState() => _TeacherAppShellState();
}

class _TeacherAppShellState extends State<TeacherAppShell> {
  int _index = 0;

  static const _icons = [
    (Icons.dashboard_outlined, 'Home'),
    (Icons.question_mark, 'Exam'),
    (Icons.settings_outlined, 'Account'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _index,
      children: [
        TeacherDashboardPage(repository: widget.repository),
        TeacherExamPage(
          examId: widget.examId,
          onCreateQuestion:
              widget.onCreateQuestion ?? widget.repository.createQuestion,
        ),
        const Center(child: Text('Account')), 
      ],
    ),
    bottomNavigationBar: SafeArea(
      minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF293153),
          borderRadius: BorderRadius.circular(32),
        ),
        child: Row(
          children: [
            const CircleAvatar(radius: 16, child: Icon(Icons.person, size: 20)),
            const SizedBox(width: 8),
            const Text('Teacher', style: TextStyle(color: Colors.white)),
            const Spacer(),
            for (var i = 0; i < _icons.length; i++)
              IconButton(
                tooltip: _icons[i].$2,
                onPressed: () => setState(() => _index = i),
                icon: Icon(_icons[i].$1, color: Colors.white),
                style: IconButton.styleFrom(
                  backgroundColor: _index == i ? const Color(0xFF4A5899) : null,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
