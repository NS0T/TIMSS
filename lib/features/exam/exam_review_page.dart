import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_locale.dart';
import '../../core/network/api_config.dart';
import '../../domain/exam_review_models.dart';

/// Shows a finished attempt question by question: the student's answer, the
/// correct answer, and the explanation when the question bank provides one.
class ExamReviewPage extends StatelessWidget {
  const ExamReviewPage({super.key, required this.review, this.title});

  final ExamReview review;

  /// Overrides [ExamReview.examTitle] with the title shown on the result page.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF27448F),
        foregroundColor: Colors.white,
        centerTitle: true,
        title: Text(localized(context, 'Review answers', 'مراجعة الإجابات')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            _ReviewSummary(review: review, title: title),
            const SizedBox(height: 20),
            if (review.questions.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Text(
                  localized(
                    context,
                    'No answer details were saved for this attempt.',
                    'لا توجد تفاصيل إجابات محفوظة لهذه المحاولة.',
                  ),
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              )
            else
              for (var index = 0; index < review.questions.length; index++) ...[
                _ReviewQuestionCard(
                  index: index,
                  question: review.questions[index],
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}

class _ReviewSummary extends StatelessWidget {
  const _ReviewSummary({required this.review, this.title});

  final ExamReview review;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final examTitle = title ?? review.examTitle;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF062273),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localizedExamTitle(context, examTitle),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${_format(review.score)} / ${_format(review.maximumScore)}',
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '${review.percentage.toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (review.completedAt != null) ...[
            const SizedBox(height: 8),
            Text(
              _dateLabel(review.completedAt!),
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
          if (review.timedOut) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                localized(
                  context,
                  'Time ran out before this attempt was submitted.',
                  'انتهى الوقت قبل تسليم هذه المحاولة.',
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            localized(
              context,
              '${review.questions.length} questions reviewed',
              'تمت مراجعة ${review.questions.length} أسئلة',
            ),
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ReviewQuestionCard extends StatelessWidget {
  const _ReviewQuestionCard({required this.index, required this.question});

  final int index;
  final ExamReviewQuestion question;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final correctColor = isDark
        ? const Color(0xFF86EFAC)
        : const Color(0xFF166534);
    final incorrectColor = isDark
        ? const Color(0xFFFCA5A5)
        : const Color(0xFFB91C1C);

    final statusColor = question.isCorrect
        ? correctColor
        : question.isAnswered
        ? incorrectColor
        : colors.onSurfaceVariant;
    final statusLabel = question.isCorrect
        ? localized(context, 'Correct', 'صحيحة')
        : question.isAnswered
        ? localized(context, 'Incorrect', 'خاطئة')
        : localized(context, 'Not answered', 'بدون إجابة');

    final explanation = (question.explanation ?? question.description)?.trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  localized(
                    context,
                    'Question ${index + 1}',
                    'السؤال ${index + 1}',
                  ),
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_format(question.earned)} / ${_format(question.points)}',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            question.prompt,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 16,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (question.imageUrl != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                _absoluteImageUrl(question.imageUrl!),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
          if (question.options.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (
              var optionIndex = 0;
              optionIndex < question.options.length;
              optionIndex++
            )
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _ReviewOptionTile(
                  option: question.options[optionIndex],
                  label: _optionLabel(optionIndex),
                  isSelected:
                      question.selectedOptionId ==
                      question.options[optionIndex].id,
                  isCorrect:
                      question.correctOptionId ==
                      question.options[optionIndex].id,
                  correctColor: correctColor,
                  incorrectColor: incorrectColor,
                ),
              ),
            if (question.selectedOptionId == null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  localized(
                    context,
                    'This question was left unanswered.',
                    'تُرك هذا السؤال بدون إجابة.',
                  ),
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12.5,
                  ),
                ),
              ),
            if (question.correctOptionId == null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  localized(
                    context,
                    'The correct answer is not available for this question type.',
                    'الإجابة الصحيحة غير متاحة لهذا النوع من الأسئلة.',
                  ),
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12.5,
                  ),
                ),
              ),
          ] else ...[
            const SizedBox(height: 10),
            Text(
              localized(
                context,
                'This question type cannot be displayed in the review yet.',
                'لا يمكن عرض هذا النوع من الأسئلة في المراجعة حالياً.',
              ),
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
            ),
          ],
          if (explanation != null && explanation.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localized(context, 'Explanation', 'الشرح'),
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    explanation,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReviewOptionTile extends StatelessWidget {
  const _ReviewOptionTile({
    required this.option,
    required this.label,
    required this.isSelected,
    required this.isCorrect,
    required this.correctColor,
    required this.incorrectColor,
  });

  final ExamReviewOption option;
  final String label;
  final bool isSelected;
  final bool isCorrect;
  final Color correctColor;
  final Color incorrectColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = isCorrect
        ? correctColor
        : isSelected
        ? incorrectColor
        : colors.outline;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: isCorrect
            ? correctColor.withValues(alpha: 0.10)
            : isSelected
            ? incorrectColor.withValues(alpha: 0.10)
            : colors.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCorrect || isSelected ? accent : colors.outlineVariant,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 25,
            height: 25,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isCorrect || isSelected
                  ? accent.withValues(alpha: 0.18)
                  : colors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: accent),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: isCorrect || isSelected ? accent : colors.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  option.text,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
                if (isCorrect || isSelected) ...[
                  const SizedBox(height: 3),
                  Text(
                    isCorrect && isSelected
                        ? localized(
                            context,
                            'Your answer · Correct answer',
                            'إجابتك · الإجابة الصحيحة',
                          )
                        : isCorrect
                        ? localized(
                            context,
                            'Correct answer',
                            'الإجابة الصحيحة',
                          )
                        : localized(context, 'Your answer', 'إجابتك'),
                    style: TextStyle(
                      color: accent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isCorrect || isSelected) ...[
            const SizedBox(width: 6),
            Icon(
              isCorrect ? Icons.check_circle : Icons.cancel,
              color: accent,
              size: 20,
            ),
          ],
        ],
      ),
    );
  }
}

String _optionLabel(int index) {
  const labels = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  return index < labels.length ? labels[index] : '${index + 1}';
}

String _format(num value) =>
    value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);

String _dateLabel(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

String _absoluteImageUrl(String url) =>
    url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
