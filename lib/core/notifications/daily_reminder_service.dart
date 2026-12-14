import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../localization/app_locale.dart';

/// Daily reminder notification shown once a day at [dailyReminderHour]
/// local time, inviting the student back to test their skills.
const dailyReminderId = 1001;
const dailyReminderHour = 17;
const dailyReminderChannelId = 'daily_reminder';

/// Reminder copy in the language the app was last used in. The app
/// re-schedules with the new copy whenever the language changes, so the
/// notification that fires always matches the most recent language.
({String title, String body}) dailyReminderText(AppLanguage language) =>
    language == AppLanguage.arabic
    ? (
        title: 'حان وقت اختبار مهاراتك!',
        body: 'ادخل التطبيق اليوم واختبر مهاراتك في العلوم والرياضيات.',
      )
    : (
        title: 'Time to test your skills!',
        body:
            'Open the app today and put your science and math skills '
            'to the test.',
      );

/// Next occurrence of [hour]:00 strictly after [now].
DateTime nextDailyReminder(DateTime now, {int hour = dailyReminderHour}) {
  final today = DateTime(now.year, now.month, now.day, hour);
  return today.isAfter(now) ? today : today.add(const Duration(days: 1));
}

/// Persists the Settings "Get notifications" toggle. Defaults to off, so
/// a fresh install never sends anything until the student opts in.
class NotificationsStorage {
  const NotificationsStorage();

  static const _key = 'notifications_enabled_v1';

  Future<bool> loadEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_key) ?? false;

  Future<void> saveEnabled(bool enabled) async {
    await (await SharedPreferences.getInstance()).setBool(_key, enabled);
  }
}

/// Platform operations needed by [DailyReminderService], abstracted so
/// the scheduling rules can be unit-tested with a fake.
abstract class DailyReminderBackend {
  Future<void> initialize();
  Future<bool> requestPermission();
  Future<void> schedule({
    required String title,
    required String body,
    required String channelName,
    required DateTime firstFire,
  });
  Future<void> cancel();
}

class PluginDailyReminderBackend implements DailyReminderBackend {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      tz_data.initializeTimeZones();
      try {
        final name = (await FlutterTimezone.getLocalTimezone()).identifier;
        tz.setLocalLocation(tz.getLocation(name));
      } catch (_) {
        // Keep the UTC default; scheduling still works, only the
        // wall-clock hour may be offset on exotic setups.
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          ),
        ),
      );
    } catch (_) {
      // Notifications must never break app startup (e.g. unsupported
      // platform in tests); scheduling calls below stay guarded too.
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final granted = await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
        return granted ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final granted = await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true);
        return granted ?? true;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  @override
  Future<void> schedule({
    required String title,
    required String body,
    required String channelName,
    required DateTime firstFire,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: dailyReminderId,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.from(firstFire, tz.local),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            dailyReminderChannelId,
            channelName,
            channelDescription: channelName,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        // Daily reminders do not need exact-alarm permission; an
        // inexact schedule fires within a short window of the target
        // time and keeps the app out of exact-alarm restrictions.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'daily_reminder',
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // See initialize(): notification failures are non-fatal.
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await _plugin.cancel(id: dailyReminderId);
    } catch (_) {
      // Non-fatal, see initialize().
    }
  }
}

class DailyReminderService {
  DailyReminderService({DailyReminderBackend? backend})
    : _backend = backend ?? PluginDailyReminderBackend();

  final DailyReminderBackend _backend;

  Future<void> initialize() => _backend.initialize();

  /// Reconciles the scheduled reminder with the current toggle and the
  /// last app language. Returns false only when notifications are on
  /// but the system permission was denied, so callers can turn the
  /// toggle back off instead of pretending reminders will arrive.
  Future<bool> sync({
    required bool enabled,
    required AppLanguage language,
    DateTime? now,
  }) async {
    if (!enabled) {
      await _backend.cancel();
      return true;
    }
    if (!await _backend.requestPermission()) {
      await _backend.cancel();
      return false;
    }
    final text = dailyReminderText(language);
    await _backend.schedule(
      title: text.title,
      body: text.body,
      channelName: language == AppLanguage.arabic
          ? 'تذكير يومي'
          : 'Daily reminder',
      firstFire: nextDailyReminder(now ?? DateTime.now()),
    );
    return true;
  }
}
