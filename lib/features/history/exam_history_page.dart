import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/exam_history_models.dart';
import '../shared/timss_header.dart';
import '../auth/student_repository.dart';

/// A history entry is rendered once per attempt. Retaking an exam never
/// overwrites an earlier card in this view.
class ExamHistoryPage extends StatefulWidget {
  const ExamHistoryPage({
    super.key,
    this.data,
    this.repository = const StudentRepository(),
    this.revision = 0,
  });

  final ExamHistoryData? data;
  final StudentRepository repository;

  /// Incremented by the shell after a finished exam so the page re-fetches.
  final int revision;

  @override
  State<ExamHistoryPage> createState() => _ExamHistoryPageState();
}

class _ExamHistoryPageState extends State<ExamHistoryPage> {
  late Future<ExamHistoryData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(ExamHistoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision ||
        oldWidget.data != widget.data) {
      _future = _load();
    }
  }

  Future<ExamHistoryData> _load() => widget.data == null
      ? widget.repository.history()
      : Future.value(widget.data!);

  @override
  Widget build(BuildContext context) {
    final foreground = Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : Colors.black;
    return Scaffold(
      appBar: const TimssHeader(),
      body: FutureBuilder<ExamHistoryData>(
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
                  'Could not load history: ${snapshot.error.toString().replaceFirst('Exception: ', '')}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final loaded = snapshot.data;
          final attempts = List<ExamHistoryEntry>.of(
            loaded?.attempts ?? const [],
          )..sort((a, b) => b.completedAt.compareTo(a.completedAt));
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('History', style: _pageTitleStyle(foreground)),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'Total exams taken:',
                        value: loaded?.totalExamsTaken.toString() ?? '-',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        label: 'Average Score:',
                        value: loaded?.averageScore?.toStringAsFixed(1) ?? '-',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                if (attempts.isEmpty)
                  const _EmptyHistoryPanel()
                else
                  _AttemptList(attempts: attempts),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    height: 78,
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFF1200DB),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.roboto(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: GoogleFonts.roboto(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class _EmptyHistoryPanel extends StatelessWidget {
  const _EmptyHistoryPanel();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    height: 430,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFFD9D9D9),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Text(
      'Exams History',
      style: GoogleFonts.roboto(
        color: Colors.black,
        fontSize: 30,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _AttemptList extends StatelessWidget {
  const _AttemptList({required this.attempts});
  final List<ExamHistoryEntry> attempts;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Exams History', style: _historyTitleStyle),
      const SizedBox(height: 12),
      ...attempts.map(
        (attempt) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _AttemptCard(attempt: attempt),
        ),
      ),
    ],
  );
}

class _AttemptCard extends StatelessWidget {
  const _AttemptCard({required this.attempt});
  final ExamHistoryEntry attempt;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFD2D7E0)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(attempt.examTitle, style: _historyTitleStyle),
              const SizedBox(height: 4),
              Text(
                '${attempt.gradeLabel} • ${_dateLabel(attempt.completedAt)}',
                style: _detailStyle,
              ),
            ],
          ),
        ),
        Text(
          '${_formatScore(attempt.score)} / ${_formatScore(attempt.maximumScore)}',
          textDirection: TextDirection.ltr,
          style: _scoreStyle,
        ),
      ],
    ),
  );

  String _dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

TextStyle _pageTitleStyle(Color color) =>
    GoogleFonts.roboto(color: color, fontSize: 34, fontWeight: FontWeight.w800);
final _historyTitleStyle = GoogleFonts.roboto(
  color: Colors.black,
  fontSize: 18,
  fontWeight: FontWeight.w700,
);
final _detailStyle = GoogleFonts.roboto(
  color: const Color(0xFF687388),
  fontSize: 13,
);
final _scoreStyle = GoogleFonts.roboto(
  color: const Color(0xFF062273),
  fontSize: 20,
  fontWeight: FontWeight.w800,
);

String _formatScore(num value) =>
    value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
