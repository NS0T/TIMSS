import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timss/core/localization/app_locale.dart';
import 'package:timss/features/teacher/add_question_page.dart';
import 'package:timss/features/teacher/teacher_models.dart';
import 'package:timss/features/teacher/teacher_repository.dart';
import 'package:timss/features/teacher/teacher_students_page.dart';

/// The save button sits below the fold in the form's ListView, and the
/// TextFields/dropdown provide extra Scrollables that confuse
/// scrollUntilVisible, so drag the list directly.
Future<void> _scrollToSave(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    if (find.text('Save question').evaluate().isNotEmpty) return;
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('add question payload carries the chosen correct option', (
    tester,
  ) async {
    Map<String, dynamic>? payload;
    await tester.pumpWidget(
      MaterialApp(
        home: AddQuestionPage(onSubmit: (value) async => payload = value),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Which organ pumps blood?');
    await tester.enterText(fields.at(2), 'Heart\nLungs\nBrain');
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Option 2: Lungs'));
    await tester.pumpAndSettle();

    await _scrollToSave(tester);
    await tester.tap(find.text('Save question'));
    await tester.pumpAndSettle();

    expect(payload, isNotNull);
    expect(payload!['correct_option_key'], 'B');
    expect((payload!['options'] as List).length, 3);
    expect(payload!['question_type'], 'single_choice');
  });

  testWidgets('add question refuses a single-answer question with one option', (
    tester,
  ) async {
    var submitted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: AddQuestionPage(onSubmit: (_) async => submitted = true),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Only one option?');
    await tester.enterText(fields.at(2), 'Lonely');
    await tester.pumpAndSettle();
    await _scrollToSave(tester);
    await tester.tap(find.text('Save question'));
    await tester.pump();

    expect(submitted, isFalse);
    expect(find.text('Add at least two options'), findsOneWidget);
  });

  testWidgets('students list filters by search and opens detail', (
    tester,
  ) async {
    await tester.pumpWidget(
      AppLocaleScope(
        language: AppLanguage.english,
        onLanguageChanged: (_) {},
        child: MaterialApp(
          home: TeacherStudentsPage(repository: _FakeTeacherRepository()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('أحمد خليل'), findsOneWidget);
    expect(find.text('Sara Omar'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'أحمد');
    await tester.pumpAndSettle();
    expect(find.text('أحمد خليل'), findsOneWidget);
    expect(find.text('Sara Omar'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('Sara Omar'), findsOneWidget);

    await tester.tap(find.text('أحمد خليل'));
    await tester.pumpAndSettle();

    expect(find.text('Biology Question Bank'), findsOneWidget);
    expect(find.textContaining('80.0%'), findsWidgets);
    expect(find.textContaining('4 / 5'), findsOneWidget);
  });
}

class _FakeTeacherRepository implements TeacherRepository {
  static const _students = [
    StudentRecord(
      id: '1',
      name: 'أحمد خليل',
      grade: 8,
      section: 'أ',
      score: 80,
    ),
    StudentRecord(id: '2', name: 'Sara Omar', grade: 8, section: 'ب'),
  ];

  @override
  Future<List<StudentRecord>> fetchStudents() async => _students;

  @override
  Future<StudentDetail> fetchStudentDetail(String studentId) async {
    if (studentId != '1') throw Exception('student not found');
    return StudentDetail(
      id: '1',
      name: 'أحمد خليل',
      grade: 8,
      section: 'أ',
      school: 'Test School',
      score: 80,
      totalExamsTaken: 1,
      attempts: [
        StudentAttemptRecord(
          attemptId: '10',
          examTitle: 'Biology Question Bank',
          gradeLabel: 'Grade 8',
          completedAt: DateTime(2026, 1, 2),
          score: 4,
          maximumScore: 5,
        ),
      ],
    );
  }

  @override
  Future<TeacherProfile> fetchProfile() => throw UnimplementedError();

  @override
  Future<TeacherProfile> updateProfile({
    required String email,
    required String phone,
    String currentPassword = '',
    String newPassword = '',
    String confirmPassword = '',
  }) => throw UnimplementedError();

  @override
  Future<String> uploadPhoto(List<int> bytes) => throw UnimplementedError();

  @override
  Future<TeacherDashboard> fetchDashboard() => throw UnimplementedError();

  @override
  Future<List<TeacherExam>> fetchExams() => throw UnimplementedError();

  @override
  Future<void> createQuestion(
    String examId,
    Map<String, dynamic> payload,
  ) async {}
}
