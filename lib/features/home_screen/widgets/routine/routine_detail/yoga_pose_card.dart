import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../app/core/config/product_ui_config.dart';
import '../../../../../styles/themes/app_colors.dart';
import '../../../view/helpers/home_screen_theme.dart';
import 'yoga_pose_grid_layout.dart';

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
  });

  @override
  Widget build(BuildContext context) {
    final accent = HomeScreenTheme.detailPrimary(context);
    final contentAvailable =
        ProductUiConfig.planGatedContentAvailable(isAvailable);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg =
        isDark ? const Color(0xFF151B1E) : HomeScreenTheme.cardSurface(context);

    // For test users: never mark done/blocked/partial — always "Start".
    // Accuracy is still shown when available.
    final effCompleted = isTestUser ? false : isCompleted;
    final effBlocked = isTestUser ? false : isBlockedIncomplete;
    final effPartial = isTestUser ? false : isPartialProgress;
    final effLabel = isTestUser ? 'Start' : actionLabel;

    final showProgressMeta = (effCompleted || effPartial) &&
        achievedSecondsTotal != null &&
        requiredSecondsTotal != null;
    final metaText = showProgressMeta
        ? '$sets sets • ${seconds}s • $achievedSecondsTotal/$requiredSecondsTotal s'
        : '$sets sets • ${seconds}s each';

    final percent = effCompleted
        ? (timePercent > 0 ? timePercent : 100)
        : timePercent;
    final showProgressUi = (effCompleted || effPartial) && percent > 0;
    final showTestAccuracy = isTestUser && accuracy != null && accuracy! > 0;
    final progressColor =
        effCompleted ? AppColors.green600 : AppColors.orange;
    final canTap = isTestUser
        ? onStart != null && contentAvailable
        : onStart != null &&
            contentAvailable &&
            !effCompleted &&
            !effBlocked;

    final borderColor = effCompleted
        ? AppColors.green600.withValues(alpha: 0.75)
        : effPartial
            ? AppColors.orange.withValues(alpha: 0.65)
            : effBlocked
                ? AppColors.grey.withValues(alpha: 0.5)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : AppColors.grey300);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Material(
      color: cardBg,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: borderColor,
          width: effCompleted ? 1.5 : (isDark ? 1 : 1.2),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: canTap ? onStart : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: YogaPoseGridLayout.imageFlex,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _PoseImage(imageUrl: imageUrl, accent: accent),
                  if (effCompleted)
                    const Positioned(
                      top: 8,
                      left: 8,
                      child: _CircleBadge(
                        color: AppColors.green600,
                        child: Icon(Icons.check, color: Colors.white, size: 14),
                      ),
                    ),
                  if (!contentAvailable)
                    Positioned.fill(
                      child: ColoredBox(
                        color: Colors.black.withValues(alpha: 0.45),
                        child: const Icon(Icons.lock_rounded, color: Colors.white70),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: YogaPoseGridLayout.footerFlex,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      yogaName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: HomeScreenTheme.bodyText(context),
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 11,
                          color: HomeScreenTheme.mutedText(context),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            metaText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              fontWeight: FontWeight.w500,
                              color: HomeScreenTheme.mutedText(context),
                              height: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (showProgressUi || showTestAccuracy) ...[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (showProgressUi)
                                Text(
                                  '$percent%',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: progressColor,
                                    height: 1,
                                  ),
                                ),
                              if (accuracy != null && accuracy! > 0)
                                Text(
                                  '${accuracy!.round()}% acc',
                                  style: GoogleFonts.poppins(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w500,
                                    color: HomeScreenTheme.mutedText(context),
                                    height: 1.1,
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const Spacer(),
                        _ActionButton(
                          isCompleted: effCompleted,
                          isAvailable: contentAvailable,
                          canStart: canTap,
                          accent: accent,
                          label: effLabel,
                          isBlocked: effBlocked,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (showProgressUi)
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(14),
                  bottomRight: Radius.circular(14),
                ),
                child: LinearProgressIndicator(
                  value: (percent / 100).clamp(0.0, 1.0),
                  minHeight: 4,
                  backgroundColor: progressColor.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
          ],
        ),
      ),
    ),
    );
  }
}

class _PoseImage extends StatelessWidget {
  const _PoseImage({required this.imageUrl, required this.accent});

  final String? imageUrl;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return ColoredBox(
        color: HomeScreenTheme.accentSurface(context),
        child: Icon(Icons.self_improvement, color: accent, size: 32),
      );
    }
    return Image.network(
      imageUrl!,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => ColoredBox(
        color: HomeScreenTheme.accentSurface(context),
        child: Icon(Icons.self_improvement, color: accent, size: 32),
      ),
    );
  }
}

class _CircleBadge extends StatelessWidget {
  const _CircleBadge({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Center(child: child),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.isCompleted,
    required this.isAvailable,
    required this.canStart,
    required this.accent,
    required this.label,
    this.isBlocked = false,
  });

  final bool isCompleted;
  final bool isAvailable;
  final bool canStart;
  final Color accent;
  final String label;
  final bool isBlocked;

  @override
  Widget build(BuildContext context) {
    final contentAvailable =
        ProductUiConfig.planGatedContentAvailable(isAvailable);
    if (isCompleted) {
      return _pill(
        bg: accent,
        fg: Colors.white,
        border: accent,
        icon: Icons.check_rounded,
        label: 'Done',
        filled: true,
      );
    }
    if (!contentAvailable) {
      return _pill(
        bg: Colors.transparent,
        fg: HomeScreenTheme.mutedText(context),
        border: HomeScreenTheme.border(context),
        icon: Icons.lock_outline,
        label: 'Upgrade',
        filled: false,
      );
    }
    if (isBlocked) {
      return _pill(
        bg: AppColors.grey.withValues(alpha: 0.12),
        fg: HomeScreenTheme.mutedText(context),
        border: HomeScreenTheme.border(context),
        icon: Icons.block,
        label: label,
        filled: false,
      );
    }
    final isContinue = label == 'Continue';
    return _pill(
      bg: isContinue ? accent.withValues(alpha: 0.12) : Colors.transparent,
      fg: accent,
      border: accent.withValues(alpha: 0.65),
      icon: isContinue ? Icons.replay_rounded : Icons.play_arrow_rounded,
      label: label,
      filled: false,
      iconInCircle: !isContinue,
    );
  }

  Widget _pill({
    required Color bg,
    required Color fg,
    required Color border,
    required IconData icon,
    required String label,
    required bool filled,
    bool iconInCircle = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? bg : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (iconInCircle)
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: fg.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 12, color: fg),
            )
          else
            Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
