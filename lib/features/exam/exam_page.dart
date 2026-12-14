import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import '../../core/network/api_config.dart';
import '../../core/localization/app_locale.dart';
import '../auth/auth_repository.dart';
import '../../domain/exam_question_models.dart';
import '../../domain/exam_review_models.dart';
import '../../domain/student_dashboard_models.dart';
import '../../domain/student_progress.dart';
import '../progress/progress_cards.dart';
import '../progress/student_progress_loader.dart';
import '../shared/timss_header.dart';
import 'exam_progress_store.dart';
import 'exam_review_page.dart';
import 'question_renderer.dart';

abstract interface class ExamRepository {
  Future<ExamData> getExam(String examId);
  Future<ExamResult> submitExam(String examId, List<Answer> answers);

  /// Records a zero-score attempt when the countdown ends before the exam is
  /// completed. [questionIds] are the questions shown in the attempt so the
  /// recorded total matches the exam the student actually saw.
  Future<ExamResult> timeoutExam(String examId, List<String> questionIds);

  /// Loads the answer review for an existing submitted attempt.
  Future<ExamReview> getReview(String attemptId);
}

class ApiExamRepository implements ExamRepository {
  const ApiExamRepository();

  Future<dynamic> _request(String method, String path, [Object? body]) async {
    final token = await AuthRepository().accessToken();
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final response = method == 'GET'
        ? await http
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 15))
        : await http
              .post(uri, headers: headers, body: jsonEncode(body))
              .timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Server error ${response.statusCode}');
    }
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  @override
  Future<ExamData> getExam(String examId) async => ExamData.fromJson(
    await _request('GET', '/api/student/exams/$examId') as Map<String, dynamic>,
  );

  @override
  Future<ExamResult> submitExam(String examId, List<Answer> answers) async {
    final data = await _request('POST', '/api/student/exams/$examId/submit', {
      'answers': answers.map((answer) => answer.toJson()).toList(),
    });
    return ExamResult.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<ExamResult> timeoutExam(
    String examId,
    List<String> questionIds,
  ) async {
    final data = await _request(
      'POST',
      '/api/student/exams/$examId/timeout',
      <String, dynamic>{'question_ids': questionIds},
    );
    return ExamResult.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<ExamReview> getReview(String attemptId) async {
    final data = await _request(
      'GET',
      '/api/student/attempts/$attemptId/review',
    );
    return ExamReview.fromJson(data as Map<String, dynamic>);
  }
}

/// Read-only guest counterpart of [ApiExamRepository]. It talks to the guest
/// endpoints, which never create attempts or answers in the database.
class GuestExamRepository implements ExamRepository {
  const GuestExamRepository();

  Future<dynamic> _request(String method, String path, [Object? body]) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final response = method == 'GET'
        ? await http
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 15))
        : await http
              .post(uri, headers: headers, body: jsonEncode(body))
              .timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var message = 'Server error ${response.statusCode}';
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic> && decoded['error'] is String) {
          message = decoded['error'] as String;
        }
      } catch (_) {
        // Keep the generic message when the error body is not JSON.
      }
      throw Exception(message);
    }
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  @override
  Future<ExamData> getExam(String examId) async => ExamData.fromJson(
    await _request('GET', '/api/guest/exams/$examId') as Map<String, dynamic>,
  );

  @override
  Future<ExamResult> submitExam(String examId, List<Answer> answers) async {
    final data = await _request('POST', '/api/guest/exams/$examId/submit', {
      'answers': answers.map((answer) => answer.toJson()).toList(),
    });
    return ExamResult.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<ExamResult> timeoutExam(
    String examId,
    List<String> questionIds,
  ) async {
    final data = await _request(
      'POST',
      '/api/guest/exams/$examId/timeout',
      <String, dynamic>{'question_ids': questionIds},
    );
    return ExamResult.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<ExamReview> getReview(String attemptId) => throw UnsupportedError(
    'Guest reviews are returned with the submitted result.',
  );
}

class ExamResult {
  const ExamResult({
    required this.score,
    required this.total,
    required this.correctCount,
    required this.questionCount,
    required this.percentage,
    this.attemptId,
    this.timedOut = false,
    this.topics = const [],
    this.review,
  });

  final double score;
  final double total;
  final int correctCount;
  final int questionCount;
  final double percentage;

  /// Database attempt id for authenticated students. Guest attempts are not
  /// stored, so they have no id.
  final String? attemptId;
  final bool timedOut;

  /// Per-topic breakdown returned by the guest submit endpoint for the full
  /// exam. The authenticated endpoint does not send it, so it stays empty
  /// outside guest mode.
  final List<FullExamTopicResult> topics;

  /// Present for guest results because nothing is stored on the server that
  /// could be fetched later.
  final ExamReview? review;

  factory ExamResult.fromJson(Map<String, dynamic> json) => ExamResult(
    score: (json['score'] as num).toDouble(),
    total: (json['total'] as num).toDouble(),
    correctCount: (json['correct_count'] as num).toInt(),
    questionCount: (json['question_count'] as num).toInt(),
    percentage: (json['percentage'] as num).toDouble(),
    attemptId: json['attempt_id'] == null ? null : '${json['attempt_id']}',
    timedOut: json['timed_out'] == true,
    topics: [
      for (final topic in (json['topics'] as List? ?? const []))
        if (topic is Map<String, dynamic> &&
            topic['subject'] != null &&
            topic['topic'] != null &&
            topic['correct'] is num &&
            topic['total'] is num)
          FullExamTopicResult(
            subject: '${topic['subject']}',
            topic: '${topic['topic']}',
            correct: (topic['correct'] as num).toInt(),
            total: (topic['total'] as num).toInt(),
          ),
    ],
    review: json['review'] is Map<String, dynamic>
        ? ExamReview.fromJson(json['review'] as Map<String, dynamic>)
        : null,
  );
}

class ExamData {
  const ExamData({
    required this.id,
    required this.title,
    required this.questions,
    this.durationSeconds,
  });

  final String id;
  final String title;
  final List<Question> questions;
  final int? durationSeconds;

  factory ExamData.fromJson(Map<String, dynamic> json) => ExamData(
    id: '${json['id'] ?? ''}',
    title: '${json['title'] ?? ''}',
    durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
    questions: ((json['questions'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Question.fromJson)
        .toList(),
  );
}

class ExamPage extends StatefulWidget {
  const ExamPage({
    super.key,
    required this.examId,
    required this.repository,
    this.initialExam,
    this.onExamSubmitted,
    this.onResultRecorded,
    this.showCountdown = true,
    this.isGuest = false,
    this.progressLoader,
    this.onGoHome,
    this.onGoToDashboard,
  });

  final String examId;
  final ExamRepository repository;
  final bool isGuest;
  final StudentProgressLoader? progressLoader;
  final VoidCallback? onGoHome;
  final VoidCallback? onGoToDashboard;

  /// Questions fetched by the instructions page so opening the exam does not
  /// request a different random set.
  final ExamData? initialExam;
  final VoidCallback? onExamSubmitted;

  /// Called after a successful submit or timeout so guest mode can store the
  /// result on the device (the backend keeps guest attempts out of its tables).
  final Future<void> Function(ExamResult result)? onResultRecorded;

  /// Controls only the visible countdown. The time limit itself keeps running
  /// so hiding the timer cannot be used to get extra time.
  final bool showCountdown;

  @override
  State<ExamPage> createState() => _ExamPageState();
}

class _ExamPageState extends State<ExamPage> with WidgetsBindingObserver {
  static const _fallbackExamSeconds = 10 * 60;

  final ExamProgressStore _progressStore = const ExamProgressStore();

  /// Saves are chained so an older snapshot can never overwrite a newer one
  /// when two writes are in flight at the same time.
  Future<void> _saveQueue = Future<void>.value();
  ExamData? exam;
  Object? error;
  int currentIndex = 0;
  final Map<String, Answer> answers = {};
  final Set<String> flagged = {};
  bool submitting = false;
  Timer? _timer;
  DateTime? _deadline;
  int? _remainingSeconds;
  bool _timedOut = false;
  bool _finished = false;
  bool _allowPop = false;
  bool _savingToExit = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreOrLoad();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    // Best-effort save when the page leaves the tree without a pop callback.
    unawaited(_saveProgress());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (exam == null || _finished || submitting || _timedOut) return;
      final remaining = _currentRemaining();
      if (remaining == null) return;
      setState(() => _remainingSeconds = remaining);
      if (remaining <= 0) {
        _handleTimeout();
      } else {
        _startTimer();
      }
      return;
    }
    _pauseTimer();
    unawaited(_saveProgress());
  }

  /// Time left according to the absolute deadline. Using the deadline instead
  /// of a ticking counter keeps the exam accurate while the app is in the
  /// background or was closed and reopened.
  int? _currentRemaining() {
    final deadline = _deadline;
    if (deadline != null) {
      final left = deadline.difference(DateTime.now()).inSeconds;
      return left <= 0 ? 0 : left;
    }
    return _remainingSeconds;
  }

  int _examSeconds(int? durationSeconds) {
    if (durationSeconds == null || durationSeconds <= 0) {
      return _fallbackExamSeconds;
    }
    return durationSeconds;
  }

  Future<void> _restoreOrLoad() async {
    final saved = await _progressStore.load(widget.examId);
    if (!mounted) return;
    if (saved != null) {
      if (_restore(saved)) return;
      await _progressStore.clear(widget.examId);
    }
    final initial = widget.initialExam;
    if (initial != null) {
      setState(() {
        exam = initial;
        _remainingSeconds = _examSeconds(initial.durationSeconds);
      });
      _startTimer();
      await _saveProgress();
      return;
    }
    await _load();
  }

  bool _restore(Map<String, dynamic> saved) {
    final rawExam = saved['exam'];
    if (rawExam is! Map<String, dynamic>) return false;
    late final ExamData data;
    try {
      data = ExamData.fromJson(rawExam);
    } catch (_) {
      return false;
    }
    if (data.questions.isEmpty) return false;

    final restoredAnswers = <String, Answer>{};
    final rawAnswers = saved['answers'];
    if (rawAnswers is List) {
      for (final raw in rawAnswers) {
        if (raw is! Map) continue;
        final questionId = '${raw['question_id'] ?? ''}';
        if (questionId.isEmpty) continue;
        restoredAnswers[questionId] = Answer(
          questionId: questionId,
          value: raw['value'],
        );
      }
    }
    final restoredFlagged = <String>{};
    final rawFlagged = saved['flagged'];
    if (rawFlagged is List) {
      restoredFlagged.addAll(rawFlagged.map((item) => '$item'));
    }
    final rawRemaining = (saved['remaining_seconds'] as num?)?.toInt();
    final savedDeadline = DateTime.tryParse('${saved['deadline'] ?? ''}');
    final savedIndex = (saved['current_index'] as num?)?.toInt() ?? 0;
    final duration = _examSeconds(data.durationSeconds);
    final int remaining;
    if (savedDeadline != null) {
      final left = savedDeadline.difference(DateTime.now()).inSeconds;
      remaining = left <= 0 ? 0 : left.clamp(0, duration).toInt();
    } else {
      // Progress saved by an older build only has remaining_seconds. Keep it
      // so an interrupted attempt is not silently restarted with full time.
      remaining = (rawRemaining ?? duration).clamp(0, duration).toInt();
    }

    setState(() {
      exam = data;
      answers
        ..clear()
        ..addAll(restoredAnswers);
      flagged
        ..clear()
        ..addAll(restoredFlagged);
      currentIndex = savedIndex.clamp(0, data.questions.length - 1).toInt();
      _remainingSeconds = remaining;
      _deadline = savedDeadline;
    });

    if (remaining <= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _handleTimeout());
    } else {
      _startTimer();
    }
    return true;
  }

  Future<void> _load() async {
    try {
      final value = await widget.repository.getExam(widget.examId);
      if (!mounted) return;
      setState(() {
        exam = value;
        _remainingSeconds = _examSeconds(value.durationSeconds);
      });
      _startTimer();
      await _saveProgress();
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  Future<void> _saveProgress() {
    final currentExam = exam;
    if (currentExam == null || _finished) return Future<void>.value();
    final snapshot = <String, dynamic>{
      'exam': {
        'id': currentExam.id,
        'title': currentExam.title,
        'duration_seconds': currentExam.durationSeconds,
        'questions': currentExam.questions.map((q) => q.toJson()).toList(),
      },
      'answers': answers.values.map((answer) => answer.toJson()).toList(),
      'current_index': currentIndex,
      'flagged': flagged.toList(),
      'remaining_seconds': _currentRemaining(),
      'deadline': _deadline?.toUtc().toIso8601String(),
    };
    _saveQueue = _saveQueue.then((_) async {
      try {
        await _progressStore.save(widget.examId, snapshot);
      } catch (_) {
        // Progress persistence is best effort; a device storage failure must
        // never interrupt the exam.
      }
    });
    return _saveQueue;
  }

  Future<void> _exitExam() async {
    if (_savingToExit || submitting) return;
    _savingToExit = true;
    _pauseTimer();
    await _saveProgress();
    if (!mounted) return;
    setState(() => _allowPop = true);
    // Wait for the rebuild so PopScope sees canPop: true before popping.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  void _pauseTimer() {
    final left = _currentRemaining();
    if (left != null) _remainingSeconds = left;
    _timer?.cancel();
    _timer = null;
    // The absolute deadline is intentionally kept: time must keep running
    // while the app is backgrounded or while the student is away from the
    // exam page.
  }

  void _goTo(int index) {
    if (index == currentIndex) return;
    setState(() => currentIndex = index);
    unawaited(_saveProgress());
  }

  void _toggleFlag(String questionId) {
    setState(() {
      if (!flagged.remove(questionId)) flagged.add(questionId);
    });
    unawaited(_saveProgress());
  }

  void _startTimer() {
    _timer?.cancel();
    final seconds = _remainingSeconds;
    if (seconds == null) return;
    if (seconds <= 0) {
      _handleTimeout();
      return;
    }
    // Count against a fixed deadline so the timer stays accurate even if the
    // periodic ticks are delayed (for example while the app is backgrounded).
    _deadline = DateTime.now().add(Duration(seconds: seconds));
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final deadline = _deadline;
      if (deadline == null) return;
      final left = deadline.difference(DateTime.now()).inSeconds;
      if (left <= 0) {
        timer.cancel();
        setState(() => _remainingSeconds = 0);
        _handleTimeout();
      } else if (left != _remainingSeconds) {
        setState(() => _remainingSeconds = left);
        if (left % 10 == 0) unawaited(_saveProgress());
      }
    });
  }

  Future<void> _handleTimeout() async {
    if (_timedOut || submitting) return;
    final currentExam = exam;
    if (currentExam == null) return;
    _timedOut = true;
    // A finished exam is scored normally; an unfinished one is recorded as 0.
    if (answers.length == currentExam.questions.length) {
      await _submit();
    } else {
      await _submitTimedOut();
    }
  }

  /// Shows a submit failure. When the failure happened while submitting after
  /// time ran out, [SnackBar] offers a retry so a network error cannot leave
  /// the attempt stuck at 0:00 with no way to record it.
  void _showSubmitFailure(Object error) {
    if (!mounted) return;
    final timedOut = _timedOut;
    if (timedOut) _timedOut = false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.toString().replaceFirst('Exception: ', '')),
        action: timedOut
            ? SnackBarAction(
                label: localized(context, 'Retry', 'إعادة المحاولة'),
                onPressed: _handleTimeout,
              )
            : null,
      ),
    );
  }

  String get _timeLabel {
    final seconds = _remainingSeconds;
    if (seconds == null) return '--:--';
    final minutes = seconds ~/ 60;
    final rest = seconds % 60;
    return '$minutes:${rest.toString().padLeft(2, '0')}';
  }

  /// Flagged questions are highlighted in yellow in the navigator so the
  /// student can immediately see which questions to return to.
  Widget _questionChip(int index, ColorScheme colors) {
    final question = exam!.questions[index];
    final isCurrent = index == currentIndex;
    final isAnswered = answers.containsKey(question.id);
    final isFlagged = flagged.contains(question.id);
    const flagYellow = Color(0xFFFACC15);
    const flagYellowBorder = Color(0xFFCA8A04);
    return InkWell(
      onTap: () => _goTo(index),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 38,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isFlagged
              ? flagYellow
              : isCurrent
              ? colors.primary
              : isAnswered
              ? colors.primary.withValues(alpha: 0.14)
              : colors.surface,
          border: Border.all(
            color: isCurrent
                ? colors.primary
                : isFlagged
                ? flagYellowBorder
                : colors.outlineVariant,
            width: isCurrent ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '${index + 1}',
          style: TextStyle(
            color: isFlagged
                ? Colors.black87
                : isCurrent
                ? colors.onPrimary
                : colors.onSurface,
            fontWeight: isCurrent || isFlagged
                ? FontWeight.w700
                : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (error != null) {
      return _stateMessage(
        'Unable to load the exam',
        _load,
        error.toString().replaceFirst('Exception: ', ''),
      );
    }
    if (exam == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (exam!.questions.isEmpty) {
      return _stateMessage('No questions are available for this exam', null);
    }

    final question = exam!.questions[currentIndex];
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _exitExam();
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: examNavy,
          foregroundColor: Colors.white,
          title: Text(localizedExamTitle(context, exam!.title)),
          centerTitle: true,
          actions: [
            if (widget.showCountdown)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 16),
                child: Center(
                  child: Text(
                    _timeLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color:
                          _remainingSeconds != null && _remainingSeconds! <= 60
                          ? Colors.orangeAccent
                          : Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${currentIndex + 1} of ${exam!.questions.length}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _toggleFlag(question.id),
                    icon: Icon(
                      flagged.contains(question.id)
                          ? Icons.flag
                          : Icons.outlined_flag,
                      color: Colors.orange,
                    ),
                    label: const Text('Flag for review'),
                  ),
                ],
              ),
              LinearProgressIndicator(
                value: (currentIndex + 1) / exam!.questions.length,
                color: colors.primary,
                backgroundColor: colors.surfaceContainerHighest,
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: colors.outlineVariant),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        question.type.label,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        question.prompt,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 20),
                      QuestionRenderer(
                        key: ValueKey(question.id),
                        question: question,
                        initialValue: answers[question.id]?.value,
                        onChanged: (answer) {
                          setState(() => answers[answer.questionId] = answer);
                          unawaited(_saveProgress());
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Question navigator',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var index = 0; index < exam!.questions.length; index++)
                    _questionChip(index, colors),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: currentIndex == 0
                          ? null
                          : () => _goTo(currentIndex - 1),
                      child: const Text('Previous'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: currentIndex == exam!.questions.length - 1
                          ? null
                          : () => _goTo(currentIndex + 1),
                      child: const Text('Next'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: submitting ? null : _submit,
                  child: submitting
                      ? const CircularProgressIndicator()
                      : const Text('Finish and submit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stateMessage(String message, VoidCallback? retry, [String? detail]) =>
      Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message),
              if (detail != null) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(detail, textAlign: TextAlign.center),
                ),
              ],
              if (retry != null)
                TextButton(onPressed: retry, child: const Text('Try again')),
            ],
          ),
        ),
      );

  Future<void> _submit() async {
    if (submitting) return;
    if (answers.length != exam!.questions.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Answer every question before submitting.'),
        ),
      );
      return;
    }
    setState(() => submitting = true);
    try {
      final result = await widget.repository.submitExam(
        widget.examId,
        answers.values.toList(),
      );
      try {
        await widget.onResultRecorded?.call(result);
      } catch (_) {
        // The server already scored the attempt; a local guest write failure
        // should not hide the result.
      }
      if (!mounted) return;
      _timer?.cancel();
      _finished = true;
      try {
        // Let pending writes finish before removing the saved attempt.
        await _saveQueue;
        await _progressStore.clear(widget.examId);
      } catch (_) {
        // The attempt is already saved; a local cleanup failure should not
        // block showing the result.
      }
      if (!mounted) return;
      // Let the shell know new results exist so the dashboard and history
      // pages re-fetch instead of showing stale scores.
      widget.onExamSubmitted?.call();
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => _ExamResultPage(
            title: exam!.title,
            result: result,
            repository: widget.repository,
            examId: widget.examId,
            isGuest: widget.isGuest,
            progressLoader: widget.progressLoader,
            onGoHome: widget.onGoHome,
            onGoToDashboard: widget.onGoToDashboard,
          ),
        ),
      );
    } catch (error) {
      _showSubmitFailure(error);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  Future<void> _submitTimedOut() async {
    if (submitting) return;
    setState(() => submitting = true);
    try {
      final result = await widget.repository.timeoutExam(
        widget.examId,
        exam!.questions.map((question) => question.id).toList(),
      );
      try {
        await widget.onResultRecorded?.call(result);
      } catch (_) {
        // The server already scored the attempt; a local guest write failure
        // should not hide the result.
      }
      if (!mounted) return;
      _timer?.cancel();
      _finished = true;
      try {
        // Let pending writes finish before removing the saved attempt.
        await _saveQueue;
        await _progressStore.clear(widget.examId);
      } catch (_) {
        // The attempt is already saved; a local cleanup failure should not
        // block showing the result.
      }
      if (!mounted) return;
      widget.onExamSubmitted?.call();
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => _ExamResultPage(
            title: exam!.title,
            result: result,
            repository: widget.repository,
          ),
        ),
      );
    } catch (error) {
      _showSubmitFailure(error);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }
}

