import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_locale.dart';

class TimssHeader extends StatelessWidget implements PreferredSizeWidget {
  const TimssHeader({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(124);

  @override
  Widget build(BuildContext context) => AppBar(
    toolbarHeight: preferredSize.height,
    backgroundColor: const Color(0xFF27448F),
    elevation: 0,
    automaticallyImplyLeading: false,
    flexibleSpace: SafeArea(
      bottom: false,
      child: Stack(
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
          Positioned(
            left: 28,
            right: 28,
            top: 90,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                localized(
                  context,
                  "We don't just plan for the future... we help build it",
                  'نحن جيل لا نخطط للمستقبل فقط ....بل شركاء في صناعته',
                ),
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
  );
}
