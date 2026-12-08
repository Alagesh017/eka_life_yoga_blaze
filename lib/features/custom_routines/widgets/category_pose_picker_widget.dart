import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/common/utils/app_bottom_sheet.dart';
import '../../../styles/themes/app_colors.dart';
import 'yoga_models.dart';
import '../helpers/custom_routine_theme.dart';

class PickedPoseAddition {
  PickedPoseAddition({
    required this.pose,
    required this.sets,
    required this.seconds,
  });
  final YogaPose pose;
  final int sets;
  final int seconds;
}

class CategoryPosePickerController extends GetxController {
  final List<YogaCategory> categories;
  final Future<List<YogaPose>> Function(int categoryId) loadYogas;
  final Map<String, int> initialCounts;

  CategoryPosePickerController({
    required this.categories,
    required this.loadYogas,
    required this.initialCounts,
  });

  final catalog = <String, YogaPose>{}.obs;
  final toAddDetails = <String, List<Map<String, int>>>{}.obs;
  final allYogas = <YogaPose>[].obs;
  final query = ''.obs;
  final loading = true.obs;
  late final Map<int, String> catNames;

  String keyOf(YogaPose p) => '${p.id}';

  @override
  void onInit() {
    super.onInit();
    catNames = {for (final c in categories) c.id: c.name};
    _loadAllYogas();
  }

  Future<void> _loadAllYogas() async {
    final seen = <int>{};
    for (final cat in categories) {
      try {
        final poses = await loadYogas(cat.id);
        for (final p in poses) {
          if (seen.add(p.id)) {
            catalog[keyOf(p)] = p;
            allYogas.add(p);
          }
        }
      } catch (_) {}
    }
    allYogas.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    loading.value = false;
  }

  void quickAdd(String poseKey, int sets, int seconds) {
    final list = List<Map<String, int>>.from(toAddDetails[poseKey] ?? []);
    list.add({'sets': sets, 'seconds': seconds});
    toAddDetails[poseKey] = list;
    toAddDetails.refresh();
  }

  void removePendingAt(String poseKey, int idx) {
    final list = List<Map<String, int>>.from(toAddDetails[poseKey] ?? []);
    if (idx < 0 || idx >= list.length) return;
    list.removeAt(idx);
    if (list.isEmpty) {
      toAddDetails.remove(poseKey);
    } else {
      toAddDetails[poseKey] = list;
    }
    toAddDetails.refresh();
  }

  void clearAll() {
    toAddDetails.clear();
    toAddDetails.refresh();
  }
}

class CategoryPosePicker extends StatefulWidget {
  const CategoryPosePicker({
    super.key,
    required this.categories,
    required this.loadYogas,
    required this.initialCounts,
    required this.onApplyItems,
    required this.title,
  });

  final List<YogaCategory> categories;
  final Future<List<YogaPose>> Function(int categoryId) loadYogas;
  final Map<String, int> initialCounts;
  final void Function(List<PickedPoseAddition> items) onApplyItems;
  final String title;

  @override
  State<CategoryPosePicker> createState() => _CategoryPosePickerState();
}

class _CategoryPosePickerState extends State<CategoryPosePicker> {
  late final ScrollController _listScrollController;

  @override
  void initState() {
    super.initState();
    _listScrollController = ScrollController();
  }

  @override
  void dispose() {
    _listScrollController.dispose();
    super.dispose();
  }
  List<YogaCategory> get categories => widget.categories;
  Future<List<YogaPose>> Function(int categoryId) get loadYogas =>
      widget.loadYogas;
  Map<String, int> get initialCounts => widget.initialCounts;
  void Function(List<PickedPoseAddition> items) get onApplyItems =>
      widget.onApplyItems;
  String get title => widget.title;

  static const List<Map<String, int>> _presets = [
    {'sets': 1, 'seconds': 30},
    {'sets': 2, 'seconds': 20},
    {'sets': 3, 'seconds': 15},
  ];

  CategoryPosePickerController get _ctrl {
    final tag = 'pose-picker-${title.hashCode}-${categories.length}';
    if (Get.isRegistered<CategoryPosePickerController>(tag: tag)) {
      return Get.find<CategoryPosePickerController>(tag: tag);
    }
    return Get.put(
      CategoryPosePickerController(
        categories: categories,
        loadYogas: loadYogas,
        initialCounts: initialCounts,
      ),
      tag: tag,
    );
  }

