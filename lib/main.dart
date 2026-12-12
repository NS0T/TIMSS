import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'features/home/home_page.dart';

void main() => runApp(const TimssApp());

class TimssApp extends StatelessWidget {
  const TimssApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TIMSS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: GoogleFonts.roboto().fontFamily,
        scaffoldBackgroundColor: const Color(0xFFF8F9FC),
      ),
      home: const SafeArea(child: HomePage()),
    );
  }
}
