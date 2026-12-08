import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/core/config/globals.dart';
import '../../../../app/core/config/product_ui_config.dart';
import '../../../../app/navigation/routes/routes.dart';
import '../../../../features/subscription/controller/subscription_controller.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../view/helpers/home_promo_card_assets.dart';
import '../../view/helpers/home_routine_select_opener.dart';
import '../../view/helpers/home_screen_theme.dart';
import '../../view/helpers/routine_program_remaining_helper.dart';

class YogaDayAccessCard extends StatefulWidget {
  static const _playYellow = Color(0xFFFFD700);
  static const _cardHeight = 200.0;

  final bool isCurrentDay;
  final VoidCallback? onTap;
  final bool isRoutineAvailable;
  final bool hasRoutine;
  final bool hasDay;

  const YogaDayAccessCard({
    super.key,
    required this.isCurrentDay,
    this.onTap,
    this.isRoutineAvailable = true,
    this.hasRoutine = true,
    this.hasDay = true,
  });

  @override
  State<YogaDayAccessCard> createState() => _YogaDayAccessCardState();
}

class _YogaDayAccessCardState extends State<YogaDayAccessCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _syncShimmerMotion();
  }

  void _syncShimmerMotion() {
    if (widget.isCurrentDay) {
      if (!_anim.isAnimating) _anim.repeat();
    } else {
      _anim.stop();
      _anim.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant YogaDayAccessCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isCurrentDay != widget.isCurrentDay) {
      _syncShimmerMotion();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  bool get _isRoutineExpired {
    final raw = Globals.sharedPreferences.getString('selectedRoutineJson');
    if (raw == null || raw.isEmpty) return false;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final endStr = map['end_date'] as String? ??
          map['endDate'] as String? ??
          map['end_time'] as String? ??
          map['expiry_date'] as String?;
      if (endStr == null || endStr.isEmpty) return false;
      final end = DateTime.tryParse(endStr);
      if (end == null) return false;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final endDay = DateTime(end.year, end.month, end.day);
      return endDay.difference(today).inDays < 0;
    } catch (_) {
      return false;
    }
  }

  bool get _noRoutineSelected => !widget.hasRoutine;

  bool get _noDaySelected => widget.hasRoutine && !widget.hasDay;

  bool get _canOpen =>
      widget.isCurrentDay &&
      widget.isRoutineAvailable &&
      !_isRoutineExpired &&
      !_noRoutineSelected &&
      !_noDaySelected;

  @override
  Widget build(BuildContext context) {
    final isLocked =
        !ProductUiConfig.hideSubscriptionUi && !widget.isRoutineAvailable;
    final hasActivePlan = SubscriptionController.hasSubscription;
    final canOpen = _canOpen;
    final isRoutineExpired = _isRoutineExpired;
    final noRoutineSelected = _noRoutineSelected;
    final noDaySelected = _noDaySelected;
    final isDark = HomeScreenTheme.isDark(context);
    final cardAsset = HomePromoCardAssets.yogaCard(context);

    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: canOpen && isDark
          ? BorderSide.none
          : HomeScreenTheme.lightThemeCardBorder(context),
    );

    final card = Material(
        elevation: isDark ? 3 : 0,
        shadowColor: AppColors.primaryColor.withValues(alpha: 0.2),
        shape: cardShape,
        clipBehavior: Clip.antiAlias,
        color: Colors.transparent,
        child: InkWell(
          onTap: noRoutineSelected || isRoutineExpired
              ? () => showHomeRoutineSelectModal(context, allowWhenSelected: true)
              : isLocked && !ProductUiConfig.hideSubscriptionUi
                  ? () => context.push(Routes.subscriptionPlan)
                  : (canOpen ? widget.onTap : null),
          child: SizedBox(
            height: YogaDayAccessCard._cardHeight,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  cardAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppColors.primaryColor,
                  ),
                ),
                if (!canOpen)
                  Container(
                    color: Colors.black.withValues(
                        alpha: noRoutineSelected
                            ? 0.6
                            : isRoutineExpired
                                ? 0.6
                                : isLocked
                                    ? 0.55
                                    : 0.45),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 16, 18),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: canOpen
                        ? _buildActiveContent(isDark: isDark)
                        : _buildLockedContent(
                            isDark: isDark,
                            isLocked: isLocked,
                            hasActivePlan: hasActivePlan,
                            isCurrentDay: widget.isCurrentDay,
                            isRoutineExpired: isRoutineExpired,
                            noRoutineSelected: noRoutineSelected,
                            noDaySelected: noDaySelected,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: canOpen
          ? _YogaCardRainbowBorder(animation: _anim, child: card)
          : card,
    );
  }

  Widget _buildActiveContent({required bool isDark}) {
    final remainingDays = RoutineProgramRemainingHelper.daysRemaining();
    final subColor = isDark
        ? AppColors.white.withValues(alpha: 0.95)
        : AppColors.black90;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ShimmerTitle(animation: _anim, isDark: isDark),
        const SizedBox(height: 14),
        _RunningBorderPlayButton(animation: _anim, isDark: isDark),
        if (remainingDays != null) ...[
          const SizedBox(height: 10),
          Text(
            remainingDays == 1
                ? '1 day left in your program'
                : '$remainingDays days left in your program',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: subColor,
              shadows: isDark
                  ? [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 6,
                      ),
                    ]
                  : null,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLockedContent({
    required bool isDark,
    required bool isLocked,
    required bool hasActivePlan,
    required bool isCurrentDay,
    required bool isRoutineExpired,
    required bool noRoutineSelected,
    required bool noDaySelected,
  }) {
    final title = noRoutineSelected
        ? 'No routine selected'
        : isRoutineExpired
            ? 'Routine ended'
            : isLocked
                ? 'Routine locked'
                : noDaySelected
                    ? 'Pick a day'
                    : 'Only today\'s routine';
    final subtitle = noRoutineSelected
        ? 'Choose a routine'
        : isRoutineExpired
            ? 'Choose a new routine'
            : isLocked
                ? (hasActivePlan ? 'Upgrade your plan' : 'Select a plan')
                : noDaySelected
                    ? 'Pick today on the calendar'
                    : 'Pick today on the calendar';

    final fg = isDark ? AppColors.white : AppColors.headingColor;
    final fgMuted = isDark
        ? AppColors.white.withValues(alpha: 0.9)
        : AppColors.grey600;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          noRoutineSelected || isRoutineExpired
              ? Icons.assignment_outlined
              : Icons.lock,
          size: isCurrentDay || noRoutineSelected || isRoutineExpired ? 40 : 36,
          color: fg,
        ),
        const SizedBox(height: 10),
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: fgMuted,
          ),
        ),
      ],
    );
  }
}

