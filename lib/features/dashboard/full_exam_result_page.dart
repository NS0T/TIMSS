import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_locale.dart';
import '../../domain/student_dashboard_models.dart';

/// Shows how the student scored in every topic of a finished full exam.
class FullExamResultPage extends StatelessWidget {
  const FullExamResultPage({super.key, required this.result});

  final FullExamResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final groups = <String, List<FullExamTopicResult>>{};
    for (final topic in result.topics) {
      groups.putIfAbsent(topic.subject, () => []).add(topic);
    }
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF27448F),
        foregroundColor: Colors.white,
        centerTitle: true,
        title: Text(
          localized(context, 'Full exam result', 'نتيجة الامتحان الشامل'),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            _TotalCard(result: result),
            const SizedBox(height: 26),
            Text(
              localized(context, 'Subject breakdown', 'النتيجة حسب المادة'),
              style: GoogleFonts.roboto(
                color: colors.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            if (groups.isEmpty)
              Text(
                localized(
                  context,
                  'No subject data for this attempt.',
                  'لا توجد بيانات مواد لهذه المحاولة.',
                ),
                style: TextStyle(color: colors.onSurfaceVariant),
              )
            else
              for (final entry in groups.entries) ...[
                _SubjectSection(subject: entry.key, topics: entry.value),
                const SizedBox(height: 16),
              ],
          ],
        ),
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.result});

  final FullExamResult result;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: const Color(0xFF062273),
      borderRadius: BorderRadius.circular(26),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          localizedExamTitle(context, result.title),
          style: GoogleFonts.roboto(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${_format(result.score)} / ${_format(result.maximumScore)}',
              textDirection: TextDirection.ltr,
              style: GoogleFonts.roboto(
                color: Colors.white,
                fontSize: 38,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${result.percentage.toStringAsFixed(0)}%',
                style: GoogleFonts.roboto(
                  color: Colors.white70,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _dateLabel(result.completedAt),
          style: GoogleFonts.roboto(color: Colors.white70, fontSize: 13),
        ),
      ],
    ),
  );
}

class _SubjectSection extends StatelessWidget {
  const _SubjectSection({required this.subject, required this.topics});

  final String subject;
  final List<FullExamTopicResult> topics;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          localizedTopicName(context, subject),
          style: GoogleFonts.roboto(
            color: colors.onSurface,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.outlineVariant),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              for (var index = 0; index < topics.length; index++) ...[
                if (index > 0) Divider(height: 1, color: colors.outlineVariant),
                _TopicRow(topic: topics[index]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({required this.topic});

  final FullExamTopicResult topic;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  localizedTopicName(context, topic.topic),
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${topic.correct} / ${topic.total}',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: topic.total == 0 ? 0 : topic.correct / topic.total,
              minHeight: 8,
              color: colors.primary,
              backgroundColor: colors.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}

String _format(num value) =>
    value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);

String _dateLabel(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
