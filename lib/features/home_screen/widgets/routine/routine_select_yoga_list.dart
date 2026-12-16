import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../model/yoga_pose.dart';
import '../../model/yoga_routine.dart';
import '../../../../app/core/config/product_ui_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';

import 'routine_select_shared.dart';

const String _kYogaImageBase =
    'https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/';

String resolvePoseImageUrl(String? raw) {
  final p = (raw ?? '').trim();
  if (p.isEmpty) return '';
  if (p.startsWith('http://') || p.startsWith('https://')) return p;
  return '$_kYogaImageBase${p.replaceFirst(RegExp(r'^/+'), '')}';
}

class YogaList extends StatefulWidget {
  final YogaRoutine routine;
  final Map<int, YogaPose> poseMap;
  final Color accent;
  final List<int> allowedDays;

  const YogaList({
    super.key,
    required this.routine,
    required this.poseMap,
    required this.accent,
    required this.allowedDays,
  });

  @override
  State<YogaList> createState() => _YogaListState();
}

class _YogaListState extends State<YogaList> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = 0;
  }

  @override
  Widget build(BuildContext context) {
    final dark = HomeScreenTheme.isDark(context);
    final accent = HomeScreenTheme.detailPrimary(context);
    final muted = HomeScreenTheme.mutedText(context);
    final heading = HomeScreenTheme.headingText(context);
    final cardBg = HomeScreenTheme.cardSurface(context);
    final borderColor = HomeScreenTheme.border(context);

    final allEntries = (widget.routine.metadata ?? const <String, dynamic>{})
        .entries
        .toList()
      ..sort((a, b) => dayNumber(a.key).compareTo(dayNumber(b.key)));

    if (allEntries.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardBg.withValues(alpha: dark ? 0.85 : 1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Text(
          'No content in this routine.',
          style: TextStyle(
            color: muted,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      );
    }

    final selectedEntry = allEntries[_selectedIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          primary: false,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: List.generate(allEntries.length, (index) {
              final entry = allEntries[index];
              final isSelected = index == _selectedIndex;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _selectedIndex = index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? LinearGradient(
                              colors: [
                                accent.withValues(alpha: dark ? 0.85 : 0.92),
                                accent.withValues(alpha: dark ? 0.55 : 0.72),
                              ],
                            )
                          : null,
                      color: isSelected
                          ? null
                          : (dark
                              ? const Color(0xFF141414)
                              : AppColors.white),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? accent.withValues(alpha: 0.5)
                            : borderColor,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 15,
                          color: isSelected
                              ? (dark ? AppColors.white : AppColors.deepIndigo)
                              : heading.withValues(alpha: 0.85),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          prettyDay(entry.key),
                          style: TextStyle(
                            color: isSelected
                                ? (dark ? AppColors.white : AppColors.deepIndigo)
                                : heading,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: accent.withValues(alpha: dark ? 0.35 : 0.4),
                  ),
                ),
                child: Icon(Icons.calendar_today_rounded,
                    size: 13, color: heading.withValues(alpha: 0.9)),
              ),
              const SizedBox(width: 8),
              Text(
                prettyDay(selectedEntry.key),
                style: TextStyle(
                  color: heading,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Divider(thickness: 1, color: borderColor),
              ),
            ],
          ),
        ),
        for (final item in (selectedEntry.value as List<dynamic>))
          YogaRow(
            item: item as Map<String, dynamic>,
            poseMap: widget.poseMap,
            accent: accent,
          ),
      ],
    );
  }
}

class YogaRow extends StatelessWidget {
  final Map<String, dynamic> item;
  final Map<int, YogaPose> poseMap;
  final Color accent;

  const YogaRow({
    super.key,
    required this.item,
    required this.poseMap,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final dark = HomeScreenTheme.isDark(context);
    final cardBg = HomeScreenTheme.cardSurface(context);
    final borderColor = HomeScreenTheme.border(context);
    final heading = HomeScreenTheme.headingText(context);

    final yogaId = item['yoga_id'] as int?;
    final pose = yogaId != null ? poseMap[yogaId] : null;
    final yogaDetail = item['yoga_detail'] as Map<String, dynamic>?;
    final isAvailable = ProductUiConfig.planGatedContentAvailable(
      yogaDetail?['is_available'] as bool? ?? true,
    );

    final String title = (() {
      final t = pose?.title.trim();
      if (t != null && t.isNotEmpty) return t;
      if (yogaId != null) return 'Yoga #$yogaId';
      return 'Yoga';
    })();

    final int? sets = (item['sets'] as num?)?.toInt();
    final int? seconds = (item['seconds'] as num?)?.toInt();
    final imageUrl = resolvePoseImageUrl(pose?.imagePath);
    final bool hasImage = imageUrl.isNotEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxPillsWidth = (constraints.maxWidth * 0.46).clamp(120.0, 260.0);

        return Stack(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: isAvailable
                    ? (dark
                        ? const Color(0xFF141414)
                        : cardBg)
                    : (dark
                        ? AppColors.darkSurface.withValues(alpha: 0.6)
                        : AppColors.grey200.withValues(alpha: 0.5)),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isAvailable
                      ? borderColor
                      : (dark
                          ? borderColor
                          : AppColors.grey400.withValues(alpha: 0.6)),
                ),
                boxShadow: dark
                    ? null
                    : [
                        BoxShadow(
                          color: AppColors.black.withValues(alpha: 0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Opacity(
                opacity: isAvailable ? 1.0 : 0.55,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 58,
                      height: 58,
                      child: hasImage
                          ? CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.contain,
                              alignment: Alignment.center,
                              placeholder: (_, __) => _PosePlaceholder(accent),
                              errorWidget: (_, __, ___) =>
                                  _PosePlaceholder(accent),
                            )
                          : _PosePlaceholder(accent),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: heading,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxPillsWidth),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.end,
                        children: [
                          _ThemedStatChip(
                            icon: Icons.repeat,
                            label: '${sets ?? '-'} sets',
                            accent: accent,
                            dark: dark,
                          ),
                          _ThemedStatChip(
                            icon: Icons.timer_outlined,
                            label: '${seconds ?? '-'}s',
                            accent: accent,
                            dark: dark,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!isAvailable)
              Positioned.fill(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: HomeScreenTheme.overlayLocked(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.orange,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Upgrade plan',
                        style: TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PosePlaceholder extends StatelessWidget {
  const _PosePlaceholder(this.accent);

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final muted = HomeScreenTheme.mutedText(context);
    return Center(
      child: Icon(
        Icons.self_improvement_rounded,
        color: muted.withValues(alpha: 0.55),
        size: 32,
      ),
    );
  }
}

class _ThemedStatChip extends StatelessWidget {
  const _ThemedStatChip({
    required this.icon,
    required this.label,
    required this.accent,
    required this.dark,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = HomeScreenTheme.bodyText(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: dark ? 0.14 : 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: accent.withValues(alpha: dark ? 0.35 : 0.32),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg.withValues(alpha: 0.85)),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w600,
              fontSize: 11,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}