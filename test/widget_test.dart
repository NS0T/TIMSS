import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timss/main.dart';

void main() {
  testWidgets('shows the student sign-in options', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const TimssApp());
    await tester.pumpAndSettle();

    expect(find.text('Create student account'), findsWidgets);
    expect(find.text('Sign in as a guest'), findsOneWidget);
  });
}
