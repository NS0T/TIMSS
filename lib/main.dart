import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/app_locale.dart';
import 'features/auth/auth_repository.dart';
import 'features/auth/student_profile.dart';
import 'features/auth/student_sign_in_page.dart';
import 'features/auth/student_storage.dart';
import 'features/auth/auth_session.dart';
import 'features/auth/student_repository.dart';
import 'features/navigation/app_shell.dart';

void main() => runApp(const TimssApp());

class TimssApp extends StatefulWidget {
  const TimssApp({super.key});

  @override
  State<TimssApp> createState() => _TimssAppState();
}

class _TimssAppState extends State<TimssApp> {
  final _studentStorage = StudentStorage();
  final _localeStorage = AppLocaleStorage();
  final _authRepository = AuthRepository();
  ThemeMode _themeMode = ThemeMode.light;
  StudentProfile? _profile;
  bool _loading = true;
  AppLanguage _language = AppLanguage.english;

  @override
  void initState() {
    super.initState();
    _restoreProfile();
  }

  Future<void> _restoreProfile() async {
    final values = await Future.wait([
      _studentStorage.loadProfile(),
      _localeStorage.load(),
    ]);
    var savedProfile = values[0] as StudentProfile?;
    final savedLanguage = values[1] as AppLanguage;
    final session = await AuthSessionStorage().load();
    if (session?.role == 'student') {
      try {
        savedProfile = await const StudentRepository().fetchProfile();
        await _studentStorage.saveProfile(savedProfile);
      } catch (_) {
        // The cached data is only a fallback when the API is unavailable.
      }
    }
    if (!mounted) return;
    setState(() {
      _profile = savedProfile;
      _language = savedLanguage;
      _loading = false;
    });
  }

  Future<void> _changeLanguage(AppLanguage language) async {
    await _localeStorage.save(language);
    if (mounted) setState(() => _language = language);
  }

  Future<void> _saveProfile(StudentProfile profile) async {
    await _studentStorage.saveProfile(profile);
    if (!mounted) return;
    setState(() => _profile = profile);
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
    await _studentStorage.clearProfile();
    if (!mounted) return;
    setState(() => _profile = null);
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
            )
          : AppShell(
              studentProfile: _profile!,
              onProfileUpdated: _saveProfile,
              onLogout: _logout,
              themeMode: _themeMode,
              onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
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
