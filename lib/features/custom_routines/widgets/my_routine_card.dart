import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../styles/themes/app_colors.dart';
import '../helpers/custom_routine_theme.dart';
import 'stat_card.dart';
import 'date_range_card.dart';

class MyRoutineCard extends StatelessWidget {
  const MyRoutineCard({
    super.key,
    required this.routine,
    required this.animation,
    required this.gradient,
    required this.onDelete,
    required this.onEdit,
    this.onOpen,
    this.serialNumber,
    this.isAlternate = false,
    this.isSelected = false,
  });

  final Map<String, dynamic> routine;
  final Animation<double> animation;
  final LinearGradient gradient;
  final VoidCallback onDelete;
  final VoidCallback? onOpen;
  final VoidCallback onEdit;
  final int? serialNumber;
  final bool isAlternate;
  final bool isSelected;

  DateTime? _parse(dynamic v) {
    if (v == null) return null;
    try {
      return DateTime.parse('$v');
    } catch (_) {
      return null;
    }
  }

  String _fmt(DateTime d) => DateFormat.yMMMd().format(d);

  String _fmtDuration(int seconds) {
    if (seconds <= 0) return '—';
    if (seconds < 60) return '${seconds}s';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m < 60) return s > 0 ? '${m}m ${s}s' : '${m}m';
    final h = m ~/ 60;
    final mm = m % 60;
    return mm > 0 ? '${h}h ${mm}m' : '${h}h';
  }

  ({int exercises, int seconds, int dayCount}) _stats(Map<String, dynamic> r) {
    int exercises = 0, seconds = 0, dayCount = 0;
    final meta = r['yoga_metadata'];
    final daysObj = r['days_list'];

    if (meta is Map) {
      for (final e in meta.entries) {
        final list = e.value;
        if (list is List) {
          if (list.isNotEmpty) dayCount++;
          for (final it in list) {
            if (it is Map) {
              final s = it['seconds'];
              final se = s is int ? s : int.tryParse('$s') ?? 0;
              final sets = it['sets'];
              final st = sets is int ? sets : int.tryParse('$sets') ?? 1;
              seconds += se * st;
              exercises++;
            }
          }
        }
      }
    } else if (daysObj is Map) {
      for (final e in daysObj.entries) {
        final list = e.value;
        if (list is List) {
          if (list.isNotEmpty) dayCount++;
          for (final it in list) {
            if (it is Map) {
              final s = it['seconds'];
              final se = s is int ? s : int.tryParse('$s') ?? 0;
              final sets = it['sets'];
              final st = sets is int ? sets : int.tryParse('$sets') ?? 1;
              seconds += se * st;
              exercises++;
            }
          }
        }
      }
    } else if (daysObj is List) {
      dayCount = daysObj.length;
    }

    return (exercises: exercises, seconds: seconds, dayCount: dayCount);
  }

  Color _tagColor(String value) {
    switch (value.toLowerCase()) {
      case 'beginner':
        return AppColors.teal600;
      case 'intermediate':
        return AppColors.teal700;
      case 'advanced':
        return AppColors.teal800;
      default:
        return AppColors.teal600;
    }
  }

  @override
  Widget build(BuildContext context) {
    final title =
        '${routine['routine_yoga_name'] ?? routine['name'] ?? ''}'.trim();
    final desc = '${routine['description'] ?? ''}'.trim().isEmpty
        ? 'No description'
        : '${routine['description']}';
    final difficulty =
        '${routine['difficulty_level'] ?? routine['difficulty'] ?? ''}'
            .trim()
            .toLowerCase();
    final activity = '${routine['activity_type'] ?? routine['type'] ?? ''}'
        .trim()
        .toLowerCase();

    final start = _parse(routine['start_Date'] ?? routine['start_date']);
    final end = _parse(routine['end_date'] ?? routine['endDate']);
    final stats = _stats(routine);

    final tags = <Widget>[
      if (difficulty.isNotEmpty)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _tagColor(difficulty),
                _tagColor(difficulty).withValues(alpha: 0.8)
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _tagColor(difficulty).withValues(alpha: 0.2),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.signal_cellular_alt,
                  size: 10, color: AppColors.white),
              const SizedBox(width: 3),
              Text(
                difficulty,
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      if (activity.isNotEmpty)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.teal600, AppColors.teal500],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.teal600.withValues(alpha: 0.2),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.category_rounded,
                  size: 10, color: AppColors.white),
              const SizedBox(width: 3),
              Text(
                activity,
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
    ];

    final cardSurface = CustomRoutineTheme.cardSurface(context);
    final accentSurface = CustomRoutineTheme.accentSurface(context);
    final headingColor = CustomRoutineTheme.headingText(context);
    final mutedColor = CustomRoutineTheme.mutedText(context);
    final borderColor = CustomRoutineTheme.border(context);
    final cardShadow = CustomRoutineTheme.cardShadow(context);
    final primaryTeal = CustomRoutineTheme.primaryTeal(context);

    final content = Container(
      decoration: BoxDecoration(
        color: isAlternate ? accentSurface : cardSurface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: cardShadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: primaryTeal.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: borderColor,
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            // Subtle gradient overlay
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: () {
                    final colors = isAlternate
                        ? [
                            accentSurface.withValues(alpha: 0.8),
                            accentSurface.withValues(alpha: 0.4),
                            cardSurface.withValues(alpha: 0.5),
                          ]
                        : CustomRoutineTheme.cardGradient(context);
                    final stops = colors.length == 3
                        ? const [0.0, 0.3, 1.0]
                        : colors.length == 2
                            ? const [0.0, 1.0]
                            : null;
                    return LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: colors,
                      stops: stops,
                    );
                  }(),
                ),
              ),
            ),

            // Serial number badge
            if (serialNumber != null)
              Positioned(
                top: 0,
                left: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [gradient.colors.first, gradient.colors.last],
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      bottomRight: Radius.circular(12),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: gradient.colors.first.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    '#$serialNumber',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),

            // Active routine badge
            if (isSelected)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.green600, AppColors.green500],
                    ),
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(12),
                      bottomLeft: Radius.circular(12),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.green600.withValues(alpha: 0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 14,
                        color: AppColors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'ACTIVE',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.white,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.fromLTRB(14, 38, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header row with avatar and title
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.teal700,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.teal700.withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(
                            color: AppColors.white,
                            width: 2.5,
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.self_improvement_rounded,
                            color: AppColors.white,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title.isEmpty ? 'Untitled routine' : title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                                height: 1.3,
                                color: headingColor,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (tags.isNotEmpty)
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: tags,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Action buttons
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Material(
                            color: accentSurface,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: onEdit,
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                child: Icon(
                                  Icons.edit_outlined,
                                  color: primaryTeal,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: AppColors.red50,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: onDelete,
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                child: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.red600,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // Description
                  Text(
                    desc,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: mutedColor,
                      fontSize: 12,
                      height: 1.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Divider
                  Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.transparent,
                          borderColor.withValues(alpha: 0.6),
                          AppColors.transparent,
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Stats grid
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          icon: Icons.today_rounded,
                          label: 'Days',
                          value: '${stats.dayCount}',
                          gradient: const LinearGradient(
                            colors: [AppColors.teal700, AppColors.teal600],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: StatCard(
                          icon: Icons.fitness_center_rounded,
                          label: 'YOGAS',
                          value: '${stats.exercises}',
                          gradient: const LinearGradient(
                            colors: [AppColors.teal600, AppColors.teal500],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          icon: Icons.timer_rounded,
                          label: 'Duration',
                          value: _fmtDuration(stats.seconds),
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.secondaryColor,
                              AppColors.teal600
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DateRangeCard(
                          start: start,
                          end: end,
                          fmt: _fmt,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.15),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        )),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
          ),
          child: content,
        ),
      ),
    );
  }
}
