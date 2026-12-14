import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timss/core/localization/app_locale.dart';
import 'package:timss/core/notifications/daily_reminder_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('nextDailyReminder', () {
    test('schedules today at 17:00 when still before it', () {
      expect(
        nextDailyReminder(DateTime(2026, 1, 2, 10, 30)),
        DateTime(2026, 1, 2, 17),
      );
    });

    test('schedules tomorrow once 17:00 has passed or been reached', () {
      expect(
        nextDailyReminder(DateTime(2026, 1, 2, 18)),
        DateTime(2026, 1, 3, 17),
      );
      expect(
        nextDailyReminder(DateTime(2026, 1, 2, 17)),
        DateTime(2026, 1, 3, 17),
      );
    });
  });

  group('reminder text follows the last app language', () {
    test('arabic copy for arabic', () {
      final text = dailyReminderText(AppLanguage.arabic);
      expect(text.title, 'حان وقت اختبار مهاراتك!');
      expect(
        text.body,
        'ادخل التطبيق اليوم واختبر مهاراتك في العلوم والرياضيات.',
      );
    });

    test('english copy for english', () {
      final text = dailyReminderText(AppLanguage.english);
      expect(text.title, 'Time to test your skills!');
      expect(
        text.body,
        'Open the app today and put your science and math skills '
        'to the test.',
      );
    });
  });

  group('NotificationsStorage', () {
    test('defaults to off and persists toggles', () async {
      const storage = NotificationsStorage();
      expect(await storage.loadEnabled(), isFalse);
      await storage.saveEnabled(true);
      expect(await storage.loadEnabled(), isTrue);
      await storage.saveEnabled(false);
      expect(await storage.loadEnabled(), isFalse);
    });
  });

  group('DailyReminderService.sync', () {
    test('disabled cancels and never schedules', () async {
      final backend = _FakeBackend();
      final result = await DailyReminderService(backend: backend)
          .sync(enabled: false, language: AppLanguage.arabic);
      expect(result, isTrue);
      expect(backend.cancelCalls, 1);
      expect(backend.scheduled, isNull);
    });

    test('enabled in arabic schedules arabic copy for today 17:00', () async {
      final backend = _FakeBackend();
      final result = await DailyReminderService(backend: backend).sync(
        enabled: true,
        language: AppLanguage.arabic,
        now: DateTime(2026, 1, 2, 9),
      );
      expect(result, isTrue);
      expect(backend.scheduled, isNotNull);
      expect(backend.scheduled!.title, 'حان وقت اختبار مهاراتك!');
      expect(backend.scheduled!.channelName, 'تذكير يومي');
      expect(backend.scheduled!.firstFire, DateTime(2026, 1, 2, 17));
    });

    test('enabled in english schedules english copy for tomorrow', () async {
      final backend = _FakeBackend();
      final result = await DailyReminderService(backend: backend).sync(
        enabled: true,
        language: AppLanguage.english,
        now: DateTime(2026, 1, 2, 19, 45),
      );
      expect(result, isTrue);
      expect(backend.scheduled!.title, 'Time to test your skills!');
      expect(backend.scheduled!.firstFire, DateTime(2026, 1, 3, 17));
    });

    test('language switch reschedules with the new language copy', () async {
      final backend = _FakeBackend();
      final service = DailyReminderService(backend: backend);
      await service.sync(
        enabled: true,
        language: AppLanguage.english,
        now: DateTime(2026, 1, 2, 9),
      );
      await service.sync(
        enabled: true,
        language: AppLanguage.arabic,
        now: DateTime(2026, 1, 2, 9),
      );
      expect(backend.scheduled!.title, 'حان وقت اختبار مهاراتك!');
    });

    test('denied permission schedules nothing and reports failure', () async {
      final backend = _FakeBackend(permission: false);
      final result = await DailyReminderService(backend: backend).sync(
        enabled: true,
        language: AppLanguage.english,
        now: DateTime(2026, 1, 2, 9),
      );
      expect(result, isFalse);
      expect(backend.scheduled, isNull);
      expect(backend.cancelCalls, 1);
    });
  });
}

class _Scheduled {
  const _Scheduled({
    required this.title,
    required this.body,
    required this.channelName,
    required this.firstFire,
  });

  final String title;
  final String body;
  final String channelName;
  final DateTime firstFire;
}

class _FakeBackend implements DailyReminderBackend {
  _FakeBackend({this.permission = true});

  final bool permission;
  int cancelCalls = 0;
  _Scheduled? scheduled;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => permission;

  @override
  Future<void> schedule({
    required String title,
    required String body,
    required String channelName,
    required DateTime firstFire,
  }) async {
    scheduled = _Scheduled(
      title: title,
      body: body,
      channelName: channelName,
      firstFire: firstFire,
    );
  }

  @override
  Future<void> cancel() async => cancelCalls++;
}