class _ShimmerTitle extends StatelessWidget {
  const _ShimmerTitle({required this.animation, required this.isDark});

  final Animation<double> animation;
  final bool isDark;

  static const _shimmerColorsDark = [
    Color(0xFFFFFFFF),
    Color(0xFFFFF3B0),
    Color(0xFFFFD700),
    Color(0xFF80FFEA),
    Color(0xFFFFFFFF),
    Color(0xFFFFAB00),
    Color(0xFFFFFFFF),
  ];

  static const _shimmerColorsLight = [
    Color(0xFF004C4C),
    Color(0xFF006666),
    AppColors.tealCyan,
    Color(0xFFFFAB00),
    Color(0xFF006666),
    Color(0xFF004C4C),
  ];

  @override
  Widget build(BuildContext context) {
    final textStyle = GoogleFonts.poppins(
      fontSize: 24,
      fontWeight: FontWeight.w800,
      height: 1.1,
      letterSpacing: -0.3,
      color: isDark ? AppColors.white : const Color(0xFF004C4C),
    );

    final shimmerColors =
        isDark ? _shimmerColorsDark : _shimmerColorsLight;
    final shimmerStops = List<double>.generate(
      shimmerColors.length,
      (i) => i / (shimmerColors.length - 1),
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final slide = animation.value * 2.4 - 0.7;
        return Stack(
          children: [
            Text(
              'lets do yoga',
              style: textStyle.copyWith(
                shadows: isDark
                    ? [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : [
                        Shadow(
                          color: Colors.white.withValues(alpha: 0.9),
                          blurRadius: 4,
                        ),
                      ],
              ),
            ),
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) {
                return LinearGradient(
                  begin: Alignment(slide - 1.2, 0),
                  end: Alignment(slide + 1.2, 0),
                  colors: shimmerColors,
                  stops: shimmerStops,
                  tileMode: TileMode.mirror,
                ).createShader(bounds);
              },
              child: Text('lets do yoga', style: textStyle),
            ),
          ],
        );
      },
    );
  }
}

/// Rotating multi-color frame around the active yoga card.
class _YogaCardRainbowBorder extends StatelessWidget {
  const _YogaCardRainbowBorder({
    required this.animation,
    required this.child,
  });

  final Animation<double> animation;
  final Widget child;

  static const _radius = 17.0;
  static const _pad = 2.5;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_radius),
            gradient: SweepGradient(
              transform: GradientRotation(animation.value * math.pi * 2),
              colors: const [
                AppColors.tealEnd,
                AppColors.greenBright,
                AppColors.amberAccent,
                AppColors.teal400,
                AppColors.tealEnd,
              ],
            ),
          ),
          padding: const EdgeInsets.all(_pad),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_radius - _pad),
            child: child,
          ),
        );
      },
    );
  }
}

class _RunningBorderPlayButton extends StatelessWidget {
  const _RunningBorderPlayButton({
    required this.animation,
    required this.isDark,
  });

  final Animation<double> animation;
  final bool isDark;

  static const _size = 76.0;
  static const _borderWidth = 3.5;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _size,
      height: _size,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: animation.value * math.pi * 2,
                child: Container(
                  width: _size,
                  height: _size,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(
                      colors: [
                        YogaDayAccessCard._playYellow,
                        Color(0xFFFFAB00),
                        Colors.transparent,
                        Colors.transparent,
                        YogaDayAccessCard._playYellow,
                      ],
                      stops: [0.0, 0.1, 0.38, 0.62, 1.0],
                    ),
                  ),
                ),
              ),
              Container(
                width: _size - (_borderWidth * 2),
                height: _size - (_borderWidth * 2),
                decoration: BoxDecoration(
                  color: isDark ? Colors.black : Colors.white,
                  shape: BoxShape.circle,
                  border: isDark
                      ? null
                      : Border.all(color: AppColors.grey200),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: YogaDayAccessCard._playYellow,
                  size: 40,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
