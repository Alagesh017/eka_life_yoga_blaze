import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../app/core/config/env_config.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../controller/home_controller.dart';
import '../../view/routine_detail_page.dart';

class RoutineSection extends StatelessWidget {
  final int dayId; // ISO weekday 1..7
  const RoutineSection({super.key, required this.dayId});

  @override
  Widget build(BuildContext context) {
    final c = HomeController.to;

    return Obx(() {
      final catalogReady = c.state.yogaById.isNotEmpty;
      final items = c.routinesForDay(dayId);
      final dayName = c.state.days.firstWhere(
            (d) =>
                (d['id'] is int
                    ? d['id'] as int
                    : int.tryParse('${d['id']}') ?? -1) ==
                dayId,
            orElse: () => const {},
          )['day_name'] ??
          '';

      final isTodaySelected = DateTime.now().weekday == dayId;

      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.white40, AppColors.white70, AppColors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.chipLabel),
          boxShadow: const [
            BoxShadow(
              color: AppColors.black90,
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
            BoxShadow(
              color: AppColors.black3C4048,
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: items.isEmpty && catalogReady
            ? Center(
                child: Text(
                  'No routines for $dayName',
                  style: const TextStyle(color: AppColors.greyBlue),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header stripe
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 30,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.bluePrimary,
                              AppColors.sliderGreen,
                              AppColors.pink
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.authPrimaryButtonColor,
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Routines',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.deepTeal,
                          height: 1.1,
                          letterSpacing: 0.1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        dayName.isNotEmpty ? '• $dayName' : '',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkTeal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (!catalogReady)
                    const _RoutineSkeletonList()
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final composite = items[index];
                        final routine =
                            composite['routine'] as Map<String, dynamic>;
                        final exercises = List<Map<String, dynamic>>.from(
                            composite['entries'] as List);

                        final routineName =
                            '${routine['routine_yoga_name'] ?? ''}'.trim();
                        final difficulty =
                            '${routine['difficulty_level'] ?? ''}'.trim();
                        final routineDesc =
                            '${routine['description'] ?? ''}'.trim();
                        final rawImage =
                            '${routine['image_path'] ?? ''}'.trim();

                        final base = Uri.parse(EnvConfig.baseUrl);
                        final encodedSegments = <String>[
                          'assets',
                          ...rawImage
                              .split('/')
                              .where((s) => s.isNotEmpty)
                              .map((s) => Uri.encodeComponent(s)),
                        ];
                        final imageUrl = base
                            .replace(
                              pathSegments: [
                                ...base.pathSegments,
                                ...encodedSegments
                              ],
                            )
                            .toString();

                        final yogaCount = exercises.length;

                        return _RoutineExpansionCard(
                          routineId: '${routine['routine_yoga_id'] ?? ''}',
                          routineName: routineName,
                          difficulty: difficulty,
                          routineDesc: routineDesc,
                          imageUrl: imageUrl,
                          routineImagePath: rawImage,
                          exercises: exercises,
                          yogaCount: yogaCount,
                          isTodaySelected: isTodaySelected,
                          onOpen: () {
                            final rid =
                                int.tryParse('${routine['routine_yoga_id']}') ??
                                    0;

                            // Resolve the correct ordinal "day N" from ISO weekday using controller mapping
                            final String? dayKey =
                                c.dayKeyForWeekday(routine, dayId);

                            Get.to(() => RoutineDetailPage(
                                  routineId: rid,
                                  routineName: routineName,
                                  initialDayKey: dayKey,
                                ));
                          },
                        );
                      },
                    ),
                ],
              ),
      );
    });
  }
}

