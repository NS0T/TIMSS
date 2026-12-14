import 'dart:math' as math;

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_locale.dart';
import '../../domain/student_progress.dart';

/// Arabic-Indic digits in Arabic locales, western digits otherwise.
String localizedDigits(BuildContext context, Object value) {
  final text = value.toString();
  if (!AppLocaleScope.of(context).isArabic) return text;
  const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return text.replaceAllMapped(
    RegExp(r'[0-9]'),
    (match) => arabicDigits[int.parse(match.group(0)!)],
  );
}

String localizedLevelName(BuildContext context, StudentLevel level) =>
    AppLocaleScope.of(context).isArabic ? level.arabicName : level.englishName;

String levelLine(BuildContext context, StudentLevel level) =>
    '${context.tr('levelLabel')} ${localizedDigits(context, level.number)}'
    ' · ${localizedLevelName(context, level)}';

String starsLine(BuildContext context, int stars) {
  return switch (stars) {
    0 => context.tr('noStarsYet'),
    1 => context.tr('oneStar'),
    2 => context.tr('twoStars'),
    _ => '${localizedDigits(context, stars)} ${context.tr('starsEarned')}',
  };
}

String encouragementLine(BuildContext context, StudentProgress progress) {
  if (!progress.hasCompletedAny) return context.tr('completeFirstExam');
  if (progress.nextLevel != null && progress.starsToNextLevel == 1) {
    return context.tr('almostNextLevel');
  }
  return context.tr('keepExploring');
}

const _gold = Color(0xFFFFC93C);
const _darkBlue = Color(0xFF123BCD);
const _deepBlue = Color(0xFF27448F);

/// A friendly golden star with a smiling face, drawn with [CustomPainter]
/// so it needs no image assets.
class SmilingStar extends StatelessWidget {
  const SmilingStar({super.key, this.size = 120});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _SmilingStarPainter()),
  );
}

class _SmilingStarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.shortestSide / 2;
    final inner = outer * 0.48;
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        star.moveTo(point.dx, point.dy);
      } else {
        star.lineTo(point.dx, point.dy);
      }
    }
    star.close();
    canvas.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.fill
        ..color = _gold,
    );
    canvas.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.035
        ..color = const Color(0xFFE8A100),
    );

    final ink = const Color(0xFF5B4636);
    final eyePaint = Paint()..color = ink;
    final eyeDy = center.dy - size.height * 0.04;
    for (final dx in [-0.11, 0.11]) {
      canvas.drawCircle(
        Offset(center.dx + dx * size.width, eyeDy),
        size.width * 0.035,
        eyePaint,
      );
    }
    final cheekPaint = Paint()
      ..color = const Color(0xFFFF9D76).withValues(alpha: 0.75);
    for (final dx in [-0.2, 0.2]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            center.dx + dx * size.width,
            eyeDy + size.height * 0.08,
          ),
          width: size.width * 0.11,
          height: size.height * 0.055,
        ),
        cheekPaint,
      );
    }
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(center.dx, eyeDy + size.height * 0.015),
        width: size.width * 0.3,
        height: size.height * 0.22,
      ),
      math.pi * 0.15,
      math.pi * 0.7,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = size.width * 0.04
        ..color = ink,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Shared loading/error shell so neither card ever invents progress
/// while real data is unavailable.
Widget _progressStatus({
  required BuildContext context,
  required bool loading,
  required Object? error,
  required VoidCallback? onRetry,
  required Widget child,
}) {
  if (loading) {
    return Row(
      children: [
        const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(context.tr('journeyLoading'))),
      ],
    );
  }
  if (error != null) {
    return Row(
      children: [
        Expanded(child: Text(context.tr('journeyLoadError'))),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: Text(context.tr('retry'))),
      ],
    );
  }
  return child;
}

/// Home card: current level plus the three journey milestones, each
/// reflecting the student's actually saved progress.
class JourneyCard extends StatelessWidget {
  const JourneyCard({
    super.key,
    required this.loading,
    this.error,
    this.progress,
    this.onRetry,
  });

  final bool loading;
  final Object? error;
  final StudentProgress? progress;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final current = progress;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_darkBlue, _deepBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: _gold,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.star_rounded,
                  color: Color(0xFF7A5510),
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('journeyTitle'),
                      style: GoogleFonts.roboto(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      current == null
                          ? context.tr('journeyLoading')
                          : levelLine(context, current.level),
                      style: GoogleFonts.roboto(
                        color: _gold,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _progressStatus(
            context: context,
            loading: loading,
            error: error,
            onRetry: onRetry,
            child: current == null
                ? const SizedBox.shrink()
                : _MilestonePath(progress: current),
          ),
        ],
      ),
    );
  }
}

