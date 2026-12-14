import 'dart:async';

import 'package:google_fonts/google_fonts.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_locale.dart';
import '../../domain/exam_models.dart';
import '../guest/guest_results_store.dart';
import '../progress/student_progress_loader.dart';
import 'exam_page.dart';
import 'exam_progress_store.dart';

class ExamInstructionsPage extends StatefulWidget {
  const ExamInstructionsPage({
    super.key,
    required this.exam,
    this.repository,
    this.onExamSubmitted,
    this.isGuest = false,
    this.showCountdown = true,
    this.progressLoader,
    this.onGoHome,
    this.onGoToDashboard,
  });
  final ExamDefinition exam;
  final ExamRepository? repository;
  final VoidCallback? onExamSubmitted;
  final bool isGuest;
  final bool showCountdown;
  final StudentProgressLoader? progressLoader;
  final VoidCallback? onGoHome;
  final VoidCallback? onGoToDashboard;

  @override
  State<ExamInstructionsPage> createState() => _ExamInstructionsPageState();
}

class _ExamInstructionsPageState extends State<ExamInstructionsPage> {
  final ExamProgressStore _progressStore = const ExamProgressStore();
  late Future<ExamData> _future;
  bool _hasSavedProgress = false;

  ExamRepository get _repository =>
      widget.repository ??
      (widget.isGuest
          ? const GuestExamRepository()
          : const ApiExamRepository());

  @override
  void initState() {
    super.initState();
    _future = _repository.getExam(widget.exam.id);
    unawaited(_refreshSavedProgress());
  }

  Future<void> _refreshSavedProgress() async {
    final saved = await _progressStore.load(widget.exam.id);
    if (!mounted) return;
    setState(() => _hasSavedProgress = saved != null);
  }

  void _retry() {
    setState(() => _future = _repository.getExam(widget.exam.id));
  }

  Future<void> _start(ExamData? data) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExamPage(
          examId: widget.exam.id,
          repository: _repository,
          initialExam: data,
          onExamSubmitted: widget.onExamSubmitted,
          showCountdown: widget.showCountdown,
          onResultRecorded: widget.isGuest
              ? (result) =>
                    const GuestResultsStore().addExam(widget.exam, result)
              : null,
          isGuest: widget.isGuest,
          progressLoader: widget.progressLoader,
          onGoHome: widget.onGoHome,
          onGoToDashboard: widget.onGoToDashboard,
        ),
      ),
    );
    if (!mounted) return;
    await _refreshSavedProgress();
    if (!mounted || _hasSavedProgress) return;
    // The attempt was submitted, so the next start should get a fresh random
    // question set instead of reusing the one fetched when the page opened.
    setState(() => _future = _repository.getExam(widget.exam.id));
  }

  @override
  Widget build(BuildContext context) => _ExamScaffold(
    title: 'Exam Instructions',
    child: FutureBuilder<ExamData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data;
        final hasQuestions = data != null && data.questions.isNotEmpty;
        if (!hasQuestions) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _InfoPanel(
                title: 'Content not available yet',
                message: 'Questions and scoring rules have not been published for this exam. This screen is a preview of the future exam flow.',
              ),
              if (_hasSavedProgress) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => _start(null),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF27448F),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Resume exam'),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextButton(onPressed: _retry, child: const Text('Try again')),
            ],
          );
        }

        final seconds = data.durationSeconds;
        final minutes = ((seconds == null || seconds <= 0 ? 600 : seconds) / 60)
            .ceil();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ExamIdentity(exam: widget.exam),
            const SizedBox(height: 24),
            const _InstructionLine('Read each question carefully.'),
            const _InstructionLine(
              'Use question navigation to review your progress.',
            ),
            _InstructionLine(
              localized(
                context,
                'You have $minutes minutes per attempt. Unfinished exams score 0.',
                'لديك $minutes دقائق لكل محاولة. الامتحان غير المكتمل يُحتسب صفرًا.',
              ),
            ),
            const _InstructionLine('Submit only when you are ready.'),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _start(data),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF27448F),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(_hasSavedProgress ? 'Resume exam' : 'Start exam'),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class ExamInterfacePage extends StatelessWidget {
  const ExamInterfacePage({super.key, required this.exam});
  final ExamDefinition exam;

  @override
  Widget build(BuildContext context) => _ExamScaffold(
    title: exam.title,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Exam interface', style: _headingStyle),
        const SizedBox(height: 18),
        const _InfoPanel(
          title: 'No questions available',
          message: 'This interface is ready for future question content. No questions, answer options, or student responses are shown at this time.',
        ),
        const SizedBox(height: 22),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => QuestionNavigationPage(exam: exam),
            ),
          ),
          icon: SizedBox(width: 20, height: 20, child: Iconify(_gridIcon)),
          label: const Text('Question navigation'),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SubmitExamConfirmationPage(exam: exam),
              ),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF27448F),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Submit exam'),
          ),
        ),
      ],
    ),
  );
}

