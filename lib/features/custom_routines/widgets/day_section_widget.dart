import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';
import 'yoga_models.dart';
import '../helpers/custom_routine_theme.dart';

class DaySection extends StatelessWidget {
  const DaySection({
    super.key,
    required this.plan,
    required this.open,
    required this.onToggle,
    required this.onAddYoga,
    required this.onRemoveItem,
    this.addYogaButtonKey,
  });

  final DayPlan plan;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onAddYoga;
  final void Function(int index) onRemoveItem;
  final GlobalKey? addYogaButtonKey;

  static const double _leftBlockWidth = 120;
  static const double _fieldWidth = 62;

  @override
  Widget build(BuildContext context) {
    final teal = CustomRoutineTheme.primaryTeal(context);
    final headerBg = teal.withValues(alpha: 0.08);
    final chipBg = teal.withValues(alpha: 0.12);

    void reorder(int oldIndex, int newIndex) {
      if (newIndex > oldIndex) newIndex -= 1;
      final item = plan.items.removeAt(oldIndex);
      plan.items.insert(newIndex, item);

      (context as Element).markNeedsBuild();
    }

    return Card(
      elevation: 0,
      color: CustomRoutineTheme.cardSurface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: CustomRoutineTheme.border(context)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: headerBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      plan.day.dayName,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: CustomRoutineTheme.headingText(context),
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: chipBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.self_improvement, size: 16, color: teal),
                        const SizedBox(width: 6),
                        Text(
                          '${plan.items.length}',
                          style: GoogleFonts.poppins(
                            color: teal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              proxyDecorator: (child, index, animation) {
                return Material(
                  elevation: 6,
                  color: AppColors.transparent,
                  child: child,
                );
              },
              itemCount: plan.items.length,
              onReorder: reorder,
              itemBuilder: (context, i) {
                final it = plan.items[i];

                return Column(
                  key: ObjectKey(it),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: _leftBlockWidth,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _PoseThumbLarge(imageUrl: it.pose.imageUrl),
                              const SizedBox(height: 8),
                              Text(
                                it.pose.title,
                                textAlign: TextAlign.center,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  color: CustomRoutineTheme.bodyText(context),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              alignment: WrapAlignment.end,
                              children: [
                                _LabeledMiniField(
                                  label: 'Sets',
                                  controller: it.setsCtrl,
                                  width: _fieldWidth,
                                ),
                                _LabeledMiniField(
                                  label: 'Secs',
                                  controller: it.secsCtrl,
                                  width: _fieldWidth,
                                ),
                                Tooltip(
                                  message: 'Remove',
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => onRemoveItem(i),
                                    child: const Padding(
                                      padding: EdgeInsets.all(8),
                                      child: Icon(Icons.delete_outline,
                                          color: AppColors.red),
                                    ),
                                  ),
                                ),
                                ReorderableDragStartListener(
                                  index: i,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: CustomRoutineTheme.elevatedSurface(context),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: CustomRoutineTheme.border(context),
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.drag_indicator,
                                      color: CustomRoutineTheme.mutedText(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (i != plan.items.length - 1)
                      Padding(
                        padding: const EdgeInsets.only(left: _leftBlockWidth),
                        child: Divider(
                          height: 18,
                          color: CustomRoutineTheme.divider(context),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: addYogaButtonKey,
                    onPressed: onAddYoga,
                    icon: Icon(Icons.add, color: teal, size: 18),
                    label: Text(
                      'Add Yoga',
                      style: GoogleFonts.poppins(
                        color: teal,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.teal100),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PoseThumbLarge extends StatelessWidget {
  const _PoseThumbLarge({required this.imageUrl});
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final teal = CustomRoutineTheme.primaryTeal(context);
    final border = BorderRadius.circular(12);
    if (imageUrl == null || imageUrl!.isEmpty) {
      return Container(
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              teal.withValues(alpha: 0.25),
              teal.withValues(alpha: 0.1)
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: border,
        ),
        child: Icon(Icons.image, color: teal, size: 28),
      );
    }
    return ClipRRect(
      borderRadius: border,
      child: Image.network(
        imageUrl!,
        width: 78,
        height: 78,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: 78,
            height: 78,
            alignment: Alignment.center,
            color: CustomRoutineTheme.elevatedSurface(context),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                value: progress.expectedTotalBytes != null
                    ? (progress.cumulativeBytesLoaded /
                        (progress.expectedTotalBytes!))
                    : null,
                color: teal,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stack) {
          return Container(
            width: 78,
            height: 78,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: CustomRoutineTheme.elevatedSurface(context),
              borderRadius: border,
            ),
            child: Icon(Icons.broken_image_outlined,
                color: CustomRoutineTheme.subtleText(context), size: 24),
          );
        },
      ),
    );
  }
}

class _LabeledMiniField extends StatelessWidget {
  const _LabeledMiniField({
    required this.label,
    required this.controller,
    required this.width,
  });

  final String label;
  final TextEditingController controller;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: CustomRoutineTheme.mutedText(context),
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          _MiniNumberField(controller: controller),
        ],
      ),
    );
  }
}

class _MiniNumberField extends StatelessWidget {
  const _MiniNumberField({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final teal = CustomRoutineTheme.primaryTeal(context);
    return SizedBox(
      width: 62,
      child: TextFormField(
        controller: controller,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13),
        decoration: InputDecoration(
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          filled: true,
          fillColor: teal.withValues(alpha: 0.08),
          hintText: '0',
          hintStyle: const TextStyle(color: AppColors.grey400, fontSize: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: teal.withValues(alpha: 0.25)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: teal.withValues(alpha: 0.25)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: teal, width: 1.6),
          ),
        ),
      ),
    );
  }
}
