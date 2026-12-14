import 'dart:async';

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/app_locale.dart';
import 'core/notifications/daily_reminder_service.dart';
import 'features/auth/auth_repository.dart';
import 'features/auth/student_profile.dart';
import 'features/auth/student_sign_in_page.dart';
import 'features/auth/student_storage.dart';
import 'features/auth/auth_session.dart';
import 'features/auth/student_repository.dart';
import 'features/exam/exam_progress_store.dart';
import 'features/guest/guest_results_store.dart';
import 'features/guest/guest_session.dart';
import 'features/navigation/app_shell.dart';

void main() => runApp(const TimssApp());

class TimssApp extends StatefulWidget {
  const TimssApp({super.key});

  @override
  State<TimssApp> createState() => _TimssAppState();
}

class _TimssAppState extends State<TimssApp> {
  static const _guestProfile = StudentProfile(
    fullName: 'Guest',
    school: '',
    section: '',
    grade: 8,
  );

  final _studentStorage = StudentStorage();
  final _localeStorage = AppLocaleStorage();
  final _authRepository = AuthRepository();
  final _notificationsStorage = const NotificationsStorage();
  final _dailyReminder = DailyReminderService();
  ThemeMode _themeMode = ThemeMode.light;
  StudentProfile? _profile;
  bool _isGuest = false;
  bool _loading = true;
  bool _notificationsEnabled = false;
  AppLanguage _language = AppLanguage.english;

  @override
  void initState() {
    super.initState();
    _restoreProfile();
  }

  Future<void> _restoreProfile() async {
    final values = await Future.wait<Object?>([
      _studentStorage.loadProfile(),
      _localeStorage.load(),
      _notificationsStorage.loadEnabled(),
    ]);
    var savedProfile = values[0] as StudentProfile?;
    final savedLanguage = values[1] as AppLanguage;
    final savedNotifications = values[2] as bool;
    final isGuest = await const GuestSessionStorage().load();
    if (isGuest) {
      // A guest session has no backend account, so never call the profile API.
      final guestName = await const GuestSessionStorage().loadGuestName();
      savedProfile = (guestName != null && guestName.trim().isNotEmpty)
          ? StudentProfile(
              fullName: guestName.trim(),
              school: '',
              section: '',
              grade: 8,
            )
          : _guestProfile;
    } else {
      final session = await AuthSessionStorage().load();
      if (session?.role == 'student') {
        try {
          savedProfile = await const StudentRepository().fetchProfile();
          await _studentStorage.saveProfile(savedProfile);
        } catch (_) {
          // The cached data is only a fallback when the API is unavailable.
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _profile = savedProfile;
      _isGuest = isGuest;
      _language = savedLanguage;
      _notificationsEnabled = savedNotifications;
      _loading = false;
    });
    // Reconcile the daily reminder with the saved toggle and the last
    // used language (this also refreshes the copy after a reboot).
    unawaited(_syncDailyReminder());
  }

  Future<void> _syncDailyReminder() async {
    await _dailyReminder.initialize();
    await _dailyReminder.sync(
      enabled: _notificationsEnabled,
      language: _language,
    );
  }

  Future<void> _changeLanguage(AppLanguage language) async {
    await _localeStorage.save(language);
    if (mounted) setState(() => _language = language);
    // Reschedule so the next reminder uses the newly selected language.
    unawaited(_syncDailyReminder());
  }

  Future<void> _changeNotificationsEnabled(bool enabled) async {
    await _notificationsStorage.saveEnabled(enabled);
    if (!mounted) return;
    setState(() => _notificationsEnabled = enabled);
    await _dailyReminder.initialize();
    if (!mounted) return;
    final scheduled = await _dailyReminder.sync(
      enabled: enabled,
      language: _language,
    );
    // Permission denied: reflect reality instead of leaving the
    // toggle on while nothing can ever be delivered.
    if (!scheduled && _notificationsEnabled) {
      await _notificationsStorage.saveEnabled(false);
      if (mounted) setState(() => _notificationsEnabled = false);
    }
  }

  Future<void> _continueAsGuest(String guestName) async {
    await const GuestSessionStorage().enable(guestName);
    // A stale token from an earlier session must not leak into guest mode.
    await _authRepository.logout();
    if (!mounted) return;
    setState(() {
      _isGuest = true;
      _profile = StudentProfile(
        fullName: guestName,
        school: '',
        section: '',
        grade: 8,
      );
    });
  }

  Future<void> _saveProfile(StudentProfile profile) async {
    await _studentStorage.saveProfile(profile);
    await const GuestSessionStorage().clear();
    await const GuestResultsStore().clear();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _isGuest = false;
    });
  }

  Future<void> _registerAndSaveProfile(
    StudentProfile profile,
    String password,
  ) async {
    await _authRepository.registerStudent(
      fullName: profile.fullName,
      password: password,
      school: profile.school,
      section: profile.section,
      grade: profile.grade,
    );
    await _saveProfile(await const StudentRepository().fetchProfile());
  }

  Future<void> _loginStudent(String fullName, String password) async {
    await _authRepository.loginStudent(fullName: fullName, password: password);
    await _saveProfile(await const StudentRepository().fetchProfile());
  }

  Future<void> _logout() async {
    await _authRepository.logout();
    await const ExamProgressStore().clearAll();
    await const GuestSessionStorage().clear();
    await const GuestResultsStore().clear();
    await _studentStorage.clearProfile();
    if (!mounted) return;
    setState(() {
      _profile = null;
      _isGuest = false;
    });
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TIMSS',
    locale: Locale(_language == AppLanguage.arabic ? 'ar' : 'en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    // MaterialApp and AppBar come from material_ui, so its localization
    // delegates must be used as well. Mixing Flutter's delegates caused the
    // Arabic rebuild to lose MaterialLocalizations.
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    themeMode: _themeMode,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    builder: (context, child) => AppLocaleScope(
      language: _language,
      onLanguageChanged: _changeLanguage,
      child: Directionality(
        textDirection: _language == AppLanguage.arabic
            ? TextDirection.rtl
            : TextDirection.ltr,
        child: child!,
      ),
    ),
    home: SafeArea(
      child: _loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _profile == null
          ? StudentSignInPage(
              onRegister: _registerAndSaveProfile,
              onLogin: _loginStudent,
              onGuest: _continueAsGuest,
            )
          : AppShell(
              studentProfile: _profile!,
              isGuest: _isGuest,
              onProfileUpdated: _saveProfile,
              onLogout: _logout,
              themeMode: _themeMode,
              onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
              notificationsEnabled: _notificationsEnabled,
              onNotificationsEnabledChanged: _changeNotificationsEnabled,
            ),
    ),
  );

  ThemeData _theme(Brightness brightness) => ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: GoogleFonts.roboto().fontFamily,
    scaffoldBackgroundColor: brightness == Brightness.dark
        ? const Color(0xFF151927)
        : const Color(0xFFF8F9FC),
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF27448F),
      brightness: brightness,
    ),
  );
}
