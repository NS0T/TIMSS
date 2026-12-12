import 'package:google_fonts/google_fonts.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:flutter/material.dart';

import '../../domain/exam_models.dart';
import '../exam/exam_instructions_page.dart';
import '../shared/timss_header.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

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
            Text('Home', style: _titleStyle(44, textColor)),
            const SizedBox(height: 28),
            Text('4th Grade', style: _titleStyle(29, textColor)),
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
            Text('8th Grade', style: _titleStyle(29, textColor)),
            const SizedBox(height: 16),
            const _SectionTitle('Science'),
            const SizedBox(height: 10),
            _topicSlider(context, science, const [
              ('Biology', _biology, Color(0xFFA7F3D0)),
              ('Physics', _physics, Color(0xFFBFDBFE)),
              ('Earth Science', _earth, Color(0xFFFDE68A)),
              ('Chemistry', _chemistry, Color(0xFFDDD6FE)),
            ]),
            const SizedBox(height: 22),
            const _SectionTitle('Mathematics'),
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
      height: 150,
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

  void _openExam(BuildContext context, ExamDefinition exam) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ExamInstructionsPage(exam: exam)),
    );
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
              width: 38,
              height: 38,
              child: Iconify(icon.replaceAll('#9AA4B5', '#000000')),
            ),
            const Spacer(),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.roboto(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '5 Questions',
              style: GoogleFonts.roboto(
                color: const Color(0xFF4C5567),
                fontSize: 15,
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
    child: Iconify(icon),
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

const _earth =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#9AA4B5" stroke-width="1.8"><circle cx="12" cy="12" r="9"/><path d="m4 13 4-1 2-4 4 1 2 4-2 3-1 4-4-1-1-3z"/></svg>';
const _atom =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#9AA4B5" stroke-width="1.8"><circle cx="12" cy="12" r="1.5" fill="#9AA4B5"/><ellipse cx="12" cy="12" rx="9" ry="3.8"/><ellipse cx="12" cy="12" rx="9" ry="3.8" transform="rotate(60 12 12)"/><ellipse cx="12" cy="12" rx="9" ry="3.8" transform="rotate(120 12 12)"/></svg>';
const _biology =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#9AA4B5" stroke-width="1.8"><path d="M5 20c3-9 8-12 15-16M8 16c1-4 0-7-2-9M12 12c3 1 5 0 7-2"/></svg>';
const _physics =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#9AA4B5" stroke-width="1.8"><path d="M12 3v18M4 8h16M7 8l5-5 5 5M7 8l5 5 5-5"/></svg>';
const _chemistry =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#9AA4B5" stroke-width="1.8"><path d="M9 3h6M10 3v6l-5 8a3 3 0 0 0 3 4h8a3 3 0 0 0 3-4l-5-8V3"/><path d="M7 16h10"/></svg>';
const _numbers =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#9AA4B5" stroke-width="1.8"><circle cx="12" cy="12" r="9"/><path d="M10 8h2v8M9 16h6"/></svg>';
const _algebra =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#9AA4B5" stroke-width="1.8"><path d="M5 7h14M5 17h14M9 4l6 16M15 4 9 20"/></svg>';
const _geometry =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#9AA4B5" stroke-width="1.8"><path d="m4 19 8-14 8 14z"/><path d="M4 19h16"/></svg>';
const _data =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#9AA4B5" stroke-width="1.8"><path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/></svg>';
