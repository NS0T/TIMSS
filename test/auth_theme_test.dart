import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timss/core/localization/app_locale.dart';
import 'package:timss/features/auth/student_login_page.dart';
import 'package:timss/features/auth/student_sign_in_page.dart';
import 'package:timss/features/auth/teacher_sign_in_page.dart';

/// Mirrors the app's dark theme from main.dart.
ThemeData _darkTheme() => ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: const Color(0xFF151927),
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF27448F),
    brightness: Brightness.dark,
  ),
);

Widget _app(Widget home) => AppLocaleScope(
  language: AppLanguage.english,
  onLanguageChanged: (_) {},
  child: MaterialApp(theme: _darkTheme(), home: home),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('teacher sign in follows the dark theme', (tester) async {
    final scheme = _darkTheme().colorScheme;
    await tester.pumpWidget(_app(const TeacherSignInPage()));
    await tester.pump();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, const Color(0xFF151927));

    final card = tester.widget<Card>(find.byType(Card));
    expect(card.color, scheme.surface);

    final decorator = tester.widget<InputDecorator>(
      find.descendant(
        of: find.byType(TextFormField).first,
        matching: find.byType(InputDecorator),
      ),
    );
    expect(decorator.decoration.fillColor, scheme.surfaceContainerHighest);

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(
      button.style?.foregroundColor?.resolve(<WidgetState>{}),
      Colors.white,
    );
  });

  testWidgets('student sign up follows the dark theme', (tester) async {
    final scheme = _darkTheme().colorScheme;
    await tester.pumpWidget(
      _app(
        StudentSignInPage(
          onRegister: (_, _) async {},
          onLogin: (_, _) async {},
          onGuest: (_) async {},
        ),
      ),
    );
    await tester.pump();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, const Color(0xFF151927));

    final card = tester.widget<Card>(find.byType(Card));
    expect(card.color, scheme.surface);

    final decorator = tester.widget<InputDecorator>(
      find.descendant(
        of: find.byType(TextFormField).first,
        matching: find.byType(InputDecorator),
      ),
    );
    expect(decorator.decoration.fillColor, scheme.surfaceContainerHighest);

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(
      button.style?.foregroundColor?.resolve(<WidgetState>{}),
      Colors.white,
    );
  });

  testWidgets('student login icon uses the theme primary color', (
    tester,
  ) async {
    final scheme = _darkTheme().colorScheme;
    await tester.pumpWidget(_app(StudentLoginPage(onLogin: (_, _) async {})));
    await tester.pump();

    final icon = tester.widget<Icon>(find.byIcon(Icons.school_rounded));
    expect(icon.color, scheme.primary);
  });
}
