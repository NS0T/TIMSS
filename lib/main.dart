import 'package:google_fonts/google_fonts.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyWidget());
}

class MyWidget extends StatelessWidget {
  const MyWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: GoogleFonts.roboto().fontFamily,
      ),
      home: SafeArea(
        child: Scaffold(
          appBar: AppBar(
            toolbarHeight: 124,
            backgroundColor: const Color(0xFF27448F),
            elevation: 0,
            automaticallyImplyLeading: false,
            titleSpacing: 0,
            title: const SizedBox.shrink(),
            flexibleSpace: Stack(
              children: [
                Positioned(
                  left: -3,
                  top: 2,
                  width: 84,
                  height: 84,
                  child: Image.asset('images/pearson.png', fit: BoxFit.contain),
                ),
                Positioned(
                  top: 35,
                  left: 100,
                  right: 100,
                  child: Text(
                    'TIMSS',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.roboto(
                      color: Colors.white,
                      fontSize: 58,
                      fontWeight: FontWeight.bold,
                      height: 1,
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 3,
                  width: 72,
                  height: 72,
                  child: Image.asset('images/school.png', fit: BoxFit.contain),
                ),
                // English version — keep separate from the future Arabic version.
                Positioned(
                  left: 28,
                  right: 28,
                  top: 90,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      "We don't just plan for the future... we help build it",
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: GoogleFonts.roboto(
                        color: Colors.white,
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 20, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Home',
                  style: GoogleFonts.roboto(
                    color: Colors.black,
                    fontSize: 46,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  '4th Grade',
                  style: GoogleFonts.roboto(
                    color: Colors.black,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _subjectCard('Earth Science', _earthIcon)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _subjectCard('Physical Science', _atomIcon),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _subjectCard('Biology', _biologyIcon)),
                  ],
                ),
                const SizedBox(height: 14),
                _fullExamCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _subjectCard(String title, String icon) {
    return Container(
      height: 170,
      padding: const EdgeInsets.fromLTRB(8, 15, 8, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFC),
        border: Border.all(color: const Color(0xFFD2D7E0)),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: Color(0xFFE9ECF2),
              shape: BoxShape.circle,
            ),
            child: Iconify(icon),
          ),
          const Spacer(),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.roboto(
              color: const Color(0xFF687388),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          const _UnavailableLabel(),
        ],
      ),
    );
  }

  Widget _fullExamCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFC),
        border: Border.all(color: const Color(0xFFD2D7E0)),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Full exam',
                  style: GoogleFonts.roboto(
                    color: const Color(0xFF687388),
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'All Grade 4 Science topics',
                  style: GoogleFonts.roboto(
                    color: const Color(0xFF9BA5B5),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const _UnavailableLabel(),
        ],
      ),
    );
  }
}

class _UnavailableLabel extends StatelessWidget {
  const _UnavailableLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFE9ECF2),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        'Currently unavailable',
        textAlign: TextAlign.center,
        style: GoogleFonts.roboto(
          color: const Color(0xFF687388),
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

const _earthIcon =
    '''<svg viewBox="0 0 24 24" fill="none" stroke="#9AA4B5" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M3.5 13.5l4-1.5 2-4 4 1 2 4-2 3-1 4-4-1-1-3z"/></svg>''';
const _atomIcon =
    '''<svg viewBox="0 0 24 24" fill="none" stroke="#9AA4B5" stroke-width="1.8" stroke-linecap="round"><circle cx="12" cy="12" r="1.5" fill="#9AA4B5"/><ellipse cx="12" cy="12" rx="9" ry="3.8"/><ellipse cx="12" cy="12" rx="9" ry="3.8" transform="rotate(60 12 12)"/><ellipse cx="12" cy="12" rx="9" ry="3.8" transform="rotate(120 12 12)"/></svg>''';
const _biologyIcon =
    '''<svg viewBox="0 0 24 24" fill="none" stroke="#9AA4B5" stroke-width="1.8" stroke-linecap="round"><path d="M8 21c0-5 2-8 7-10 3-1 3-4 3-6"/><path d="M5 17c0-4-2-6-3-7"/><path d="M12 12c-1-3 0-6 3-8"/><path d="M15 8c2 1 4 1 6 0"/></svg>''';
