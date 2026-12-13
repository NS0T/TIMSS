import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../domain/exam_question_models.dart';
import 'question_renderer.dart';

abstract interface class ExamRepository {
  Future<ExamData> getExam(String examId);
  Future<void> submitExam(String examId, List<Answer> answers);
}

class ApiExamRepository implements ExamRepository {
  const ApiExamRepository({this.token});

  static const baseUrl = String.fromEnvironment('API_URL');
  final String? token;

  Future<dynamic> _request(String method, String path, [Object? body]) async {
    if (baseUrl.isEmpty) throw Exception('API_URL is not set');
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final uri = Uri.parse('$baseUrl$path');
    final response = method == 'GET'
        ? await http.get(uri, headers: headers)
        : await http.post(uri, headers: headers, body: jsonEncode(body));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Server error ${response.statusCode}');
    }
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  @override
  Future<ExamData> getExam(String examId) async => ExamData.fromJson(
    await _request('GET', '/api/exams/$examId') as Map<String, dynamic>,
  );

  @override
  Future<void> submitExam(String examId, List<Answer> answers) async {
    await _request('POST', '/api/exams/$examId/submit', {
      'answers': answers.map((answer) => answer.toJson()).toList(),
    });
  }
}

class ExamData {
  const ExamData({
    required this.id,
    required this.title,
    required this.questions,
    this.durationSeconds,
  });

  final String id;
  final String title;
  final List<Question> questions;
  final int? durationSeconds;

  factory ExamData.fromJson(Map<String, dynamic> json) => ExamData(
    id: '${json['id'] ?? ''}',
    title: '${json['title'] ?? ''}',
    durationSeconds: json['duration_seconds'] as int?,
    questions: ((json['questions'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Question.fromJson)
        .toList(),
  );
}

class ExamPage extends StatefulWidget {
  const ExamPage({super.key, required this.examId, required this.repository});

  final String examId;
  final ExamRepository repository;

  @override
  State<ExamPage> createState() => _ExamPageState();
}

class _ExamPageState extends State<ExamPage> {
  ExamData? exam;
  Object? error;
  int currentIndex = 0;
  final Map<String, Answer> answers = {};
  final Set<String> flagged = {};
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final value = await widget.repository.getExam(widget.examId);
      if (mounted) setState(() => exam = value);
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (error != null) return _stateMessage('Unable to load the exam', _load);
    if (exam == null)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (exam!.questions.isEmpty)
      return _stateMessage('No questions are available for this exam', null);

    final question = exam!.questions[currentIndex];
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FC),
      appBar: AppBar(
        backgroundColor: examNavy,
        foregroundColor: Colors.white,
        title: Text(exam!.title),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
              child: Text(
                _timeText(exam!.durationSeconds),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Question ${currentIndex + 1} of ${exam!.questions.length}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextButton.icon(
                  onPressed: () => setState(
                    () => flagged.contains(question.id)
                        ? flagged.remove(question.id)
                        : flagged.add(question.id),
                  ),
                  icon: Icon(
                    flagged.contains(question.id)
                        ? Icons.flag
                        : Icons.outlined_flag,
                    color: Colors.orange,
                  ),
                  label: const Text('Flag for review'),
                ),
              ],
            ),
            LinearProgressIndicator(
              value: (currentIndex + 1) / exam!.questions.length,
              color: examBlue,
              backgroundColor: examBorder,
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: examBorder),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      question.type.label,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      question.prompt,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    QuestionRenderer(
                      question: question,
                      onChanged: (answer) =>
                          answers[answer.questionId] = answer,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Question navigator',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var index = 0; index < exam!.questions.length; index++)
                  InkWell(
                    onTap: () => setState(() => currentIndex = index),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 38,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: index == currentIndex
                            ? examNavy
                            : answers.containsKey(exam!.questions[index].id)
                            ? const Color(0xFFE7EEFF)
                            : Colors.white,
                        border: Border.all(
                          color: index == currentIndex ? examNavy : examBorder,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: index == currentIndex
                              ? Colors.white
                              : examNavy,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: currentIndex == 0
                        ? null
                        : () => setState(() => currentIndex--),
                    child: const Text('Previous'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: currentIndex == exam!.questions.length - 1
                        ? null
                        : () => setState(() => currentIndex++),
                    child: const Text('Next'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: submitting ? null : _submit,
                child: submitting
                    ? const CircularProgressIndicator()
                    : const Text('Finish and submit'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _timeText(int? seconds) {
    if (seconds == null) return '--:--';
    final minutes = seconds ~/ 60;
    final remaining = seconds % 60;
    return '$minutes:${remaining.toString().padLeft(2, '0')}';
  }

  Widget _stateMessage(String message, VoidCallback? retry) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          if (retry != null)
            TextButton(onPressed: retry, child: const Text('Try again')),
        ],
      ),
    ),
  );

  Future<void> _submit() async {
    setState(() => submitting = true);
    try {
      await widget.repository.submitExam(
        widget.examId,
        answers.values.toList(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }
}
