// ignore_for_file: deprecated_member_use, non_constant_identifier_names

import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../styles/themes/app_colors.dart';

class SummaryTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  final String? subtitle;
  final double? trendDelta; 
  final bool dense;
  final bool loading;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? tooltip;
  final Gradient? borderGradient;
  final Gradient? fillGradient;
  final bool glassIcon;
  final Color? backgroundColor;

  final EdgeInsets? padding; 
  final bool showBorder;

  const SummaryTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.subtitle,
    this.trendDelta,
    this.dense = false,
    this.loading = false,
    this.onTap,
    this.onLongPress,
    this.tooltip,
    this.borderGradient,
    this.fillGradient,
    this.glassIcon = true,
    this.backgroundColor,
    this.padding,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final ultraNarrow = w < 120;
      final narrow = w < 200;

      final bgColor = backgroundColor ?? color.withValues(alpha: 0.06);
      final effectiveBg = _effectiveBackground(fillGradient, bgColor);
      final onBg = _onColorFor(effectiveBg);
      final labelColor = onBg.withValues(alpha: 0.92);
      final subColor = onBg.withValues(alpha: 0.72);
      final valueColor = onBg;

      final tr = trendDelta;
      final hasTrend = tr != null && !ultraNarrow;
      final isUp = (tr ?? 0) >= 0;
      final trendClrPref = isUp ? AppColors.green600 : AppColors.red600;
      final useTrendClr = _contrastRatio(trendClrPref, effectiveBg) >= 3.0;
      final trendClr = useTrendClr ? trendClrPref : onBg;

      final pad = padding ??
          (dense
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: 10)
              : const EdgeInsets.symmetric(horizontal: 14, vertical: 14));

      final gradientBorder = borderGradient ??
          LinearGradient(
            colors: [
              color.withValues(alpha: 0.9),
              color.withValues(alpha: 0.45),
              color.withValues(alpha: 0.9),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

      final labelStyle = GoogleFonts.poppins(
        fontSize: dense ? 11 : 12,
        color: labelColor,
        fontWeight: FontWeight.w600,
      );
      final subStyle = GoogleFonts.poppins(
        fontSize: dense ? 10 : 11,
        color: subColor,
        fontWeight: FontWeight.w400,
      );
      final valueStyle = GoogleFonts.poppins(
        fontSize: dense ? 13 : 15,
        fontWeight: FontWeight.w800,
        color: valueColor,
      );

      final iconBadge = glassIcon
          ? _GlassIconBadge(
              icon: icon, color: color, size: dense ? 32 : 36, blurSigma: 10)
          : _SolidIconBadge(
              icon: icon,
              color: color,
              size: dense ? 32 : 36,
              bg: color.withValues(alpha: 0.18),
            );

      final trendText = tr != null
          ? (isUp ? '+${tr.toStringAsFixed(1)}%' : '${tr.toStringAsFixed(1)}%')
          : '';

      final tooltipText = tooltip ?? '$label: $value';

      Widget trailing = Tooltip(
        message: tooltipText,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: valueStyle,
              softWrap: false,
              overflow: TextOverflow.fade,
            ),
            if (hasTrend) ...[
              const SizedBox(width: 6),
              Icon(
                isUp
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: dense ? 16 : 18,
                color: trendClr,
              ),
              if (!ultraNarrow) ...[
                const SizedBox(width: 2),
                Text(
                  trendText,
                  style: GoogleFonts.poppins(
                    fontSize: dense ? 11 : 12,
                    fontWeight: FontWeight.w800,
                    color: trendClr,
                  ),
                  softWrap: false,
                  overflow: TextOverflow.fade,
                ),
              ]
            ],
          ],
        ),
      );

      trailing = Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: trailing,
        ),
      );

      final textBlock = Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: labelStyle),
            if (subtitle != null && subtitle!.isNotEmpty)
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: subStyle,
              ),
          ],
        ),
      );

      final contentWide = Row(
        children: [
          iconBadge,
          const SizedBox(width: 10),
          textBlock,
          const SizedBox(width: 8),
          trailing,
        ],
      );

      final contentNarrow = Row(
        children: [
          iconBadge,
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: labelStyle),
                      if (subtitle != null && subtitle!.isNotEmpty)
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: subStyle,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(value, style: valueStyle),
                        if (hasTrend) ...[
                          const SizedBox(width: 4),
                          Icon(
                            isUp
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_downward_rounded,
                            size: dense ? 14 : 16,
                            color: trendClr,
                          ),
                          const SizedBox(width: 2),
                          if (!ultraNarrow)
                            Text(
                              trendText,
                              style: GoogleFonts.poppins(
                                fontSize: dense ? 10 : 11,
                                fontWeight: FontWeight.w800,
                                color: trendClr,
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );

      final contentUltra = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          iconBadge,
          const SizedBox(height: 6),
          FittedBox(
              fit: BoxFit.scaleDown, child: Text(label, style: labelStyle)),
          if (subtitle != null && subtitle!.isNotEmpty)
            FittedBox(
                fit: BoxFit.scaleDown, child: Text(subtitle!, style: subStyle)),
          const SizedBox(height: 6),
          FittedBox(
              fit: BoxFit.scaleDown, child: Text(value, style: valueStyle)),
        ],
      );

      final content = loading
          ? _Skeleton(dense: dense)
          : (ultraNarrow
              ? contentUltra
              : (narrow ? contentNarrow : contentWide));

      final semanticsTrend = hasTrend
          ? (isUp ? 'increased $trendText' : 'decreased $trendText')
          : '';
      final semanticsLabel = semanticsTrend.isNotEmpty
          ? '$label, $value, $semanticsTrend'
          : '$label, $value';

      return Semantics(
        button: onTap != null || onLongPress != null,
        label: semanticsLabel,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              gradient: showBorder ? gradientBorder : null,
              color: showBorder ? null : AppColors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Container(
              margin: showBorder ? const EdgeInsets.all(1.5) : EdgeInsets.zero,
              padding: pad,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                color: fillGradient == null ? effectiveBg : null,
                gradient: fillGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: content,
            ),
          ),
        ),
      );
    });
  }

  Color _onColorFor(Color bg) {
    const black = AppColors.black;
    const white = AppColors.white;
    final cb = _contrastRatio(black, bg);
    final cw = _contrastRatio(white, bg);
    return (cb >= cw) ? black : white;
  }

  Color _effectiveBackground(Gradient? g, Color fallback) {
    if (g == null) return fallback;
    if (g is LinearGradient && g.colors.isNotEmpty) {
      return _averageColors(g.colors);
    }
    return fallback;
  }

  Color _averageColors(List<Color> colors) {
    if (colors.isEmpty) return AppColors.white;
    double r = 0, g = 0, b = 0, a = 0;
    for (final c in colors) {
      r += c.red;
      g += c.green;
      b += c.blue;
      a += c.alpha;
    }
    final n = colors.length.toDouble();
    return Color.fromARGB(
      (a / n).round(),
      (r / n).round(),
      (g / n).round(),
      (b / n).round(),
    );
  }

  double _contrastRatio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final L1 = math.max(la, lb);
    final L2 = math.min(la, lb);
    return (L1 + 0.05) / (L2 + 0.05);
  }
}

