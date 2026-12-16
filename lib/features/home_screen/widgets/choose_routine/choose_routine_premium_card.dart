import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../model/yoga_routine.dart';
import '../../utils/routine_image_url.dart';

/// Premium animated routine card for the Choose Routine full-page list.
class ChooseRoutinePremiumCard extends StatefulWidget {
  const ChooseRoutinePremiumCard({
    super.key,
    required this.routine,
    required this.totalDays,
    required this.participantCount,
    required this.isSelected,
    required this.isSaving,
    required this.selectEnabled,
    required this.onOpenPreview,
    required this.onSelect,
    this.animationIndex = 0,
    this.headerTrailing,
  });

  final YogaRoutine routine;
  final int totalDays;
  final int participantCount;
  final bool isSelected;
  final bool isSaving;
  final bool selectEnabled;
  final VoidCallback onOpenPreview;
  final VoidCallback onSelect;
  final int animationIndex;
  final Widget? headerTrailing;

  @override
  State<ChooseRoutinePremiumCard> createState() =>
      _ChooseRoutinePremiumCardState();
}

class _ChooseRoutinePremiumCardState extends State<ChooseRoutinePremiumCard>
    with TickerProviderStateMixin {
  static const _entranceDuration = Duration(milliseconds: 420);
  static const _staggerMs = 75;

  late final AnimationController _entrance;
  late final Animation<double> _entranceFade;
  late final Animation<double> _entranceSlide;
  late final Animation<double> _imageScale;

  late final AnimationController _press;
  late final Animation<double> _pressScale;

  bool _wasSelected = false;

  @override
  void initState() {
    super.initState();
    _wasSelected = widget.isSelected;

    _entrance = AnimationController(vsync: this, duration: _entranceDuration);
    _entranceFade = CurvedAnimation(
      parent: _entrance,
      curve: Curves.easeOutCubic,
    );
    _entranceSlide = Tween<double>(begin: 14, end: 0).animate(
      CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic),
    );
    _imageScale = Tween<double>(begin: 0.94, end: 1).animate(
      CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic),
    );

    _press = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
      reverseDuration: const Duration(milliseconds: 130),
    );
    _pressScale = Tween<double>(begin: 1, end: 0.98).animate(
      CurvedAnimation(parent: _press, curve: Curves.easeInOut),
    );

    final delay = Duration(
      milliseconds: _staggerMs * widget.animationIndex.clamp(0, 14),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Future<void>.delayed(delay).then((_) {
        if (mounted) _entrance.forward();
      });
    });
  }

  @override
  void dispose() {
    _entrance.dispose();
    _press.dispose();
    super.dispose();
  }

  void _onPreviewTapDown(TapDownDetails _) {
    if (_entrance.value < 1) return;
    _press.forward();
  }

  void _onPreviewTapUp(TapUpDetails _) {
    _press.reverse();
  }

  void _onPreviewTapCancel() {
    _press.reverse();
  }

  String get _categoryLabel {
    final raw = (widget.routine.activityType ?? '').trim();
    if (raw.isEmpty) return 'Basic';
    return raw.toLowerCase().contains('custom') ? 'Custom' : 'Basic';
  }

  String get _difficultyLabel {
    final d = widget.routine.difficulty.toLowerCase();
    if (d.contains('beginner') || d.contains('easy')) return 'Beginner';
    if (d.contains('intermediate') || d.contains('medium')) {
      return 'Intermediate';
    }
    if (d.contains('advanced') || d.contains('hard')) return 'Advanced';
    if (widget.routine.difficulty.isNotEmpty) {
      return widget.routine.difficulty;
    }
    return 'Beginner';
  }

  String get _participantLabel {
    final n = widget.participantCount;
    return n == 1 ? '1 participant' : '$n participants';
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = resolveRoutineImageUrl(widget.routine);
    final days = widget.totalDays > 0 ? widget.totalDays : 7;
    final selected = widget.isSelected;

    return AnimatedBuilder(
      animation: Listenable.merge([_entranceFade, _pressScale]),
      builder: (context, child) {
        return Opacity(
          opacity: _entranceFade.value,
          child: Transform.translate(
            offset: Offset(0, _entranceSlide.value),
            child: Transform.scale(
              scale: _pressScale.value,
              alignment: Alignment.center,
              child: child,
            ),
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: selected
                ? const [Color(0xFF1E2F52), Color(0xFF152238)]
                : const [Color(0xFF18233D), Color(0xFF101929)],
          ),
          border: Border.all(
            color: selected
                ? const Color(0xFF6BB8D9).withValues(alpha: 0.42)
                : AppColors.white.withValues(alpha: 0.11),
            width: selected ? 1.2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? const Color(0xFF3D8FB0).withValues(alpha: 0.18)
                  : AppColors.black.withValues(alpha: 0.32),
              blurRadius: selected ? 14 : 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth;
            final imageWidth = cardWidth * 0.33;

            return Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTapDown: _onPreviewTapDown,
                        onTapUp: _onPreviewTapUp,
                        onTapCancel: _onPreviewTapCancel,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          widget.onOpenPreview();
                        },
                        behavior: HitTestBehavior.opaque,
                        child: AnimatedBuilder(
                          animation: _imageScale,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _imageScale.value,
                              alignment: Alignment.bottomCenter,
                              child: child,
                            );
                          },
                          child: SizedBox(
                            width: imageWidth,
                            height: 108,
                            child: _RoutinePoseImage(imageUrl: imageUrl),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTapDown: _onPreviewTapDown,
                          onTapUp: _onPreviewTapUp,
                          onTapCancel: _onPreviewTapCancel,
                          onTap: () {
                            HapticFeedback.lightImpact();
                            widget.onOpenPreview();
                          },
                          behavior: HitTestBehavior.opaque,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.headerTrailing != null)
                                Row(
                                  children: [
                                    const Spacer(),
                                    widget.headerTrailing!,
                                  ],
                                ),
                              Text(
                                widget.routine.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                  height: 1.22,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _CategoryBadge(label: _categoryLabel),
                              const SizedBox(height: 8),
                              _MetaChip(
                                icon: Icons.bar_chart_rounded,
                                label: _difficultyLabel,
                              ),
                              const SizedBox(height: 5),
                              _MetaChip(
                                icon: Icons.people_outline_rounded,
                                label: _participantLabel,
                              ),
                              const SizedBox(height: 5),
                              _MetaChip(
                                icon: Icons.schedule_rounded,
                                label: '$days days',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _AnimatedSelectButton(
                      isSelected: selected,
                      isSaving: widget.isSaving,
                      enabled: widget.selectEnabled,
                      onPressed: widget.onSelect,
                      selectionPulse: selected && !_wasSelected,
                      onPulseEnd: () => _wasSelected = selected,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant ChooseRoutinePremiumCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected && !oldWidget.isSelected) {
      _wasSelected = false;
    }
  }
}

class _RoutinePoseImage extends StatelessWidget {
  const _RoutinePoseImage({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return const _FallbackYogaIcon();
    }
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      placeholder: (_, __) => const _FallbackYogaIcon(),
      errorWidget: (_, __, ___) => const _FallbackYogaIcon(),
    );
  }
}

class _FallbackYogaIcon extends StatelessWidget {
  const _FallbackYogaIcon();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        Icons.self_improvement_outlined,
        size: 44,
        color: AppColors.white.withValues(alpha: 0.38),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF7AD4E8).withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFF7AD4E8).withValues(alpha: 0.28),
        ),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: const Color(0xFFB8E8F4),
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 13,
          color: AppColors.white.withValues(alpha: 0.5),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.white.withValues(alpha: 0.68),
            ),
          ),
        ),
      ],
    );
  }
}