class _ExamResultPage extends StatefulWidget {
  const _ExamResultPage({
    required this.title,
    required this.result,
    required this.repository,
    this.examId,
    this.isGuest = false,
    this.progressLoader,
    this.onGoHome,
    this.onGoToDashboard,
  });

  final String title;
  final ExamResult result;
  final ExamRepository repository;

  /// Canonical exam identity used to tell whether this submission
  /// actually earned a new star. Null on the timeout path, which
  /// never shows the celebration.
  final String? examId;
  final bool isGuest;
  final StudentProgressLoader? progressLoader;
  final VoidCallback? onGoHome;
  final VoidCallback? onGoToDashboard;

  @override
  State<_ExamResultPage> createState() => _ExamResultPageState();
}

class _ExamResultPageState extends State<_ExamResultPage> {
  bool _loadingReview = false;
  late Future<StudentProgress> _progressFuture;

  @override
  void initState() {
    super.initState();
    _progressFuture =
        (widget.progressLoader ??
        defaultStudentProgressLoader(isGuest: widget.isGuest))();
    // The future is consumed by a FutureBuilder below even on the
    // timeout path (which never renders it), so ignore eagerly to
    // avoid an unhandled error there.
    _progressFuture.catchError((_) => StudentProgress.empty);
  }

  bool get _canReview =>
      widget.result.review != null || widget.result.attemptId != null;

