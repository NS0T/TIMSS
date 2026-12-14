import 'exam_question_models.dart';

/// A finished attempt as returned by the review endpoints. It contains the
/// student's selection, the correct selection, and the explanation for every
/// question that was part of the attempt.
class ExamReview {
  const ExamReview({
    this.attemptId,
    required this.examTitle,
    this.completedAt,
    required this.score,
    required this.maximumScore,
    this.timedOut = false,
    this.questions = const [],
  });

  final String? attemptId;
  final String examTitle;
  final DateTime? completedAt;
  final num score;
  final num maximumScore;
  final bool timedOut;
  final List<ExamReviewQuestion> questions;

  double get percentage => maximumScore == 0 ? 0 : score / maximumScore * 100;

  ExamReview withTitle(String title) => ExamReview(
    attemptId: attemptId,
    examTitle: title,
    completedAt: completedAt,
    score: score,
    maximumScore: maximumScore,
    timedOut: timedOut,
    questions: questions,
  );

  factory ExamReview.fromJson(Map<String, dynamic> json) => ExamReview(
    attemptId: _id(json['attempt_id']),
    examTitle: '${json['exam_title'] ?? ''}',
    completedAt: DateTime.tryParse('${json['completed_at'] ?? ''}'),
    score: json['score'] is num ? json['score'] as num : 0,
    maximumScore: json['maximum_score'] is num
        ? json['maximum_score'] as num
        : 0,
    timedOut: json['timed_out'] == true,
    questions: [
      for (final raw in (json['questions'] as List? ?? const []))
        if (raw is Map<String, dynamic>) ExamReviewQuestion.fromJson(raw),
    ],
  );

  Map<String, dynamic> toJson() => {
    'attempt_id': attemptId,
    'exam_title': examTitle,
    if (completedAt != null) 'completed_at': completedAt!.toIso8601String(),
    'score': score,
    'maximum_score': maximumScore,
    'timed_out': timedOut,
    'questions': [for (final question in questions) question.toJson()],
  };
}

class ExamReviewQuestion {
  const ExamReviewQuestion({
    required this.id,
    required this.type,
    required this.prompt,
    this.description,
    this.explanation,
    this.imageUrl,
    required this.points,
    this.options = const [],
    this.selectedOptionId,
    this.correctOptionId,
    this.isCorrect = false,
    this.earned = 0,
  });

  final String id;
  final QuestionType type;
  final String prompt;
  final String? description;
  final String? explanation;
  final String? imageUrl;
  final num points;
  final List<ExamReviewOption> options;
  final String? selectedOptionId;
  final String? correctOptionId;
  final bool isCorrect;
  final num earned;

  bool get isAnswered => selectedOptionId != null;

  factory ExamReviewQuestion.fromJson(Map<String, dynamic> json) =>
      ExamReviewQuestion(
        id: '${json['question_id'] ?? json['id'] ?? ''}',
        type: _questionType(json['question_type']),
        prompt: '${json['prompt'] ?? ''}',
        description: json['description'] as String?,
        explanation:
            (json['explanation'] as String?) ??
            (json['description'] as String?),
        imageUrl: json['image_url'] as String?,
        points: json['points'] is num ? json['points'] as num : 1,
        options: [
          for (final raw in (json['options'] as List? ?? const []))
            if (raw is Map<String, dynamic>) ExamReviewOption.fromJson(raw),
        ],
        selectedOptionId: _id(json['selected_option_id']),
        correctOptionId: _id(json['correct_option_id']),
        isCorrect: json['is_correct'] == true,
        earned: json['earned'] is num ? json['earned'] as num : 0,
      );

  Map<String, dynamic> toJson() => {
    'question_id': id,
    'question_type': questionTypeToJson(type),
    'prompt': prompt,
    if (description != null) 'description': description,
    if (explanation != null) 'explanation': explanation,
    if (imageUrl != null) 'image_url': imageUrl,
    'points': points,
    'options': [for (final option in options) option.toJson()],
    'selected_option_id': selectedOptionId,
    'correct_option_id': correctOptionId,
    'is_correct': isCorrect,
    'earned': earned,
  };
}

class ExamReviewOption {
  const ExamReviewOption({required this.id, required this.text, this.imageUrl});

  final String id;
  final String text;
  final String? imageUrl;

  factory ExamReviewOption.fromJson(Map<String, dynamic> json) =>
      ExamReviewOption(
        id: '${json['id'] ?? ''}',
        text: '${json['text'] ?? ''}',
        imageUrl: json['image_url'] as String?,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    if (imageUrl != null) 'image_url': imageUrl,
  };
}

String? _id(Object? value) => value == null ? null : '$value';

QuestionType _questionType(Object? value) {
  if (value == null) return QuestionType.singleChoice;
  try {
    return questionTypeFromJson('$value');
  } catch (_) {
    return QuestionType.singleChoice;
  }
}
