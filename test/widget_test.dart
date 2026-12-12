import 'package:flutter_test/flutter_test.dart';
import 'package:timss/main.dart';

void main() {
  testWidgets('shows the Grade 8 exam catalog', (tester) async {
    await tester.pumpWidget(const TimssApp());

    expect(find.text('4th Grade'), findsOneWidget);
    expect(find.text('8th Grade'), findsOneWidget);
    expect(find.text('Biology'), findsWidgets);
    expect(find.text('Full exam'), findsOneWidget);
  });
}
