import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timss/core/localization/app_locale.dart';
import 'package:timss/domain/exam_question_models.dart';
import 'package:timss/domain/exam_review_models.dart';
import 'package:timss/domain/student_dashboard_models.dart';
import 'package:timss/domain/student_progress.dart';
import 'package:timss/features/dashboard/student_dashboard_page.dart';
import 'package:timss/features/exam/exam_page.dart';
import 'package:timss/features/home/home_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('reward rules', () {
    test('a new student starts at level 1 with no stars or badge', () {
      const progress = StudentProgress.empty;
      expect(progress.stars, 0);
      expect(progress.hasPersistenceBadge, isFalse);
      expect(progress.level.number, 1);
      expect(progress.level.englishName, 'Explorer');
    });

    test('first completion earns a star and the persistence badge', () {
      final progress = StudentProgress.fromAttemptTitles([
        'Biology Question Bank',
      ]);
      expect(progress.stars, 1);
      expect(progress.hasPersistenceBadge, isTrue);
      final rewards = progress.rewardsForSubmittedExam('science-biology-exam');
      expect(rewards.star, isTrue);
      expect(rewards.persistenceBadge, isTrue);
    });

    test('retaking the same exam grants nothing again', () {
      final progress = StudentProgress.fromAttemptTitles([
        'Biology Question Bank',
        'Biology Question Bank',
        'Biology Exam',
      ]);
      expect(progress.completedAttempts, 3);
      expect(progress.stars, 1);
      final rewards = progress.rewardsForSubmittedExam('science-biology-exam');
      expect(rewards.star, isFalse);
      expect(rewards.persistenceBadge, isFalse);
      expect(rewards.hasAny, isFalse);
    });

    test('a second distinct exam earns a star but not the badge again', () {
      final progress = StudentProgress.fromAttemptTitles([
        'Biology Question Bank',
        'Physics Question Bank',
      ]);
      expect(progress.stars, 2);
      expect(progress.level.number, 2);
      final rewards = progress.rewardsForSubmittedExam('Physics Exam');
      expect(rewards.star, isTrue);
      expect(rewards.persistenceBadge, isFalse);
    });

    test('exam naming variants canonicalize to the same exam', () {
      expect(
        canonicalExamKey('mathematics-geometry-measurement-exam'),
        canonicalExamKey('Geometry & Measurement Question Bank'),
      );
      expect(
        canonicalExamKey('grade-8-full'),
        canonicalExamKey('Grade 8 Full Exam'),
      );
      expect(
        canonicalExamKey('science-earth-science-exam'),
        canonicalExamKey('Earth Science Exam'),
      );
    });
  });

  testWidgets('dashboard shows zero achievements for a new student', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        arabic: true,
        home: StudentDashboardPage(
          data: _emptyDashboardData,
          progressLoader: () async => StudentProgress.empty,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('إنجازاتي'), findsOneWidget);
    expect(find.text('المستوى ١ · مستكشف'), findsOneWidget);
    expect(find.text('٠ نجوم حتى الآن'), findsOneWidget);
    expect(find.text('أكمل اختبارك الأول لتكسب أول نجمة!'), findsOneWidget);
    expect(find.textContaining('شارة المثابرة'), findsWidgets);
  });

  testWidgets('home journey matches dashboard progress (English)', (
    tester,
  ) async {
    // Default 800x600 surface: the pre-existing fixed-height topic
    // cards overflow under the test font at 360px wide, which is a
    // test-font artifact rather than a journey-card issue.
    final progress = StudentProgress.fromAttemptTitles([
      'Biology Question Bank',
      'Physics Question Bank',
    ]);
    await tester.pumpWidget(
      _app(arabic: false, home: HomePage(progressLoader: () async => progress)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your journey starts here!'), findsOneWidget);
    expect(find.text('Level 2 · Adventurer'), findsOneWidget);
    expect(find.text('Start a topic'), findsOneWidget);
    expect(find.text('Earn a star'), findsOneWidget);
    expect(find.text('Unlock a badge'), findsOneWidget);
    expect(find.text('Done'), findsNWidgets(3));
  });

  testWidgets('successful submit shows celebration with earned rewards', (
    tester,
  ) async {
    var dashboardTaps = 0;
    final repository = _FakeExamRepository();
    final progress = StudentProgress.fromAttemptTitles(['Biology Exam']);

    await tester.pumpWidget(
      _app(
        arabic: false,
        home: ExamPage(
          examId: 'science-biology-exam',
          repository: repository,
          initialExam: _exam(),
          progressLoader: () async => progress,
          onGoToDashboard: () => dashboardTaps++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Heart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish and submit'));
    await tester.pumpAndSettle();

    expect(find.text('Amazing work!'), findsOneWidget);
    expect(
      find.text('You finished the quiz. Every step counts!'),
      findsOneWidget,
    );
    expect(find.text('YOUR COMPLETION REWARD'), findsOneWidget);
    expect(find.text('Achievement star'), findsOneWidget);
    expect(find.text('Persistence badge unlocked!'), findsOneWidget);
    expect(find.text('LEVEL 1 · EXPLORER'), findsOneWidget);
    expect(find.text('Keep exploring and collecting stars'), findsOneWidget);
    expect(find.text('TIMSS'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Student dashboard'), 200);
    await tester.tap(find.text('Student dashboard'));
    await tester.pump();
    expect(dashboardTaps, 1);
  });

  testWidgets('failed submit shows no celebration or reward', (tester) async {
    final repository = _FakeExamRepository(failSubmit: true);

    await tester.pumpWidget(
      _app(
        arabic: false,
        home: ExamPage(
          examId: 'science-biology-exam',
          repository: repository,
          initialExam: _exam(),
          progressLoader: () async => StudentProgress.empty,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Heart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish and submit'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Amazing work!'), findsNothing);
    expect(find.text('Achievement star'), findsNothing);
  });

  testWidgets('arabic celebration shows rewards and working buttons', (
    tester,
  ) async {
    var homeTaps = 0;
    var dashboardTaps = 0;
    final progress = StudentProgress.fromAttemptTitles(['Biology Exam']);

    await tester.pumpWidget(
      _app(
        arabic: true,
        home: ExamPage(
          examId: 'science-biology-exam',
          repository: _FakeExamRepository(),
          initialExam: _exam(),
          progressLoader: () async => progress,
          onGoHome: () => homeTaps++,
          onGoToDashboard: () => dashboardTaps++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Heart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish and submit'));
    await tester.pumpAndSettle();

    expect(find.text('أحسنت! أنهيت الاختبار'), findsOneWidget);
    expect(find.text('كل خطوة تقرّبك من مغامرتك القادمة'), findsOneWidget);
    expect(find.text('مكافأة الإنجاز'), findsOneWidget);
    expect(find.text('نجمة الإنجاز'), findsOneWidget);
    expect(find.text('شارة المثابرة أصبحت لك!'), findsOneWidget);
    expect(find.text('المستوى ١ · مستكشف'), findsOneWidget);
    expect(find.text('واصل المحاولة واكتشف المزيد'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('العودة للرئيسية'), 200);
    await tester.tap(find.text('العودة للرئيسية'));
    await tester.pump();
    expect(homeTaps, 1);

    await tester.scrollUntilVisible(find.text('لوحة الطالب'), 200);
    await tester.tap(find.text('لوحة الطالب'));
    await tester.pump();
    expect(dashboardTaps, 1);
  });

  testWidgets('retake celebration grants no reward again', (tester) async {
    // The same exam already saved twice (previous completion + this
    // retake): the derived progress must not re-grant star or badge.
    final progress = StudentProgress.fromAttemptTitles([
      'Biology Exam',
      'Biology Exam',
    ]);

    await tester.pumpWidget(
      _app(
        arabic: false,
        home: ExamPage(
          examId: 'science-biology-exam',
          repository: _FakeExamRepository(),
          initialExam: _exam(),
          progressLoader: () async => progress,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Heart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish and submit'));
    await tester.pumpAndSettle();

    expect(find.text('Amazing work!'), findsOneWidget);
    expect(find.text('Achievement star'), findsNothing);
    expect(find.text('Persistence badge unlocked!'), findsNothing);
    expect(
      find.text(
        'You already earned this reward before. Great scores still count!',
      ),
      findsOneWidget,
    );
    expect(find.text('LEVEL 1 · EXPLORER'), findsOneWidget);
  });
}

const _emptyDashboardData = StudentDashboardData(
  profile: StudentProfile(
    name: 'Test Student',
    gradeLabel: 'Grade 8',
    section: 'أ',
    totalAverage: null,
  ),
  latestTopicScores: [],
  latestFullExam: null,
);

Widget _app({required bool arabic, required Widget home}) => AppLocaleScope(
  language: arabic ? AppLanguage.arabic : AppLanguage.english,
  onLanguageChanged: (_) {},
  child: Directionality(
    textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
    child: MaterialApp(home: home),
  ),
);

ExamData _exam() => const ExamData(
  id: 'science-biology-exam',
  title: 'Biology Exam',
  durationSeconds: 600,
  questions: [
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
  _FakeExamRepository({this.failSubmit = false});

  final bool failSubmit;

  @override
  Future<ExamData> getExam(String examId) async => _exam();

  @override
  Future<ExamResult> submitExam(String examId, List<Answer> answers) async {
    if (failSubmit) throw Exception('Server unavailable');
    return const ExamResult(
      score: 1,
      total: 1,
      correctCount: 1,
      questionCount: 1,
      percentage: 100,
    );
  }

  @override
  Future<ExamResult> timeoutExam(
    String examId,
    List<String> questionIds,
  ) async => const ExamResult(
    score: 0,
    total: 1,
    correctCount: 0,
    questionCount: 1,
    percentage: 0,
    timedOut: true,
  );

  @override
  Future<ExamReview> getReview(String attemptId) => throw UnimplementedError();
}