class _GlassIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double blurSigma;

  const _GlassIconBadge({
    required this.icon,
    required this.color,
    required this.size,
    this.blurSigma = 10,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 2),
      child: Stack(
        alignment: Alignment.center,
        children: [
          BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
            child: Container(
              width: size,
              height: size,
              color: AppColors.white.withValues(alpha: 0.08),
            ),
          ),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border:
                  Border.all(color: color.withValues(alpha: 0.35), width: 1),
              gradient: RadialGradient(
                colors: [
                  AppColors.white.withValues(alpha: 0.22),
                  AppColors.transparent
                ],
                radius: 0.9,
              ),
            ),
          ),
          Icon(icon, color: color, size: size * 0.55),
        ],
      ),
    );
  }
}

class _SolidIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final Color bg;

  const _SolidIconBadge({
    required this.icon,
    required this.color,
    required this.size,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, color: color, size: size * 0.55),
    );
  }
}

class _Skeleton extends StatelessWidget {
  final bool dense;
  const _Skeleton({required this.dense});

  @override
  Widget build(BuildContext context) {
    final h = dense ? 12.0 : 14.0;
    return Row(
      children: [
        Container(
          width: dense ? 32 : 36,
          height: dense ? 32 : 36,
          decoration: const BoxDecoration(
              color: AppColors.black12, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _bar(90, h),
              const SizedBox(height: 6),
              _bar(60, h - 2),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _bar(64, h + 2),
      ],
    );
  }

  Widget _bar(double w, double h) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(width: w, height: h, color: AppColors.black12),
    );
  }
}
