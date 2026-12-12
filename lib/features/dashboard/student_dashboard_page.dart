import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';

import '../../domain/student_dashboard_models.dart';
import '../shared/timss_header.dart';

/// Renders only backend-supplied dashboard values. With no [data], all
/// student fields and scores deliberately remain unavailable.
class StudentDashboardPage extends StatelessWidget {
  const StudentDashboardPage({super.key, this.data});

  final StudentDashboardData? data;

  @override
  Widget build(BuildContext context) {
    final foreground = Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : Colors.black;
    return Scaffold(
      appBar: const TimssHeader(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dashboard', style: _pageTitleStyle(foreground)),
            const SizedBox(height: 28),
            _StudentSummary(data: data?.profile),
            const SizedBox(height: 20),
            Text('Last recorded score:', style: _sectionTitleStyle(foreground)),
            const SizedBox(height: 12),
            _ScoreSection(
              title: 'Science',
              foreground: foreground,
              scores: data?.latestTopicScores ?? const [],
              topics: [
                _ScoreTopic('science-biology', 'Biology', Color(0xFFA7F3D0)),
                _ScoreTopic('science-physics', 'Physics', Color(0xFFBFDBFE)),
                _ScoreTopic(
                  'science-earth-science',
                  'Earth Science',
                  Color(0xFFFDE68A),
                ),
                _ScoreTopic(
                  'science-chemistry',
                  'Chemistry',
                  Color(0xFFDDD6FE),
                ),
              ],
            ),
            const SizedBox(height: 28),
            _ScoreSection(
              title: 'Mathematics',
              foreground: foreground,
              scores: data?.latestTopicScores ?? const [],
              topics: [
                _ScoreTopic(
                  'mathematics-numbers',
                  'Numbers',
                  Color(0xFFFECDD3),
                ),
                _ScoreTopic(
                  'mathematics-algebra',
                  'Algebra',
                  Color(0xFFFED7AA),
                ),
                _ScoreTopic(
                  'mathematics-geometry-measurement',
                  'Geometry & Measurement',
                  Color(0xFFA5F3FC),
                ),
                _ScoreTopic(
                  'mathematics-data-probability',
                  'Data & Probability',
                  Color(0xFFE9D5FF),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentSummary extends StatelessWidget {
  const _StudentSummary({this.data});
  final StudentProfile? data;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: const Color(0xFF123BCD),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StudentField(label: 'Name', value: data?.name),
        const SizedBox(height: 9),
        _StudentField(label: 'Grade', value: data?.gradeLabel),
        const SizedBox(height: 9),
        _StudentField(label: 'Section', value: data?.section),
        const SizedBox(height: 9),
        _StudentField(
          label: 'Total average',
          value: data?.totalAverage?.toString(),
        ),
      ],
    ),
  );
}

class _StudentField extends StatelessWidget {
  const _StudentField({required this.label, this.value});
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) => Text(
    '$label: ${value ?? '-'}',
    style: GoogleFonts.roboto(
      color: Colors.white,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _ScoreSection extends StatelessWidget {
  const _ScoreSection({
    required this.title,
    required this.topics,
    required this.scores,
    required this.foreground,
  });
  final String title;
  final List<_ScoreTopic> topics;
  final List<LatestTopicScore> scores;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: _subjectTitleStyle(foreground)),
      const SizedBox(height: 10),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: topics.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
        ),
        itemBuilder: (context, index) {
          final topic = topics[index];
          return _ScoreCard(topic: topic, score: _latestScoreFor(topic.id));
        },
      ),
    ],
  );

  LatestTopicScore? _latestScoreFor(String topicId) {
    final topicScores = scores.where((score) => score.topicId == topicId);
    if (topicScores.isEmpty) return null;
    return topicScores.reduce(
      (latest, score) =>
          score.completedAt.isAfter(latest.completedAt) ? score : latest,
    );
  }
}

class _ScoreTopic {
  const _ScoreTopic(this.id, this.name, this.color);
  final String id;
  final String name;
  final Color color;
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.topic, this.score});
  final _ScoreTopic topic;
  final LatestTopicScore? score;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: topic.color,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          topic.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.roboto(
            color: Colors.black,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.1,
          ),
        ),
        const Spacer(),
        Text(
          score == null ? '- / 5' : '${score!.score} / ${score!.maximumScore}',
          style: _scoreStyle,
        ),
      ],
    ),
  );
}

TextStyle _pageTitleStyle(Color color) =>
    GoogleFonts.roboto(color: color, fontSize: 34, fontWeight: FontWeight.w800);
TextStyle _sectionTitleStyle(Color color) =>
    GoogleFonts.roboto(color: color, fontSize: 20, fontWeight: FontWeight.w800);
TextStyle _subjectTitleStyle(Color color) =>
    GoogleFonts.roboto(color: color, fontSize: 17, fontWeight: FontWeight.w600);
final _scoreStyle = GoogleFonts.roboto(
  color: Colors.black,
  fontSize: 20,
  fontWeight: FontWeight.w500,
);