class _AnimatedSelectButton extends StatefulWidget {
  const _AnimatedSelectButton({
    required this.isSelected,
    required this.isSaving,
    required this.enabled,
    required this.onPressed,
    this.selectionPulse = false,
    this.onPulseEnd,
  });

  final bool isSelected;
  final bool isSaving;
  final bool enabled;
  final VoidCallback onPressed;
  final bool selectionPulse;
  final VoidCallback? onPulseEnd;

  @override
  State<_AnimatedSelectButton> createState() => _AnimatedSelectButtonState();
}

class _AnimatedSelectButtonState extends State<_AnimatedSelectButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
  }

  @override
  void didUpdateWidget(covariant _AnimatedSelectButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectionPulse && !oldWidget.selectionPulse) {
      _pulse.forward(from: 0).then((_) {
        widget.onPulseEnd?.call();
      });
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.enabled
          ? () {
              HapticFeedback.selectionClick();
              widget.onPressed();
            }
          : null,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          final scale = 1 + (_pulse.value * 0.04);
          return Transform.scale(scale: scale, child: child);
        },
        child: Builder(
          builder: (context) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final innerBg = isDark
                ? const Color(0xFF101929).withValues(alpha: 0.94)
                : AppColors.white;
            final borderColors = widget.isSelected
                ? [
                    AppColors.grey.withValues(alpha: isDark ? 0.85 : 1),
                    AppColors.grey400.withValues(alpha: isDark ? 0.65 : 0.85),
                    AppColors.grey.withValues(alpha: isDark ? 0.85 : 1),
                  ]
                : [
                    AppColors.grey300,
                    AppColors.grey400,
                    AppColors.grey300,
                    AppColors.grey400,
                  ];
            final fg = widget.isSelected
                ? (isDark
                    ? AppColors.white.withValues(alpha: 0.78)
                    : AppColors.grey600)
                : (isDark
                    ? const Color(0xFFB8E8F4)
                    : AppColors.deepIndigo);

            return DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: borderColors,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(1.5),
                child: Material(
                  color: innerBg,
                  borderRadius: BorderRadius.circular(13.5),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.isSaving)
                          SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: fg,
                            ),
                          )
                        else
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            transitionBuilder: (child, anim) =>
                                ScaleTransition(scale: anim, child: child),
                            child: Icon(
                              widget.isSelected
                                  ? Icons.check_circle
                                  : Icons.check,
                              key: ValueKey(widget.isSelected),
                              size: 17,
                              color: fg,
                            ),
                          ),
                        const SizedBox(width: 7),
                        Text(
                          widget.isSaving
                              ? 'Saving…'
                              : (widget.isSelected ? 'Selected' : 'Select'),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

int countRoutineDaysForCard(YogaRoutine r) {
  final meta = r.metadata ?? const <String, dynamic>{};
  final keys = meta.keys
      .map((k) {
        final m = RegExp(r'day\s*(\d+)', caseSensitive: false).firstMatch(k);
        return m != null ? int.tryParse(m.group(1)!) : null;
      })
      .whereType<int>()
      .toSet()
      .length;
  return keys;
}

int countUniquePosesForCard(YogaRoutine r) {
  final meta = r.metadata ?? const <String, dynamic>{};
  final ids = <int>{};
  for (final entry in meta.entries) {
    final items = entry.value;
    if (items is! List) continue;
    for (final it in items) {
      if (it is Map) {
        final id = it['yoga_id'];
        final parsed = id is int ? id : int.tryParse('$id');
        if (parsed != null) ids.add(parsed);
      }
    }
  }
  return ids.isEmpty ? 1 : ids.length;
}