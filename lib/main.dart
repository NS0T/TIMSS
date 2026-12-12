import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'features/navigation/app_shell.dart';

void main() => runApp(const TimssApp());

class TimssApp extends StatefulWidget {
  const TimssApp({super.key});

  @override
  State<TimssApp> createState() => _TimssAppState();
}

class _TimssAppState extends State<TimssApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TIMSS',
    debugShowCheckedModeBanner: false,
    themeMode: _themeMode,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: SafeArea(
      child: AppShell(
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
