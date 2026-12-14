import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timss/features/exam/exam_progress_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saves and restores the in-progress attempt', () async {
    const store = ExamProgressStore();
    await store.save('9', {
      'exam': {'id': '9', 'title': 'Full exam'},
      'answers': [
        {'question_id': 'q1', 'value': 'b'},
      ],
      'current_index': 16,
      'flagged': ['q1'],
      'remaining_seconds': 123,
    });

    final restored = await store.load('9');

    expect(restored, isNotNull);
    expect(restored!['current_index'], 16);
    expect(restored['remaining_seconds'], 123);
    expect(restored['flagged'], ['q1']);
  });

  test('keeps progress per exam and clears a single attempt', () async {
    const store = ExamProgressStore();
    await store.save('9', {'current_index': 3});
    await store.save('4', {'current_index': 7});

    await store.clear('9');

    expect(await store.load('9'), isNull);
    expect((await store.load('4'))!['current_index'], 7);
  });

  test('clearAll removes every saved attempt', () async {
    const store = ExamProgressStore();
    await store.save('9', {'current_index': 3});
    await store.save('4', {'current_index': 7});

    await store.clearAll();

    expect(await store.load('9'), isNull);
    expect(await store.load('4'), isNull);
  });
}
