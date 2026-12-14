import 'package:google_fonts/google_fonts.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:iconify_flutter/icons/lucide.dart';
import 'package:iconify_flutter/icons/mdi.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_locale.dart';
import '../../domain/exam_models.dart';
import '../../domain/student_progress.dart';
import '../exam/exam_instructions_page.dart';
import '../exam/exam_page.dart' show ExamRepository;
import '../progress/progress_cards.dart';
import '../progress/student_progress_loader.dart';
import '../shared/timss_header.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.onExamSubmitted,
    this.repository,
    this.isGuest = false,
    this.showCountdown = true,
    this.revision = 0,
    this.progressLoader,
    this.onGoHome,
    this.onGoToDashboard,
  });

  final VoidCallback? onExamSubmitted;
  final ExamRepository? repository;
  final bool isGuest;
  final bool showCountdown;

  /// Incremented by the shell after a finished exam so the journey
  /// card re-reads the saved progress.
  final int revision;
  final StudentProgressLoader? progressLoader;
  final VoidCallback? onGoHome;
  final VoidCallback? onGoToDashboard;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<StudentProgress> _progressFuture;

  StudentProgressLoader get _loader =>
      widget.progressLoader ??
      defaultStudentProgressLoader(isGuest: widget.isGuest);

  @override
  void initState() {
    super.initState();
    _progressFuture = _loader();
  }

  @override
  void didUpdateWidget(HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision ||
        oldWidget.isGuest != widget.isGuest) {
      _progressFuture = _loader();
    }
  }

  void _reloadProgress() {
    setState(() => _progressFuture = _loader());
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      appBar: const TimssHeader(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 22, 14, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('home'), style: _titleStyle(44, textColor)),
            const SizedBox(height: 20),
            FutureBuilder<StudentProgress>(
              future: _progressFuture,
              builder: (context, snapshot) => JourneyCard(
                loading: snapshot.connectionState != ConnectionState.done,
                error: snapshot.hasError ? snapshot.error : null,
                progress: snapshot.data,
                onRetry: _reloadProgress,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              localized(
                context,
                '4th Grade',
                '\u0627\u0644\u0635\u0641 \u0627\u0644\u0631\u0627\u0628\u0639',
              ),
              style: _titleStyle(29, textColor),
            ),
            const SizedBox(height: 10),
            Row(
              children: const [
                Expanded(child: _UnavailableTopicCard('Earth Science', _earth)),
                SizedBox(width: 10),
                Expanded(
                  child: _UnavailableTopicCard('Physical Science', _atom),
                ),
                SizedBox(width: 10),
                Expanded(child: _UnavailableTopicCard('Biology', _biology)),
              ],
            ),
            const SizedBox(height: 12),
            const _UnavailableFullExam(),
            const SizedBox(height: 34),
            Text(
              localized(
                context,
                '8th Grade',
                '\u0627\u0644\u0635\u0641 \u0627\u0644\u062b\u0627\u0645\u0646',
              ),
              style: _titleStyle(29, textColor),
            ),
            const SizedBox(height: 16),
            _SectionTitle(
              localized(
                context,
                'Science',
                '\u0627\u0644\u0639\u0644\u0648\u0645',
              ),
            ),
            const SizedBox(height: 10),
            _topicSlider(context, science, const [
              ('Biology', _biology, Color(0xFFA7F3D0)),
              ('Physics', _physics, Color(0xFFBFDBFE)),
              ('Earth Science', _earth, Color(0xFFFDE68A)),
              ('Chemistry', _chemistry, Color(0xFFDDD6FE)),
            ]),
            const SizedBox(height: 22),
            _SectionTitle(
              localized(
                context,
                'Mathematics',
                '\u0627\u0644\u0631\u064a\u0627\u0636\u064a\u0627\u062a',
              ),
            ),
            const SizedBox(height: 10),
            _topicSlider(context, mathematics, const [
              ('Numbers', _numbers, Color(0xFFFECDD3)),
              ('Algebra', _algebra, Color(0xFFFED7AA)),
              ('Geometry & Measurement', _geometry, Color(0xFFA5F3FC)),
              ('Data & Probability', _data, Color(0xFFE9D5FF)),
            ]),
            const SizedBox(height: 18),
            _FullGradeEightExamCard(
              onTap: () => _openExam(
                context,
                const ExamDefinition(
                  id: 'grade-8-full',
                  title: 'Grade 8 Full Exam',
                  grade: gradeEight,
                  kind: ExamKind.fullGrade,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topicSlider(
    BuildContext context,
    Subject subject,
    List<(String, String, Color)> topics,
  ) {
    return SizedBox(
      height: 172,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: topics.length,
        padding: const EdgeInsets.only(right: 14),
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final item = topics[index];
          final topic = Topic(
            id: '${subject.id}-${item.$1.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}',
            name: item.$1,
            subjectId: subject.id,
          );
          return _GradeEightTopicCard(
            title: item.$1,
            icon: item.$2,
            color: item.$3,
            onTap: () => _openExam(
              context,
              ExamDefinition(
                id: '${topic.id}-exam',
                title: '${topic.name} Exam',
                grade: gradeEight,
                kind: ExamKind.topic,
                subject: subject,
                topic: topic,
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openExam(BuildContext context, ExamDefinition exam) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExamInstructionsPage(
          exam: exam,
          repository: widget.repository,
          isGuest: widget.isGuest,
          showCountdown: widget.showCountdown,
          onExamSubmitted: widget.onExamSubmitted,
          progressLoader: _loader,
          onGoHome: widget.onGoHome,
          onGoToDashboard: widget.onGoToDashboard,
        ),
      ),
    );
    // Returning from the exam flow: re-read the saved progress so the
    // journey card matches the attempt that was just stored.
    if (mounted) _reloadProgress();
  }

  TextStyle _titleStyle(double size, Color color) => GoogleFonts.roboto(
    color: color,
    fontSize: size,
    fontWeight: FontWeight.w800,
    height: 1,
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: GoogleFonts.roboto(
      color: Theme.of(context).colorScheme.onSurface,
      fontSize: 22,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _GradeEightTopicCard extends StatelessWidget {
  const _GradeEightTopicCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(28),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: Container(
        width: 165,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(28)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 30,
              height: 30,
              child: Iconify(icon, size: 30, color: Colors.black),
            ),
            const Spacer(),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.roboto(
                color: Colors.black,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '5 Questions',
              style: GoogleFonts.roboto(
                color: const Color(0xFF4C5567),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _FullGradeEightExamCard extends StatelessWidget {
  const _FullGradeEightExamCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF062273),
    borderRadius: BorderRadius.circular(30),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Full exam',
              style: GoogleFonts.roboto(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'An exam from all Grade 8th Science & Math topics',
              style: GoogleFonts.roboto(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF062273),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Start exam  →'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _UnavailableTopicCard extends StatelessWidget {
  const _UnavailableTopicCard(this.title, this.icon);
  final String title;
  final String icon;

  @override
  Widget build(BuildContext context) => Container(
    height: 170,
    padding: const EdgeInsets.fromLTRB(8, 15, 8, 14),
    decoration: BoxDecoration(
      color: const Color(0xFFF9FAFC),
      border: Border.all(color: const Color(0xFFD2D7E0)),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      children: [
        _IconCircle(icon: icon),
        const Spacer(),
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.roboto(
            color: const Color(0xFF687388),
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),
        const _UnavailableLabel(),
      ],
    ),
  );
}

class _UnavailableFullExam extends StatelessWidget {
  const _UnavailableFullExam();
  @override
  Widget build(BuildContext context) => Container(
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
              Text('Full exam', style: _unavailableTitle),
              const SizedBox(height: 5),
              Text('All Grade 4 Science topics', style: _unavailableSubtitle),
            ],
          ),
        ),
        const _UnavailableLabel(),
      ],
    ),
  );
}

class _IconCircle extends StatelessWidget {
  const _IconCircle({required this.icon});
  final String icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 52,
    height: 52,
    padding: const EdgeInsets.all(13),
    decoration: const BoxDecoration(
      color: Color(0xFFE9ECF2),
      shape: BoxShape.circle,
    ),
    child: Iconify(icon, size: 26, color: const Color(0xFF9AA4B5)),
  );
}

class _UnavailableLabel extends StatelessWidget {
  const _UnavailableLabel();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xFFE9ECF2),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Text(
      'Currently unavailable',
      textAlign: TextAlign.center,
      style: GoogleFonts.roboto(color: const Color(0xFF687388), fontSize: 11),
    ),
  );
}

final _unavailableTitle = GoogleFonts.roboto(
  color: const Color(0xFF687388),
  fontSize: 20,
  fontWeight: FontWeight.w700,
);
final _unavailableSubtitle = GoogleFonts.roboto(
  color: const Color(0xFF9BA5B5),
  fontSize: 14,
);

const _earth = Lucide.globe;
const _atom =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><g fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"><circle cx="12" cy="12" r="1"/><path d="M20.2 20.2c2.04-2.03.02-7.36-4.5-11.9c-4.54-4.52-9.87-6.54-11.9-4.5c-2.04 2.03-.02 7.36 4.5 11.9c4.54 4.52 9.87 6.54 11.9 4.5"/><path d="M15.7 15.7c4.52-4.54 6.54-9.87 4.5-11.9c-2.03-2.04-7.36-.02-11.9 4.5c-4.52 4.54-6.54 9.87-4.5 11.9c2.03 2.04 7.36.02 11.9-4.5"/></g></svg>';
const _biology =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="m10 16l1.5 1.5M14 8l-1.5-1.5M15 2c-1.798 1.998-2.518 3.995-2.807 5.993M16.5 10.5l1 1M17 6l-2.891-2.891M2 15c6.667-6 13.333 0 20-6m-2 0l.891.891M3.109 14.109L4 15m2.5-2.5l1 1M7 18l2.891 2.891M9 22c1.798-1.998 2.518-3.995 2.807-5.993"/></svg>';
const _physics =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><g fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"><circle cx="12" cy="12" r="3"/><circle cx="19" cy="5" r="2"/><circle cx="5" cy="19" r="2"/><path d="M10.4 21.9a10 10 0 0 0 9.941-15.416M13.5 2.1a10 10 0 0 0-9.841 15.416"/></g></svg>';
const _chemistry = Lucide.flask_conical;
const _numbers =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><g fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"><rect width="4" height="6" x="14" y="14" rx="2"/><rect width="4" height="6" x="6" y="4" rx="2"/><path d="M6 20h4m4-10h4M6 14h2v6m6-16h2v6"/></g></svg>';
const _algebra =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M8 21s-4-3-4-9s4-9 4-9m8 0s4 3 4 9s-4 9-4 9M15 9l-6 6m0-6l6 6"/></svg>';
const _geometry =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><g fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"><path d="M8.3 10a.7.7 0 0 1-.626-1.079L11.4 3a.7.7 0 0 1 1.198-.043L16.3 8.9a.7.7 0 0 1-.572 1.1Z"/><rect width="7" height="7" x="3" y="14" rx="1"/><circle cx="17.5" cy="17.5" r="3.5"/></g></svg>';
const _data = Mdi.database;
