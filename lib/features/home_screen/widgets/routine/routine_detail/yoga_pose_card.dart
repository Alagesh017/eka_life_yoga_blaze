import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../app/core/config/product_ui_config.dart';
import '../../../../../styles/themes/app_colors.dart';
import '../../../view/helpers/home_screen_theme.dart';

/// Library-style pose row card (Pose Tracker & Library).
class YogaPoseCard extends StatelessWidget {
  final String yogaName;
  final int sets;
  final int seconds;
  final bool isCompleted;
  final bool isTestUser;
  final VoidCallback? onStart;
  final String? imageUrl;
  final double? accuracy;
  final bool isAvailable;
  final int? achievedSecondsTotal;
  final int? requiredSecondsTotal;
  final int timePercent;
  final String actionLabel;
  final bool isPartialProgress;
  final bool isBlockedIncomplete;
  /// Env test mode: keep normal badges but allow Start/Redo on every pose.
  final bool allowRepeatStart;

  const YogaPoseCard({
    super.key,
    required this.yogaName,
    required this.sets,
    required this.seconds,
    required this.isCompleted,
    this.isTestUser = false,
    this.onStart,
    this.imageUrl,
    this.accuracy,
    this.isAvailable = true,
    this.achievedSecondsTotal,
    this.requiredSecondsTotal,
    this.timePercent = 0,
    this.actionLabel = 'Start',
    this.isPartialProgress = false,
    this.isBlockedIncomplete = false,
    this.allowRepeatStart = false,
  });

  String _statusLabel(bool effCompleted, bool effPartial, bool effBlocked) {
    if (isTestUser) return 'Active';
    if (effCompleted) return 'Complete';
    if (effBlocked) return 'Incomplete';
    if (effPartial) return 'Active';
    return 'Not started';
  }

  @override
  Widget build(BuildContext context) {
    final accent = HomeScreenTheme.detailPrimary(context);
    final contentAvailable = allowRepeatStart
        ? true
        : ProductUiConfig.planGatedContentAvailable(isAvailable);
    final isDark = HomeScreenTheme.isDark(context);

    final effCompleted = isTestUser ? false : isCompleted;
    final effBlocked = isTestUser ? false : isBlockedIncomplete;
    final effPartial = isTestUser ? false : isPartialProgress;
    final effLabel = isTestUser
        ? 'Start'
        : (allowRepeatStart && isCompleted)
            ? 'Redo'
            : actionLabel;

    final percent = effCompleted
        ? (timePercent > 0 ? timePercent : 100)
        : timePercent;
    final progressValue = (percent / 100).clamp(0.0, 1.0);
    final showBar = progressValue > 0 || effCompleted;

    final progressColor =
        effCompleted ? AppColors.green600 : AppColors.orange;
    final percentLabel = percent.clamp(0, 100);
    final status = _statusLabel(effCompleted, effPartial, effBlocked);
    final unrestricted = isTestUser || allowRepeatStart;
    final canTap = unrestricted
        ? onStart != null && contentAvailable
        : onStart != null &&
            contentAvailable &&
            !effCompleted &&
            !effBlocked;

    final cardBg = isDark ? const Color(0xFF1A2228) : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.grey200;

    return Material(
      color: cardBg,
      elevation: isDark ? 0 : 0.5,
      shadowColor: Colors.black.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: canTap ? onStart : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PoseThumb(
                    imageUrl: imageUrl,
                    accent: accent,
                    isDark: isDark,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          yogaName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: HomeScreenTheme.bodyText(context),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          status,
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: HomeScreenTheme.mutedText(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (showBar) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: effCompleted ? 1.0 : progressValue,
                          minHeight: 5,
                          backgroundColor: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : AppColors.grey200,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(progressColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$percentLabel%',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: progressColor,
                      ),
                    ),
                  ],
                ),
              ],
              const Spacer(),
              Align(
                alignment: Alignment.bottomRight,
                child: _CompactAction(
                  isCompleted: effCompleted,
                  isAvailable: contentAvailable,
                  canStart: canTap,
                  accent: accent,
                  label: effLabel,
                  isBlocked: effBlocked,
                  allowRepeatStart: allowRepeatStart,
                  onPressed: canTap ? onStart : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PoseThumb extends StatelessWidget {
  const _PoseThumb({
    required this.imageUrl,
    required this.accent,
    required this.isDark,
  });

  final String? imageUrl;
  final Color accent;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? const Color(0xFF243442)
        : const Color(0xFFE8EEF4);

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 48,
        height: 48,
        child: (imageUrl == null || imageUrl!.isEmpty)
            ? ColoredBox(
                color: bg,
                child: const Icon(
                  Icons.self_improvement,
                  color: Color(0xFF1A2B4A),
                  size: 26,
                ),
              )
            : Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => ColoredBox(
                  color: bg,
                  child: Icon(Icons.self_improvement, color: accent, size: 26),
                ),
              ),
      ),
    );
  }
}

class _CompactAction extends StatelessWidget {
  const _CompactAction({
    required this.isCompleted,
    required this.isAvailable,
    required this.canStart,
    required this.accent,
    required this.label,
    required this.isBlocked,
    this.allowRepeatStart = false,
    this.onPressed,
  });

  final bool isCompleted;
  final bool isAvailable;
  final bool canStart;
  final Color accent;
  final String label;
  final bool isBlocked;
  final bool allowRepeatStart;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final contentAvailable =
        ProductUiConfig.planGatedContentAvailable(isAvailable);

    if (isCompleted && !allowRepeatStart) {
      return _miniButton(
        context,
        label: 'Done',
        enabled: false,
        filled: true,
        fg: Colors.white,
        bg: AppColors.green600,
      );
    }
    if (!contentAvailable && !allowRepeatStart) {
      return _miniButton(
        context,
        label: 'Lock',
        enabled: false,
        filled: false,
        fg: HomeScreenTheme.mutedText(context),
        bg: Colors.transparent,
      );
    }
    if (isBlocked && !allowRepeatStart) {
      return _miniButton(
        context,
        label: 'Done',
        enabled: false,
        filled: false,
        fg: HomeScreenTheme.mutedText(context),
        bg: Colors.transparent,
      );
    }

    final isContinue = label == 'Continue';
    final isStart = label == 'Start' || label == 'Redo';
    final filled = isContinue || isStart;
    return _miniButton(
      context,
      label: label,
      enabled: canStart,
      filled: filled,
      fg: filled ? Colors.white : accent,
      bg: isContinue
          ? AppColors.orange
          : isStart
              ? const Color(0xFF1A2B4A)
              : Colors.transparent,
      onPressed: onPressed,
    );
  }

  Widget _miniButton(
    BuildContext context, {
    required String label,
    required bool enabled,
    required bool filled,
    required Color fg,
    required Color bg,
    VoidCallback? onPressed,
  }) {
    return Material(
      color: filled ? bg : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: filled
                ? null
                : Border.all(
                    color: HomeScreenTheme.border(context),
                  ),
          ),
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: enabled ? fg : fg.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}