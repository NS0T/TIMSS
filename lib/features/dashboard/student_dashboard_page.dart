import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_locale.dart';
import '../../domain/student_dashboard_models.dart';
import '../../domain/student_progress.dart';
import '../guest/guest_results_store.dart';
import '../progress/progress_cards.dart';
import '../progress/student_progress_loader.dart';
import '../shared/timss_header.dart';
import '../auth/student_repository.dart';
import 'full_exam_result_page.dart';

/// Renders only backend-supplied dashboard values. With no [data], all
/// student fields and scores deliberately remain unavailable.
class StudentDashboardPage extends StatefulWidget {
  const StudentDashboardPage({
    super.key,
    this.data,
    this.repository = const StudentRepository(),
    this.revision = 0,
    this.isGuest = false,
    this.guestName,
    this.progressLoader,
  });

  final StudentDashboardData? data;
  final StudentRepository repository;

  /// Incremented by the shell after a finished exam so the page re-fetches.
  final int revision;

  /// Guest results live only on this device, so they are read from
  /// [GuestResultsStore] instead of the student API.
  final bool isGuest;

  /// Name the guest entered on the sign-in page, shown instead of the
  /// generic guest label. Falls back to that label when empty.
  final String? guestName;

  /// Loads the saved progress for the achievements card. When omitted
  /// it is derived from [data] if present, else read from the same
  /// saved attempts the home journey card uses.
  final StudentProgressLoader? progressLoader;

  @override
  State<StudentDashboardPage> createState() => _StudentDashboardPageState();
}

class _StudentDashboardPageState extends State<StudentDashboardPage> {
  late Future<StudentDashboardData> _future;
  late Future<StudentProgress> _progressFuture;

  @override
  void initState() {
    super.initState();
    _future = _load();
    _progressFuture = _loadProgress();
  }

  @override
  void didUpdateWidget(StudentDashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision ||
        oldWidget.data != widget.data) {
      _future = _load();
      _progressFuture = _loadProgress();
    }
  }

  Future<StudentProgress> _loadProgress() {
    if (widget.progressLoader != null) return widget.progressLoader!();
    final data = widget.data;
    if (data != null) {
      return Future.value(
        StudentProgress.fromAttemptTitles([
          for (final score in data.latestTopicScores) score.topicId,
          if (data.latestFullExam != null) data.latestFullExam!.title,
        ]),
      );
    }
    return defaultStudentProgressLoader(isGuest: widget.isGuest)();
  }

  void _reloadProgress() {
    setState(() => _progressFuture = _loadProgress());
  }

  Future<StudentDashboardData> _load() {
    if (widget.data != null) return Future.value(widget.data!);
    if (widget.isGuest) return const GuestResultsStore().dashboard();
    return widget.repository.dashboard();
  }

  @override
  Widget build(BuildContext context) {
    final foreground = Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : Colors.black;
    return Scaffold(
      appBar: const TimssHeader(),
      body: FutureBuilder<StudentDashboardData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load dashboard: ${snapshot.error.toString().replaceFirst('Exception: ', '')}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final loaded = snapshot.data;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dashboard', style: _pageTitleStyle(foreground)),
                const SizedBox(height: 28),
                _StudentSummary(
                  data: loaded?.profile,
                  nameOverride: widget.isGuest
                      ? ((widget.guestName != null &&
                                widget.guestName!.trim().isNotEmpty)
                            ? widget.guestName!.trim()
                            : context.tr('guest'))
                      : null,
                ),
                const SizedBox(height: 20),
                FutureBuilder<StudentProgress>(
                  future: _progressFuture,
                  builder: (context, snapshot) => AchievementsCard(
                    loading: snapshot.connectionState != ConnectionState.done,
                    error: snapshot.hasError ? snapshot.error : null,
                    progress: snapshot.data,
                    onRetry: _reloadProgress,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Last recorded score:',
                  style: _sectionTitleStyle(foreground),
                ),
                const SizedBox(height: 12),
                _ScoreSection(
                  title: 'Science',
                  foreground: foreground,
                  scores: loaded?.latestTopicScores ?? const [],
                  topics: [
                    _ScoreTopic(
                      'science-biology',
                      'Biology',
                      Color(0xFFA7F3D0),
                    ),
                    _ScoreTopic(
                      'science-physics',
                      'Physics',
                      Color(0xFFBFDBFE),
                    ),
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
                  scores: loaded?.latestTopicScores ?? const [],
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
                const SizedBox(height: 28),
                _FullExamCard(result: loaded?.latestFullExam),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StudentSummary extends StatelessWidget {
  const _StudentSummary({this.data, this.nameOverride});
  final StudentProfile? data;
  final String? nameOverride;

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
        _StudentField(label: 'Name', value: nameOverride ?? data?.name),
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
          score == null
              ? '- / 5'
              : '${_format(score!.score)} / ${_format(score!.maximumScore)}',
          textDirection: TextDirection.ltr,
          style: _scoreStyle,
        ),
      ],
    ),
  );
}

class _FullExamCard extends StatelessWidget {
  const _FullExamCard({this.result});

  final FullExamResult? result;

  @override
  Widget build(BuildContext context) {
    final hasResult = result != null;
    return Material(
      color: const Color(0xFF062273),
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: hasResult
            ? () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FullExamResultPage(result: result!),
                ),
              )
            : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      localized(context, 'Full exam', 'الامتحان الشامل'),
                      style: GoogleFonts.roboto(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (hasResult)
                    const Icon(Icons.chevron_right, color: Colors.white70),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                localizedExamTitle(context, 'Grade 8 Full Exam'),
                style: GoogleFonts.roboto(color: Colors.white70, fontSize: 15),
              ),
              const SizedBox(height: 18),
              Text(
                hasResult
                    ? '${_format(result!.score)} / ${_format(result!.maximumScore)}'
                    : '—',
                textDirection: TextDirection.ltr,
                style: GoogleFonts.roboto(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                hasResult
                    ? localized(
                        context,
                        'Tap to see the subject breakdown',
                        'اضغط لعرض النتيجة حسب المادة',
                      )
                    : localized(
                        context,
                        'No full exam attempt yet',
                        'ما في محاولة للامتحان الشامل بعد',
                      ),
                style: GoogleFonts.roboto(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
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

String _format(num value) =>
    value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