  Future<Map<String, int>?> _promptSetsSecsSheet(BuildContext context) async {
    int setsVal = 2;
    int secsVal = 20;
    return showAppModalBottomSheet<Map<String, int>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CustomRoutineTheme.cardSurface(context),
      builder: (ctx) {
        return BottomSheetSafeBody(
          child: StatefulBuilder(
          builder: (ctx, setLocal) {
            return Container(
              decoration: BoxDecoration(
                color: CustomRoutineTheme.cardSurface(ctx),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(18)),
                border: Border.all(color: CustomRoutineTheme.border(ctx)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add yoga details',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      color: CustomRoutineTheme.headingText(ctx),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        'Sets',
                        style: TextStyle(
                            color: CustomRoutineTheme.bodyText(ctx)),
                      ),
                      const Spacer(),
                      IconButton(
                          onPressed: setsVal > 1
                              ? () => setLocal(() => setsVal--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline)),
                      Text('$setsVal'),
                      IconButton(
                          onPressed: setsVal < 10
                              ? () => setLocal(() => setsVal++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline)),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        'Seconds',
                        style: TextStyle(
                            color: CustomRoutineTheme.bodyText(ctx)),
                      ),
                      const Spacer(),
                      Text(
                        '$secsVal s',
                        style: TextStyle(
                            color: CustomRoutineTheme.bodyText(ctx)),
                      ),
                    ],
                  ),
                  Slider(
                    value: secsVal.toDouble(),
                    min: 5,
                    max: 300,
                    divisions: 59,
                    activeColor: CustomRoutineTheme.primaryTeal(context),
                    onChanged: (v) => setLocal(() => secsVal = v.round()),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () =>
                              Navigator.pop(ctx, {'sets': setsVal, 'seconds': secsVal}),
                          style:
                              ElevatedButton.styleFrom(backgroundColor: CustomRoutineTheme.primaryTeal(context)),
                          child: const Text('Add',
                              style: TextStyle(color: AppColors.white)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _ctrl;
    return Obx(() {
      final pendingTotal =
          ctrl.toAddDetails.values.fold<int>(0, (s, v) => s + v.length);
      final filtered = ctrl.query.value.isEmpty
          ? ctrl.allYogas
          : ctrl.allYogas
              .where((p) => p.title.toLowerCase().contains(ctrl.query.value))
              .toList();

      return Container(
        decoration: BoxDecoration(
          color: CustomRoutineTheme.cardSurface(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: CustomRoutineTheme.border(context)),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: CustomRoutineTheme.mutedText(context)
                        .withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: CustomRoutineTheme.headingText(context),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                onChanged: (v) => ctrl.query.value = v.trim().toLowerCase(),
                style: GoogleFonts.poppins(
                  color: CustomRoutineTheme.bodyText(context),
                ),
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    Icons.search,
                    color: CustomRoutineTheme.mutedText(context),
                  ),
                  hintText: 'Search pose',
                  hintStyle: GoogleFonts.poppins(
                    color: CustomRoutineTheme.subtleText(context),
                  ),
                  isDense: true,
                  filled: true,
                  fillColor: CustomRoutineTheme.accentSurface(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: CustomRoutineTheme.border(context)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: CustomRoutineTheme.border(context)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (pendingTotal > 0)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: CustomRoutineTheme.detailPrimary(context)
                          .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$pendingTotal pending to add',
                      style: GoogleFonts.poppins(
                        color: CustomRoutineTheme.headingText(context),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Expanded(
                child: ctrl.loading.value
                    ? Center(
                        child: CircularProgressIndicator(
                            color: CustomRoutineTheme.primaryTeal(context)))
                    : filtered.isEmpty
                        ? Center(
                            child: Text(
                              'No poses found',
                              style: GoogleFonts.poppins(
                                  color: CustomRoutineTheme.mutedText(context)),
                            ),
                          )
                        : ListView.separated(
                            controller: _listScrollController,
                            primary: false,
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => Divider(
                                height: 1,
                                color: CustomRoutineTheme.divider(context)),
                            itemBuilder: (context, i) {
                              final pose = filtered[i];
                              final key = ctrl.keyOf(pose);
                              final pending = ctrl.toAddDetails[key]?.length ?? 0;
                              final already = initialCounts[key] ?? 0;
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                    vertical: 8, horizontal: 0),
                                leading: _PoseSelectableThumb(
                                  imageUrl: pose.imageUrl,
                                  selected: pending > 0,
                                ),
                                title: Text(
                                  pose.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.lato(
                                      color: CustomRoutineTheme.bodyText(context),
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      ctrl.catNames[pose.categoryId] ??
                                          'Category ${pose.categoryId}',
                                      style: GoogleFonts.poppins(
                                          color:
                                              CustomRoutineTheme.mutedText(
                                                  context),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500),
                                    ),
                                    if (already > 0)
                                      Text(
                                        'Already: $already',
                                        style: GoogleFonts.poppins(
                                            color:
                                                CustomRoutineTheme.mutedText(
                                                    context),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700),
                                      ),
                                    if (pending > 0)
                                      Text(
                                        'Pending: $pending',
                                        style: GoogleFonts.poppins(
                                            color: CustomRoutineTheme.headingText(context),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700),
                                      ),
                                  ],
                                ),
                                trailing: PopupMenuButton<Map<String, int>>(
                                  icon: Icon(Icons.flash_on,
                                      color: CustomRoutineTheme.primaryTeal(context)),
                                  itemBuilder: (ctx) => [
                                    ..._presets
                                        .map((p) => PopupMenuItem<Map<String, int>>(
                                              value: p,
                                              child: Text(
                                                  '${p["sets"]} x ${p["seconds"]}s'),
                                            )),
                                    const PopupMenuDivider(),
                                    const PopupMenuItem<Map<String, int>>(
                                      value: {'sets': -1, 'seconds': -1},
                                      child: Text('Custom...'),
                                    ),
                                  ],
                                  onSelected: (val) async {
                                    if (val['sets'] == -1) {
                                      final res =
                                          await _promptSetsSecsSheet(context);
                                      if (res == null) return;
                                      ctrl.quickAdd(
                                          key, res['sets']!, res['seconds']!);
                                    } else {
                                      ctrl.quickAdd(
                                          key, val['sets']!, val['seconds']!);
                                    }
                                  },
                                ),
                              );
                            },
                          ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: pendingTotal > 0 ? ctrl.clearAll : null,
                      icon: Icon(Icons.clear_all,
                          color: CustomRoutineTheme.primaryTeal(context), size: 16),
                      label: Text(
                        'Clear',
                        style: GoogleFonts.poppins(
                          color:
                              pendingTotal > 0 ? CustomRoutineTheme.primaryTeal(context) : AppColors.grey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: pendingTotal > 0
                          ? () {
                              final additions = <PickedPoseAddition>[];
                              ctrl.toAddDetails.forEach((poseKey, items) {
                                final pose = ctrl.catalog[poseKey];
                                if (pose == null) return;
                                for (final m in items) {
                                  additions.add(PickedPoseAddition(
                                    pose: pose,
                                    sets: m['sets']!,
                                    seconds: m['seconds']!,
                                  ));
                                }
                              });
                              onApplyItems(additions);
                            }
                          : null,
                      icon: const Icon(Icons.check,
                          color: AppColors.white, size: 18),
                      label: Text(
                        pendingTotal > 0 ? 'Done ($pendingTotal)' : 'Done',
                        style: GoogleFonts.poppins(
                          color: AppColors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      style:
                          ElevatedButton.styleFrom(backgroundColor: CustomRoutineTheme.primaryTeal(context)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _PoseSelectableThumb extends StatelessWidget {
  const _PoseSelectableThumb({
    required this.imageUrl,
    required this.selected,
  });

  final String? imageUrl;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    const double w = 56, h = 56;
    final border = BorderRadius.circular(12);
    if (imageUrl == null || imageUrl!.isEmpty) {
      return Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: CustomRoutineTheme.accentSurface(context),
          borderRadius: border,
          border: Border.all(
            color: selected ? CustomRoutineTheme.primaryTeal(context) : AppColors.transparent,
            width: selected ? 2 : 0,
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.image,
          color: CustomRoutineTheme.primaryTeal(context),
          size: 20,
        ),
      );
    }
    return ClipRRect(
      borderRadius: border,
      child: Stack(
        children: [
          Image.network(
            imageUrl!,
            width: w,
            height: h,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return Container(
                width: w,
                height: h,
                alignment: Alignment.center,
                color: CustomRoutineTheme.accentSurface(context),
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: CustomRoutineTheme.primaryTeal(context)),
                ),
              );
            },
            errorBuilder: (context, error, stack) => Container(
              width: w,
              height: h,
              alignment: Alignment.center,
              color: CustomRoutineTheme.accentSurface(context),
              child: const Icon(Icons.broken_image_outlined,
                  color: AppColors.grey, size: 18),
            ),
          ),
          if (selected)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.white, width: 1),
                ),
                padding: const EdgeInsets.all(2),
                child: Icon(
                  Icons.check,
                  size: 14,
                  color: CustomRoutineTheme.primaryTeal(context),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