class QuestionNavigationPage extends StatelessWidget {
  const QuestionNavigationPage({super.key, required this.exam});
  final ExamDefinition exam;

  @override
  Widget build(BuildContext context) => _ExamScaffold(
    title: 'Question Navigation',
    child: const _InfoPanel(
      title: 'Question list unavailable',
      message: 'Question navigation will appear here once the selected exam has published questions. No question count or content has been created.',
    ),
  );
}

class SubmitExamConfirmationPage extends StatelessWidget {
  const SubmitExamConfirmationPage({super.key, required this.exam});
  final ExamDefinition exam;

  @override
  Widget build(BuildContext context) => _ExamScaffold(
    title: 'Submit Exam',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _InfoPanel(
          title: 'Submission is not available',
          message: 'There is no published exam content or answer data to submit. This confirmation screen is prepared for future integration.',
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => ResultsPage(exam: exam)),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF27448F),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('View results screen'),
          ),
        ),
      ],
    ),
  );
}

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key, required this.exam});
  final ExamDefinition exam;

  @override
  Widget build(BuildContext context) => _ExamScaffold(
    title: 'Results',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ExamIdentity(exam: exam),
        const SizedBox(height: 24),
        const _InfoPanel(
          title: 'Results unavailable',
          message: 'No attempt was created and no score was calculated. Results will be displayed here when scoring requirements and live exam data are available.',
        ),
        const SizedBox(height: 28),
        TextButton(
          onPressed: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
          child: const Text('Return to Home'),
        ),
      ],
    ),
  );
}

class _ExamScaffold extends StatelessWidget {
  const _ExamScaffold({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: const Color(0xFF27448F),
      foregroundColor: Colors.white,
      centerTitle: true,
      title: Text(
        title,
        style: GoogleFonts.roboto(fontWeight: FontWeight.w700),
      ),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: child,
      ),
    ),
  );
}

class _ExamIdentity extends StatelessWidget {
  const _ExamIdentity({required this.exam});
  final ExamDefinition exam;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFD2D7E0)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(exam.grade.label, style: _eyebrowStyle),
        const SizedBox(height: 5),
        Text(exam.title, style: _headingStyle),
        if (exam.subject != null) ...[
          const SizedBox(height: 5),
          Text(exam.subject!.name, style: _bodyStyle),
        ],
      ],
    ),
  );
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFFEFF3FB),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFC6D2EA)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 24, height: 24, child: Iconify(_infoIcon)),
        const SizedBox(height: 10),
        Text(title, style: _headingStyle),
        const SizedBox(height: 7),
        Text(message, style: _bodyStyle),
      ],
    ),
  );
}

class _InstructionLine extends StatelessWidget {
  const _InstructionLine(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 20, height: 20, child: Iconify(_checkIcon)),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: _bodyStyle)),
      ],
    ),
  );
}

final _headingStyle = GoogleFonts.roboto(
  color: const Color(0xFF263C71),
  fontSize: 22,
  fontWeight: FontWeight.w700,
);
final _eyebrowStyle = GoogleFonts.roboto(
  color: const Color(0xFF60708C),
  fontSize: 14,
  fontWeight: FontWeight.w600,
);
final _bodyStyle = GoogleFonts.roboto(
  color: const Color(0xFF60708C),
  fontSize: 15,
  height: 1.45,
);

const _gridIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#27448F" stroke-width="1.8"><rect x="4" y="4" width="6" height="6" rx="1"/><rect x="14" y="4" width="6" height="6" rx="1"/><rect x="4" y="14" width="6" height="6" rx="1"/><rect x="14" y="14" width="6" height="6" rx="1"/></svg>';
const _infoIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#27448F" stroke-width="1.8"><circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/></svg>';
const _checkIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#27448F" stroke-width="1.8"><circle cx="12" cy="12" r="9"/><path d="m8 12 2.5 2.5L16 9"/></svg>';
