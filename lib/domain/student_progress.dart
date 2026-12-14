import 'exam_history_models.dart';

/// Central reward rules for the student journey.
///
/// These rules are deliberately kept in one place so they can be tuned
/// without touching the widgets that render them:
///
/// * A student starts at level 1 ("Explorer") with 0 stars.
/// * Completing an exam for the first time (per distinct exam) earns
///   1 achievement star. Retakes of the same exam earn nothing again.
/// * Completing the very first exam also earns the persistence badge.
/// * Levels are purely a function of the earned stars; a level is only
///   ever shown once its rule is defined here.
///
/// Rewards never change exam scores or how they are calculated. They are
/// derived from the attempts that were actually submitted and saved, so
/// they cannot be granted twice by retries, page reloads, or repeated
/// submit requests.
class StudentLevel {
  const StudentLevel({
    required this.number,
    required this.minStars,
    required this.englishName,
    required this.arabicName,
  });

  final int number;
  final int minStars;
  final String englishName;
  final String arabicName;
}

/// Level ladder, ordered by ascending [StudentLevel.minStars].
const studentLevels = <StudentLevel>[
  StudentLevel(
    number: 1,
    minStars: 0,
    englishName: 'Explorer',
    arabicName: 'مستكشف',
  ),
  StudentLevel(
    number: 2,
    minStars: 2,
    englishName: 'Adventurer',
    arabicName: 'مغامر',
  ),
  StudentLevel(number: 3, minStars: 4, englishName: 'Hero', arabicName: 'بطل'),
  StudentLevel(
    number: 4,
    minStars: 6,
    englishName: 'Shining Star',
    arabicName: 'نجم لامع',
  ),
];

/// Rewards that were newly earned by the most recent (just submitted)
/// completion of one specific exam.
class EarnedRewards {
  const EarnedRewards({required this.star, required this.persistenceBadge});

  /// A first-completion star for this exam was earned by this submission.
  final bool star;

  /// The persistence badge was earned by this submission (first ever exam).
  final bool persistenceBadge;

  bool get hasAny => star || persistenceBadge;
}

/// A student's real, saved progress, derived from submitted attempts.
class StudentProgress {
  const StudentProgress._({
    required this.completedAttempts,
    required this.attemptsByExam,
  });

  /// Total submitted attempts (retakes included).
  final int completedAttempts;

  /// Completed attempts per canonical exam key (retakes included).
  final Map<String, int> attemptsByExam;

  factory StudentProgress.fromAttemptTitles(Iterable<String> examTitles) {
    final attemptsByExam = <String, int>{};
    var total = 0;
    for (final title in examTitles) {
      final key = canonicalExamKey(title);
      if (key.isEmpty) continue;
      attemptsByExam[key] = (attemptsByExam[key] ?? 0) + 1;
      total++;
    }
    return StudentProgress._(
      completedAttempts: total,
      attemptsByExam: Map.unmodifiable(attemptsByExam),
    );
  }

  factory StudentProgress.fromHistory(ExamHistoryData history) =>
      StudentProgress.fromAttemptTitles([
        for (final attempt in history.attempts) attempt.examTitle,
      ]);

  static const empty = StudentProgress._(
    completedAttempts: 0,
    attemptsByExam: {},
  );

  int attemptsOf(String examIdOrTitle) =>
      attemptsByExam[canonicalExamKey(examIdOrTitle)] ?? 0;

  /// Distinct exams completed at least once. Each earns exactly one star.
  int get stars => attemptsByExam.length;

  /// Earned by the first completed exam, and kept afterwards.
  bool get hasPersistenceBadge => completedAttempts >= 1;

  bool get hasCompletedAny => completedAttempts >= 1;

  StudentLevel get level {
    var current = studentLevels.first;
    for (final candidate in studentLevels) {
      if (stars >= candidate.minStars) current = candidate;
    }
    return current;
  }

  /// The level after [level], or null at the top of the ladder.
  StudentLevel? get nextLevel {
    for (final candidate in studentLevels) {
      if (candidate.number == level.number + 1) return candidate;
    }
    return null;
  }

  int get starsToNextLevel =>
      nextLevel == null ? 0 : nextLevel!.minStars - stars;

  /// Rewards newly earned by the submission that was just saved for
  /// [examIdOrTitle]. A star is new only when this exam now has exactly
  /// one saved completion, and the badge is new only on the very first
  /// saved completion overall — so retries never re-grant them.
  EarnedRewards rewardsForSubmittedExam(String examIdOrTitle) => EarnedRewards(
    star: attemptsOf(examIdOrTitle) == 1,
    persistenceBadge: completedAttempts == 1,
  );
}

/// Normalizes the different ways the same exam is named (client exam id,
/// guest definition title, or backend bank title) to one canonical key,
/// e.g. `science-biology-exam`, `Biology Exam`, and
/// `Biology Question Bank` all become `biology`.
String canonicalExamKey(String examIdOrTitle) {
  var value = examIdOrTitle.trim().toLowerCase();
  if (value.isEmpty) return '';
  if (value.contains('full') || value == 'grade-8-full') return 'full-exam';
  value = value
      .replaceFirst(RegExp(r'^science-'), '')
      .replaceFirst(RegExp(r'^mathematics-'), '')
      .replaceFirst(RegExp(r'-exam$'), '')
      .replaceFirst(RegExp(r'\s+question bank$'), '')
      .replaceFirst(RegExp(r'\s+exam$'), '')
      .replaceAll('&', '-')
      .replaceAll(RegExp(r'\s+'), '-')
      .replaceAll(RegExp(r'-+'), '-');
  return value;
}
