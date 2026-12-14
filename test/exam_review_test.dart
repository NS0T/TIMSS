import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timss/domain/exam_models.dart';
import 'package:timss/domain/exam_question_models.dart';
import 'package:timss/domain/exam_review_models.dart';
import 'package:timss/features/exam/exam_page.dart';
import 'package:timss/features/guest/guest_results_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('parses and serializes an answer review', () {
    final review = ExamReview.fromJson({
      'attempt_id': 12,
      'exam_title': 'Biology Question Bank',
      'completed_at': '2026-12-14T09:00:00Z',
      'score': 1,
      'maximum_score': 1,
      'timed_out': false,
      'questions': [
        {
          'question_id': 101,
          'question_type': 'single_choice',
          'prompt': 'Which organ pumps blood?',
          'description': 'The heart pumps blood around the body.',
          'explanation': null,
          'image_url': null,
          'points': 1,
          'options': [
            {'id': 1, 'text': 'Heart', 'image_url': null},
            {'id': 2, 'text': 'Lungs', 'image_url': null},
          ],
          'selected_option_id': 1,
          'correct_option_id': 1,
          'is_correct': true,
          'earned': 1,
        },
      ],
    });

    expect(review.attemptId, '12');
    expect(review.percentage, 100);
    expect(review.questions.single.type, QuestionType.singleChoice);
    expect(review.questions.single.isCorrect, isTrue);
    expect(review.questions.single.selectedOptionId, '1');
    expect(review.questions.single.correctOptionId, '1');
    expect(
      review.questions.single.explanation,
      'The heart pumps blood around the body.',
    );

    final restored = ExamReview.fromJson(review.toJson());
    expect(restored.examTitle, 'Biology Question Bank');
    expect(restored.questions.single.options.length, 2);
    expect(restored.questions.single.options.first.text, 'Heart');
  });

  test('keeps a guest review with the locally stored attempt', () async {
    const store = GuestResultsStore();
    const exam = ExamDefinition(
      id: 'science-biology-exam',
      title: 'Biology Exam',
      grade: gradeEight,
      kind: ExamKind.topic,
    );
    const review = ExamReview(
      examTitle: 'Biology Question Bank',
      score: 1,
      maximumScore: 1,
      questions: [
        ExamReviewQuestion(
          id: '101',
          type: QuestionType.singleChoice,
          prompt: 'Which organ pumps blood?',
          points: 1,
          options: [
            ExamReviewOption(id: '1', text: 'Heart'),
            ExamReviewOption(id: '2', text: 'Lungs'),
          ],
          selectedOptionId: '1',
          correctOptionId: '1',
          isCorrect: true,
          earned: 1,
        ),
      ],
    );
    const result = ExamResult(
      score: 1,
      total: 1,
      correctCount: 1,
      questionCount: 1,
      percentage: 100,
      review: review,
    );

    await store.addExam(exam, result);

    final history = await store.history();
    expect(history.attempts, hasLength(1));
    final stored = await store.review(history.attempts.first.attemptId);
    expect(stored, isNotNull);
    expect(stored!.examTitle, 'Biology Exam');
    expect(stored.questions.single.isCorrect, isTrue);
    expect(stored.questions.single.options.last.text, 'Lungs');
  });
}