class _MilestonePath extends StatelessWidget {
  const _MilestonePath({required this.progress});

  final StudentProgress progress;

  @override
  Widget build(BuildContext context) {
    final stations = [
      (context.tr('milestoneStartTopic'), progress.hasCompletedAny),
      (context.tr('milestoneEarnStar'), progress.stars >= 1),
      (context.tr('milestoneUnlockBadge'), progress.hasPersistenceBadge),
    ];
    final currentIndex = stations.indexWhere((station) => !station.$2);
    final children = <Widget>[];
    for (var i = 0; i < stations.length; i++) {
      if (i > 0) {
        children.add(
          Expanded(
            child: Container(
              height: 3,
              margin: const EdgeInsets.only(bottom: 22),
              decoration: BoxDecoration(
                color: stations[i - 1].$2
                    ? _gold
                    : Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        );
      }
      children.add(
        Expanded(
          child: _MilestoneStation(
            label: stations[i].$1,
            done: stations[i].$2,
            isCurrent: i == currentIndex,
            status: stations[i].$2
                ? context.tr('milestoneDone')
                : i == currentIndex
                ? context.tr('milestoneCurrent')
                : context.tr('milestoneLocked'),
          ),
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

class _MilestoneStation extends StatelessWidget {
  const _MilestoneStation({
    required this.label,
    required this.done,
    required this.isCurrent,
    required this.status,
  });

  final String label;
  final bool done;
  final bool isCurrent;
  final String status;

  @override
  Widget build(BuildContext context) {
    final circleColor = done
        ? _gold
        : isCurrent
        ? Colors.white
        : Colors.white.withValues(alpha: 0.18);
    final iconColor = done
        ? const Color(0xFF7A5510)
        : isCurrent
        ? _deepBlue
        : Colors.white.withValues(alpha: 0.6);
    return Column(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: circleColor,
            shape: BoxShape.circle,
            border: isCurrent ? Border.all(color: _gold, width: 3) : null,
          ),
          child: Icon(
            done
                ? Icons.check_rounded
                : isCurrent
                ? Icons.play_arrow_rounded
                : Icons.lock_outline_rounded,
            color: iconColor,
            size: 21,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: GoogleFonts.roboto(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          status,
          textAlign: TextAlign.center,
          style: GoogleFonts.roboto(
            color: Colors.white.withValues(alpha: 0.75),
            fontSize: 11,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}

/// Dashboard card: level, earned stars, encouragement, and badges.
class AchievementsCard extends StatelessWidget {
  const AchievementsCard({
    super.key,
    required this.loading,
    this.error,
    this.progress,
    this.onRetry,
  });

  final bool loading;
  final Object? error;
  final StudentProgress? progress;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final current = progress;
    final foreground = Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : const Color(0xFF17213C);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: Theme.of(context).brightness == Brightness.dark ? 0.08 : 1,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE7EAF1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star_rounded, color: _gold, size: 26),
              const SizedBox(width: 8),
              Text(
                context.tr('achievementsTitle'),
                style: GoogleFonts.roboto(
                  color: foreground,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _progressStatus(
            context: context,
            loading: loading,
            error: error,
            onRetry: onRetry,
            child: current == null
                ? const SizedBox.shrink()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        levelLine(context, current.level),
                        style: GoogleFonts.roboto(
                          color: _deepBlue,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: _gold,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              starsLine(context, current.stars),
                              style: GoogleFonts.roboto(
                                color: foreground,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        encouragementLine(context, current),
                        style: GoogleFonts.roboto(
                          color: foreground.withValues(alpha: 0.75),
                          fontSize: 14,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (current.hasPersistenceBadge)
                        _BadgeChip(
                          icon: Icons.emoji_events_rounded,
                          label: context.tr('badgeEarned'),
                          earned: true,
                        )
                      else
                        _BadgeChip(
                          icon: Icons.lock_outline_rounded,
                          label: context.tr('nextBadge'),
                          earned: false,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({
    required this.icon,
    required this.label,
    required this.earned,
  });

  final IconData icon;
  final String label;
  final bool earned;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: earned ? const Color(0xFFFFF3D6) : const Color(0xFFF0F2F7),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: earned ? const Color(0xFFF2D98C) : const Color(0xFFDDE2EC),
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 19,
          color: earned ? const Color(0xFFB07D10) : const Color(0xFF8A94A8),
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            label,
            style: GoogleFonts.roboto(
              color: earned ? const Color(0xFF7A5510) : const Color(0xFF68738A),
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
        ),
      ],
    ),
  );
}
