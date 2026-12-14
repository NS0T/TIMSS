import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timss/core/localization/app_locale.dart';
import 'package:timss/domain/exam_question_models.dart';
import 'package:timss/domain/exam_review_models.dart';
import 'package:timss/features/exam/exam_page.dart';
import 'package:timss/features/exam/exam_progress_store.dart';
import 'package:timss/features/exam/question_renderer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows the full duration instead of the old five-minute cap', (
    tester,
  ) async {
    final repository = _FakeExamRepository(_exam(seconds: 600));
    await tester.pumpWidget(
      _app(
        ExamPage(
          examId: 'science-biology-exam',
          repository: repository,
          initialExam: _exam(seconds: 600),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('10:00'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('chosen option is submitted as a numeric id', (tester) async {
    Answer? captured;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuestionRenderer(
            question: const Question(
              id: '99',
              type: QuestionType.singleChoice,
              prompt: 'Pick one',
              options: [
                QuestionOption(id: '11', text: 'Wrong'),
                QuestionOption(id: '12', text: 'Right'),
              ],
            ),
            onChanged: (answer) => captured = answer,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Wrong'));
    await tester.pump();

    expect(captured, isNotNull);
    expect(captured!.questionId, '99');
    expect(captured!.value, 11);
    expect(captured!.value, isA<int>());
  });

  testWidgets('submits a timeout when a restored deadline has passed', (
    tester,
  ) async {
    final deadline = DateTime.now()
        .subtract(const Duration(minutes: 1))
        .toUtc()
        .toIso8601String();
    await const ExamProgressStore().save('science-biology-exam', {
      'exam': {
        'id': 'science-biology-exam',
        'title': 'Biology Exam',
        'duration_seconds': 600,
        'questions': _exam(seconds: 600).questions
            .map((question) => question.toJson())
            .toList(),
      },
      'answers': <Object?>[],
      'current_index': 0,
      'flagged': <Object?>[],
      'remaining_seconds': 500,
      'deadline': deadline,
    });
    final repository = _FakeExamRepository(_exam(seconds: 600));

    await tester.pumpWidget(
      _app(ExamPage(examId: 'science-biology-exam', repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(repository.timeoutCalls, 1);
    expect(find.text('Exam result'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}

Widget _app(Widget home) => AppLocaleScope(
  language: AppLanguage.english,
  onLanguageChanged: (_) {},
  child: MaterialApp(home: home),
);

ExamData _exam({required int seconds}) => ExamData(
  id: 'science-biology-exam',
  title: 'Biology Exam',
  durationSeconds: seconds,
  questions: const [
    Question(
      id: '1',
      type: QuestionType.singleChoice,
      prompt: 'Which organ pumps blood?',
      options: [
        QuestionOption(id: '1', text: 'Heart'),
        QuestionOption(id: '2', text: 'Lungs'),
      ],
    ),
  ],
);

class _FakeExamRepository implements ExamRepository {
  _FakeExamRepository(this.exam);

  final ExamData exam;
  int timeoutCalls = 0;

  @override
  Future<ExamData> getExam(String examId) async => exam;

  @override
  Future<ExamResult> submitExam(String examId, List<Answer> answers) async =>
      const ExamResult(
        score: 1,
        total: 1,
        correctCount: 1,
        questionCount: 1,
        percentage: 100,
      );

  @override
  Future<ExamResult> timeoutExam(
    String examId,
    List<String> questionIds,
  ) async {
    timeoutCalls++;
    return const ExamResult(
      score: 0,
      total: 1,
      correctCount: 0,
      questionCount: 1,
      percentage: 0,
      timedOut: true,
    );
  }

  @override
  Future<ExamReview> getReview(String attemptId) => throw UnimplementedError();
}
