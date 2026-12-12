import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';

import 'features/auth/student_profile.dart';
import 'features/auth/student_sign_in_page.dart';
import 'features/auth/student_storage.dart';
import 'features/navigation/app_shell.dart';

void main() => runApp(const TimssApp());

class TimssApp extends StatefulWidget {
  const TimssApp({super.key});

  @override
  State<TimssApp> createState() => _TimssAppState();
}

class _TimssAppState extends State<TimssApp> {
  final _studentStorage = StudentStorage();
  ThemeMode _themeMode = ThemeMode.light;
  StudentProfile? _profile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restoreProfile();
  }

  Future<void> _restoreProfile() async {
    final savedProfile = await _studentStorage.loadProfile();
    if (!mounted) return;
    setState(() {
      _profile = savedProfile;
      _loading = false;
    });
  }

  Future<void> _saveProfile(StudentProfile profile) async {
    await _studentStorage.saveProfile(profile);
    if (!mounted) return;
    setState(() => _profile = profile);
  }

  Future<void> _logout() async {
    await _studentStorage.clearProfile();
    if (!mounted) return;
    setState(() => _profile = null);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TIMSS',
    debugShowCheckedModeBanner: false,
    themeMode: _themeMode,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: SafeArea(
      child: _loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _profile == null
          ? StudentSignInPage(onContinue: _saveProfile)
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
