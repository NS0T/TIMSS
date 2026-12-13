import 'package:flutter/foundation.dart';

enum QuestionType {
  singleChoice,
  multipleChoice,
  trueFalse,
  shortText,
  longText,
  numeric,
  fillBlank,
  matching,
  ordering,
  imageChoice,
}

QuestionType questionTypeFromJson(String value) {
  switch (value.trim().toLowerCase()) {
    case 'single_choice':
    case 'single-choice':
    case 'mcq':
    case 'multiple_choice_one':
      return QuestionType.singleChoice;
    case 'multiple_choice':
    case 'multiple-choice':
    case 'multi_select':
      return QuestionType.multipleChoice;
    case 'true_false':
    case 'true-false':
      return QuestionType.trueFalse;
    case 'short_text':
    case 'short-answer':
      return QuestionType.shortText;
    case 'long_text':
    case 'essay':
      return QuestionType.longText;
    case 'numeric':
    case 'number':
      return QuestionType.numeric;
    case 'fill_blank':
    case 'fill-in-the-blank':
      return QuestionType.fillBlank;
    case 'matching':
      return QuestionType.matching;
    case 'ordering':
    case 'ordering_sequence':
      return QuestionType.ordering;
    case 'image_choice':
      return QuestionType.imageChoice;
    default:
      throw ArgumentError('Unsupported questionType: $value');
  }
}

String questionTypeToJson(QuestionType type) {
  switch (type) {
    case QuestionType.singleChoice:
      return 'single_choice';
    case QuestionType.multipleChoice:
      return 'multiple_choice';
    case QuestionType.trueFalse:
      return 'true_false';
    case QuestionType.shortText:
      return 'short_text';
    case QuestionType.longText:
      return 'long_text';
    case QuestionType.numeric:
      return 'numeric';
    case QuestionType.fillBlank:
      return 'fill_blank';
    case QuestionType.matching:
      return 'matching';
    case QuestionType.ordering:
      return 'ordering';
    case QuestionType.imageChoice:
      return 'image_choice';
  }
}

extension QuestionTypeLabel on QuestionType {
  String get label {
    switch (this) {
      case QuestionType.singleChoice:
        return 'Single choice';
      case QuestionType.multipleChoice:
        return 'Multiple choice';
      case QuestionType.trueFalse:
        return 'True or false';
      case QuestionType.shortText:
        return 'Short answer';
      case QuestionType.longText:
        return 'Long answer';
      case QuestionType.numeric:
        return 'Numeric answer';
      case QuestionType.fillBlank:
        return 'Fill in the blank';
      case QuestionType.matching:
        return 'Matching';
      case QuestionType.ordering:
        return 'Ordering';
      case QuestionType.imageChoice:
        return 'Image choice';
    }
  }
}

@immutable
class QuestionOption {
  const QuestionOption({required this.id, required this.text, this.imageUrl});

  final String id;
  final String text;
  final String? imageUrl;

  factory QuestionOption.fromJson(Map<String, dynamic> json) => QuestionOption(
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

@immutable
class MatchingPair {
  const MatchingPair({required this.left, required this.right});

  final String left;
  final String right;

  factory MatchingPair.fromJson(Map<String, dynamic> json) => MatchingPair(
    left: '${json['left'] ?? ''}',
    right: '${json['right'] ?? ''}',
  );

  Map<String, dynamic> toJson() => {'left': left, 'right': right};
}

@immutable
class Question {
  const Question({
    required this.id,
    required this.type,
    required this.prompt,
    this.description,
    this.options = const [],
    this.blanks = const [],
    this.matchingPairs = const [],
    this.orderItems = const [],
    this.imageUrl,
    this.points = 1,
    this.required = true,
  });

  final String id;
  final QuestionType type;
  final String prompt;
  final String? description;
  final List<QuestionOption> options;
  final List<String> blanks;
  final List<MatchingPair> matchingPairs;
  final List<String> orderItems;
  final String? imageUrl;
  final double points;
  final bool required;

  factory Question.fromJson(Map<String, dynamic> json) => Question(
    id: '${json['id'] ?? ''}',
    type: questionTypeFromJson('${json['question_type'] ?? json['type']}'),
    prompt: '${json['prompt'] ?? json['question'] ?? ''}',
    description: json['description'] as String?,
    options: ((json['options'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(QuestionOption.fromJson)
        .toList(),
    blanks: ((json['blanks'] as List?) ?? const [])
        .map((value) => '$value')
        .toList(),
    matchingPairs: ((json['matching_pairs'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(MatchingPair.fromJson)
        .toList(),
    orderItems: ((json['order_items'] as List?) ?? const [])
        .map((value) => '$value')
        .toList(),
    imageUrl: json['image_url'] as String?,
    points: (json['points'] as num?)?.toDouble() ?? 1,
    required: json['required'] as bool? ?? true,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'question_type': questionTypeToJson(type),
    'prompt': prompt,
    if (description != null) 'description': description,
    'options': options.map((item) => item.toJson()).toList(),
    'blanks': blanks,
    'matching_pairs': matchingPairs.map((item) => item.toJson()).toList(),
    'order_items': orderItems,
    if (imageUrl != null) 'image_url': imageUrl,
    'points': points,
    'required': required,
  };
}

@immutable
class Answer {
  const Answer({required this.questionId, required this.value});

  final String questionId;
  final dynamic value;

  Map<String, dynamic> toJson() => {'question_id': questionId, 'value': value};
}