  Future<void> _openReview() async {
    setState(() => _loadingReview = true);
    try {
      final review =
          widget.result.review ??
          await widget.repository.getReview(widget.result.attemptId!);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ExamReviewPage(review: review, title: widget.title),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _loadingReview = false);
    }
  }

  Widget _buildCelebration(BuildContext context, ExamResult result) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.light
          ? const Color(0xFFF8F9FC)
          : null,
      appBar: const TimssHeader(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const _CelebrationStar(),
            const SizedBox(height: 8),
            Text(
              context.tr('celebrationTitle'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w800,
                color: primary,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('celebrationSubtitle'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, height: 1.4),
            ),
            const SizedBox(height: 14),
            Text(
              '${result.percentage.toStringAsFixed(0)}%',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w800,
                color: primary,
              ),
            ),
            Text(
              localized(
                context,
                '${result.correctCount} correct out of ${result.questionCount} questions',
                '${result.correctCount} صحيحة من ${result.questionCount} أسئلة',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),
            FutureBuilder<StudentProgress>(
              future: _progressFuture,
              builder: (context, snapshot) {
                final progress = snapshot.data;
                final rewards = progress == null || widget.examId == null
                    ? const EarnedRewards(star: false, persistenceBadge: false)
                    : progress.rewardsForSubmittedExam(widget.examId!);
                return Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF6DB),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFF2D98C)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            context.tr('rewardCardTitle'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                              color: Color(0xFF8A6D1F),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (snapshot.connectionState !=
                              ConnectionState.done) ...[
                            const CircularProgressIndicator(),
                            const SizedBox(height: 10),
                            Text(
                              context.tr('celebrationLoading'),
                              textAlign: TextAlign.center,
                            ),
                          ] else if (snapshot.hasError || progress == null) ...[
                            const Icon(
                              Icons.info_outline_rounded,
                              color: Color(0xFF8A6D1F),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              context.tr('celebrationLoadError'),
                              textAlign: TextAlign.center,
                            ),
                          ] else ...[
                            if (rewards.star)
                              _RewardRow(
                                icon: Icons.star_rounded,
                                label: context.tr('achievementStar'),
                              ),
                            if (rewards.persistenceBadge) ...[
                              if (rewards.star) const SizedBox(height: 8),
                              _RewardRow(
                                icon: Icons.emoji_events_rounded,
                                label: context.tr('badgeUnlockedMessage'),
                              ),
                            ],
                            if (!rewards.hasAny)
                              Text(
                                context.tr('rewardAlreadyEarned'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    if (snapshot.connectionState == ConnectionState.done &&
                        !snapshot.hasError &&
                        progress != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF123BCD), Color(0xFF27448F)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  color: Color(0xFFFFC93C),
                                  size: 22,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    levelLine(
                                      context,
                                      progress.level,
                                    ).toUpperCase(),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFFFC93C),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              context.tr('celebrationEncouragement'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.4,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            if (_canReview)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _loadingReview ? null : _openReview,
                  icon: _loadingReview
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.fact_check_outlined),
                  label: Text(
                    localized(context, 'Review answers', 'مراجعة الإجابات'),
                  ),
                ),
              ),
            if (_canReview) const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      if (widget.onGoHome != null) {
                        widget.onGoHome!();
                      } else {
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst);
                      }
                    },
                    child: Text(context.tr('backToHome')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      if (widget.onGoToDashboard != null) {
                        widget.onGoToDashboard!();
                      } else {
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst);
                      }
                    },
                    child: Text(context.tr('goToDashboard')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    // Celebration is only for a fully and successfully submitted exam.
    // Timeouts keep the plain result screen below, and a failed submit
    // never reaches this page at all.
    if (!result.timedOut) return _buildCelebration(context, result);
    return Scaffold(
      appBar: AppBar(
        title: Text(localized(context, 'Exam result', 'نتيجة الامتحان')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.emoji_events_outlined,
                      size: 56,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      '${result.percentage.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    Text(
                      '${localized(context, 'Score', 'الدرجة')}: '
                      '${result.score.toStringAsFixed(0)} / ${result.total.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 17),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      localized(
                        context,
                        '${result.correctCount} correct out of ${result.questionCount} questions',
                        '${result.correctCount} صحيحة من ${result.questionCount} أسئلة',
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (result.timedOut) ...[
                      const SizedBox(height: 14),
                      Text(
                        localized(
                          context,
                          'Time is up — the exam was not completed, so the score is 0.',
                          'انتهى الوقت — لم يكتمل الامتحان، لذلك الدرجة صفر.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    if (_canReview) ...[
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _loadingReview ? null : _openReview,
                          icon: _loadingReview
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.fact_check_outlined),
                          label: Text(
                            localized(
                              context,
                              'Review answers',
                              'مراجعة الإجابات',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        localized(
                          context,
                          'Back to exams',
                          'العودة إلى الامتحانات',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RewardRow extends StatelessWidget {
  const _RewardRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: const Color(0xFFB07D10), size: 24),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFF7A5510),
          ),
        ),
      ),
      const SizedBox(width: 8),
      const Icon(
        Icons.check_circle_rounded,
        color: Color(0xFF7A5510),
        size: 20,
      ),
    ],
  );
}

class _CelebrationStar extends StatelessWidget {
  const _CelebrationStar();

  Widget _dot(Color color, double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 200,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 196,
          height: 196,
          decoration: const BoxDecoration(
            color: Color(0xFFEFF4FF),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 164,
          height: 164,
          decoration: const BoxDecoration(
            color: Color(0xFFFFF3D6),
            shape: BoxShape.circle,
          ),
        ),
        const SmilingStar(size: 140),
        Positioned(top: 14, left: 34, child: _dot(const Color(0xFF7ED6A5), 14)),
        Positioned(
          top: 34,
          right: 28,
          child: _dot(const Color(0xFFFF8FA3), 11),
        ),
        Positioned(
          bottom: 22,
          left: 18,
          child: _dot(const Color(0xFF8EC5FF), 10),
        ),
        Positioned(
          bottom: 10,
          right: 44,
          child: _dot(const Color(0xFFFFC93C), 12),
        ),
        const Positioned(
          top: 6,
          right: 70,
          child: Icon(Icons.star_rounded, color: Color(0xFFFF8FA3), size: 20),
        ),
        const Positioned(
          bottom: 34,
          left: 62,
          child: Icon(Icons.star_rounded, color: Color(0xFF8EC5FF), size: 16),
        ),
      ],
    ),
  );
}