class _RoutineSkeletonList extends StatelessWidget {
  const _RoutineSkeletonList();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.white70,
      highlightColor: AppColors.blueShade1,
      child: Column(
        children: List.generate(3, (i) {
          return Container(
            margin: EdgeInsets.only(top: i == 0 ? 0 : 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.fullWhite,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.white70,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 16,
                        decoration: BoxDecoration(
                          color: AppColors.white70,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 12,
                              decoration: BoxDecoration(
                                color: AppColors.white70,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 60,
                            height: 12,
                            decoration: BoxDecoration(
                              color: AppColors.white70,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.white70,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _RoutineExpansionCard extends StatelessWidget {
  final String routineId;
  final String routineName;
  final String difficulty;
  final String routineDesc;
  final String imageUrl;
  final String routineImagePath; // for details page routing
  final List<Map<String, dynamic>> exercises;
  final int yogaCount;
  final bool isTodaySelected;
  final VoidCallback onOpen;
  final RxBool _expanded;

  _RoutineExpansionCard({
    required this.routineId,
    required this.routineName,
    required this.difficulty,
    required this.routineDesc,
    required this.imageUrl,
    required this.routineImagePath,
    required this.exercises,
    required this.yogaCount,
    required this.isTodaySelected,
    required this.onOpen,
  }) : _expanded = false.obs;

  int get _totalSeconds {
    return exercises.fold<int>(0, (sum, e) {
      final s = e['seconds'];
      final v = s is int ? s : int.tryParse('$s') ?? 0;
      return sum + v;
    });
  }

  String get _durationLabel {
    final m = _totalSeconds ~/ 60;
    final s = _totalSeconds % 60;
    if (m > 0) return '${m}m ${s}s';
    return '${s}s';
  }

  @override
  Widget build(BuildContext context) {
    final c = HomeController.to;
    final bool enabled = isTodaySelected;

    return Obx(
      () => AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.white, AppColors.white70],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.white70),
          boxShadow: [
            BoxShadow(
              color: AppColors.teal200
                  .withValues(alpha: _expanded.value ? 0.25 : 0.14),
              blurRadius: _expanded.value ? 18 : 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            width: _expanded.value ? 1.6 : 1.0,
            color: AppColors.teal400
                .withValues(alpha: _expanded.value ? 0.24 : 0.10),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Theme(
            data: Theme.of(context),
            child: ExpansionTile(
            key: PageStorageKey('exp_$routineId'),
            maintainState: true,
            initiallyExpanded: false,
            onExpansionChanged: (v) => _expanded.value = v,
            leading: null,
            trailing: AnimatedRotation(
              duration: const Duration(milliseconds: 180),
              turns: _expanded.value ? 0.5 : 0.0,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.white70, AppColors.white70],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(2),
                child: const Icon(
                  Icons.expand_more_rounded,
                  size: 22,
                  color: AppColors.deepTeal,
                ),
              ),
            ),
            tilePadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            childrenPadding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
            shape: const RoundedRectangleBorder(),
            collapsedShape: const RoundedRectangleBorder(),

            // HEADER
            title: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Framed thumbnail with cached image + shimmer placeholder + Hero
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(
                      colors: [AppColors.fullWhite, AppColors.white],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(color: AppColors.white70),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.teal200.withValues(alpha: 0.24),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 64,
                      height: 64,
                      child: Hero(
                        tag: 'routine-image-$routineId',
                        child: CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          fadeInDuration:
                              const Duration(milliseconds: 220),
                          placeholder: (context, url) => Shimmer.fromColors(
                            baseColor: AppColors.lightGrey,
                            highlightColor: AppColors.lightBlueText,
                            child: Container(color: AppColors.lighterGrey),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: AppColors.lightGreyEAEAEA,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.image_not_supported,
                              color: AppColors.lighterGrey,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        routineName,
                        softWrap: true,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                          letterSpacing: 0.15,
                          color: AppColors.deepTeal,
                          shadows: [
                            Shadow(
                              color: AppColors.black90,
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _Badge(
                            text: '$yogaCount yogas',
                            colors: const [
                              AppColors.backgroundColor,
                              AppColors.white
                            ],
                            textColor: AppColors.teal900,
                          ),
                          _Badge(
                            text: _durationLabel,
                            colors: const [
                              AppColors.backgroundColor,
                              AppColors.white
                            ],
                            textColor: AppColors.amberAccent,
                          ),
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.brightness_5_rounded,
                                size: 14,
                                color: AppColors.pink,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Difficulty:',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.circleBorder,
                                ),
                              ),
                              SizedBox(width: 4),
                            ],
                          ),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 160),
                            child: Text(
                              difficulty,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.white,
                                shadows: [
                                  Shadow(
                                    color: AppColors.black60,
                                    blurRadius: 6,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Tooltip(
                            message: enabled
                                ? 'Open routine details'
                                : 'Locked until selected day',
                            child: TextButton.icon(
                              onPressed: enabled ? onOpen : null,
                              icon: Icon(
                                enabled
                                    ? Icons.open_in_new_rounded
                                    : Icons.lock_outline_rounded,
                                size: 16,
                                color: enabled
                                    ? AppColors.teal900
                                    : AppColors.grey,
                              ),
                              label: Text(
                                enabled ? 'Open' : 'Locked',
                                style: TextStyle(
                                  color: enabled
                                      ? AppColors.teal900
                                      : AppColors.grey,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 0),
                                visualDensity: VisualDensity.compact,
                                minimumSize: const Size(0, 32),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (routineDesc.isNotEmpty)
                        const SizedBox(height: 6),
                      if (routineDesc.isNotEmpty)
                        Text(
                          routineDesc,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.25,
                            color: AppColors.greyBlue,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),

            // BODY (yoga list + CTA)
            children: [
              const Divider(color: AppColors.whiteFDFDFD, height: 1, thickness: 1),
              const SizedBox(height: 8),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: ListView.separated(
                  key: PageStorageKey('exlist_$routineId'),
                  primary: false,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: exercises.length,
                  separatorBuilder: (_, __) =>
                      const Divider(color: AppColors.whiteFDFDFD, height: 1),
                  itemBuilder: (context, idx) {
                    final e = exercises[idx];
                    final yogaId = e['yoga_id'] as int;
                    final sets = e['sets'];
                    final seconds = e['seconds'];
                    final title = c.yogaName(yogaId);
                    final met = c.yogaMet(yogaId);

                    return ListTile(
                      dense: true,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.fullWhite,
                        child: Text(
                          '${idx + 1}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.teal900,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.authPrimaryButtonColor,
                        ),
                      ),
                      subtitle: Text(
                        met == null
                            ? 'Sets $sets • ${seconds}s'
                            : 'Sets $sets • ${seconds}s • MET ${met.toStringAsFixed(1)}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.grey,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.lightBlueText,
                        size: 20,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  height: 40,
                  child: ElevatedButton.icon(
                    onPressed: enabled ? onOpen : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          enabled ? AppColors.primaryColor : AppColors.fullWhite,
                      foregroundColor:
                          enabled ? AppColors.white : AppColors.greyBlue,
                      elevation: enabled ? 2.0 : 0.0,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: Icon(
                      enabled
                          ? Icons.open_in_new_rounded
                          : Icons.lock_outline_rounded,
                      size: 18,
                    ),
                    label: const Text(
                      'Open',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final List<Color> colors;
  final Color textColor;
  const _Badge({
    required this.text,
    this.colors = const [AppColors.whiteFDFDFD, AppColors.fullWhite],
    this.textColor = AppColors.tealMid,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.lightblue),
        boxShadow: const [
          BoxShadow(
            color: AppColors.black60,
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: textColor,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
