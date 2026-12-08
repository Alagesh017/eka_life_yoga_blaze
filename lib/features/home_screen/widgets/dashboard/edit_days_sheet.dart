import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../../app/common/utils/app_bottom_sheet.dart';
import '../../../../styles/themes/app_colors.dart'; // for listEquals

class DayOption {
  final int id;
  final String shortName;
  final String name;
  const DayOption({
    required this.id,
    required this.shortName,
    required this.name,
  });
}

class EditDaysSheetNeo extends StatelessWidget {
  final List<DayOption> days;
  final Set<int> initialSelected;
  final RxSet<int> _selected;
  final RxBool _confirmMode;
  final RxString _confirmMessage;
  final RxList<int> _after;

  EditDaysSheetNeo({
    super.key,
    required this.days,
    required this.initialSelected,
  })  : _selected = <int>{...initialSelected}.obs,
        _confirmMode = false.obs,
        _confirmMessage = ''.obs,
        _after = <int>[].obs;

  void _toggle(int id) {
    if (_confirmMode.value) return; // lock editing during confirm
    if (_selected.contains(id)) {
      _selected.remove(id);
    } else {
      _selected.add(id);
    }
  }

  void _applyPreset(String preset) {
    if (_confirmMode.value) return; // lock editing during confirm
    final all = days.map((e) => e.id).toSet();
    final weekdays = days
        .where((d) => d.id >= 1 && d.id <= 5)
        .map((d) => d.id)
        .toSet();
    final weekend = days.where((d) => d.id >= 6).map((d) => d.id).toSet();
    if (preset == 'all') _selected.assignAll(all);
    if (preset == 'weekdays') _selected.assignAll(weekdays);
    if (preset == 'weekend') _selected.assignAll(weekend);
  }

  String _formatDays(List<int> ids) {
    final byId = {for (final d in days) d.id: d};
    return ids.map((id) => byId[id]?.shortName ?? '$id').join(', ');
  }

  String _buildChangeMessage(List<int> before, List<int> after) {
    final beforeSet = before.toSet();
    final afterSet = after.toSet();
    final added = afterSet.difference(beforeSet).toList()..sort();
    final removed = beforeSet.difference(afterSet).toList()..sort();

    final beforeStr = _formatDays(before);
    final afterStr = _formatDays(after);

    final parts = <String>[];
    if (added.isNotEmpty) parts.add('Added: ${_formatDays(added)}');
    if (removed.isNotEmpty) parts.add('Removed: ${_formatDays(removed)}');

    final changeSummary = parts.isEmpty ? 'Days changed.' : parts.join(' • ');
    return 'You changed your practice days:\n$beforeStr → $afterStr\n\n$changeSummary\n\nThis will remove your current routine. Please select a new routine after saving.';
  }

  void _enterConfirm(BuildContext context) {
    final before = initialSelected.toList()..sort();
    final after = _selected.toList()..sort();
    if (listEquals(before, after)) {
      Navigator.of(context).pop(after);
      return;
    }
    _after.assignAll(after);
    _confirmMessage.value = _buildChangeMessage(before, after);
    _confirmMode.value = true;
  }

  void _exitConfirm() {
    _confirmMode.value = false;
    _confirmMessage.value = '';
    _after.clear();
  }

  void _confirmAndClose(BuildContext context) {
    // Return the new (sorted) list to parent; parent can clear routine and prompt reselect
    Navigator.of(context).pop(_after.toList());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Obx(
      () => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: BottomSheetSafeBody(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
              // drag handle
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 10, top: 6),
                decoration: BoxDecoration(
                  color: cs.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(Icons.calendar_today_rounded,
                      color: cs.primary, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _confirmMode.value
                          ? 'Confirm changes'
                          : 'Edit day preference',
                      style:
                          tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Close',
                  )
                ],
              ),

              // Either editor UI or confirm UI
              AnimatedCrossFade(
                firstChild: _EditorBody(
                  cs: cs,
                  tt: tt,
                  days: days,
                  selected: _selected,
                  onPreset: _applyPreset,
                  onToggle: _toggle,
                ),
                secondChild: _ConfirmBody(
                  cs: cs,
                  tt: tt,
                  message: _confirmMessage.value,
                ),
                crossFadeState: _confirmMode.value
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 220),
              ),

              const SizedBox(height: 16),

              // Actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _confirmMode.value
                          ? _exitConfirm
                          : () => Navigator.of(context).pop(),
                      child: Text(_confirmMode.value ? 'Back' : 'Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _selected.isEmpty
                          ? null
                          : (_confirmMode.value
                              ? () => _confirmAndClose(context)
                              : () => _enterConfirm(context)),
                      icon: Icon(
                          _confirmMode.value
                              ? Icons.check_rounded
                              : Icons.save_rounded,
                          size: 18),
                      label: Text(_confirmMode.value ? 'Confirm' : 'Save'),
                    ),
                  ),
                ],
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditorBody extends StatelessWidget {
  final ColorScheme cs;
  final TextTheme tt;
  final List<DayOption> days;
  final Set<int> selected;
  final void Function(String) onPreset;
  final void Function(int) onToggle;

  const _EditorBody({
    required this.cs,
    required this.tt,
    required this.days,
    required this.selected,
    required this.onPreset,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Subheader + count
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                'Select the days you practice',
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
            const SizedBox(width: 8),
            Chip(
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              backgroundColor: cs.primaryContainer,
              label: Text(
                '${selected.length} selected',
                style: tt.labelLarge?.copyWith(color: cs.onPrimaryContainer),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Presets
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                label: const Text('All'),
                avatar: const Icon(Icons.select_all_rounded, size: 18),
                selected: selected.length == days.length,
                onSelected: (_) => onPreset('all'),
                showCheckmark: false,
                selectedColor: cs.primary.withValues(alpha: 0.12),
              ),
              FilterChip(
                label: const Text('Weekdays'),
                avatar: const Icon(Icons.work_outline_rounded, size: 18),
                selected: selected.length == 5 &&
                    selected.every((id) => id >= 1 && id <= 5),
                onSelected: (_) => onPreset('weekdays'),
                showCheckmark: false,
                selectedColor: cs.primary.withValues(alpha: 0.12),
              ),
              FilterChip(
                label: const Text('Weekend'),
                avatar: const Icon(Icons.weekend_rounded, size: 18),
                selected:
                    selected.length == 2 && selected.every((id) => id >= 6),
                onSelected: (_) => onPreset('weekend'),
                showCheckmark: false,
                selectedColor: cs.primary.withValues(alpha: 0.12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Letter bubbles row (compact quick-select)
        Wrap(
          alignment: WrapAlignment.start,
          runAlignment: WrapAlignment.start,
          spacing: 12,
          runSpacing: 12,
          children: days.map((d) {
            final isSelected = selected.contains(d.id);
            return InkWell(
              onTap: () => onToggle(d.id),
              borderRadius: BorderRadius.circular(16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeInOut,
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: isSelected
                      ? cs.primaryContainer
                      : cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? cs.primary : cs.outlineVariant,
                    width: 1.4,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: cs.primary.withValues(alpha: 0.18),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ]
                      : [],
                ),
                child: Center(
                  child: Text(
                    d.shortName,
                    style: tt.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isSelected
                          ? cs.onPrimaryContainer
                          : cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),

        // Big day chips
        LayoutBuilder(
          builder: (context, c) {
            final maxW = c.maxWidth;
            const chipW = 120.0;
            final cols = (maxW / (chipW + 10)).floor().clamp(2, 4);
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: days.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 3.6,
              ),
              itemBuilder: (context, i) {
                final d = days[i];
                final isSelected = selected.contains(d.id);
                return Material(
                  color: isSelected
                      ? cs.primary.withValues(alpha: 0.06)
                      : cs.surface,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: () => onToggle(d.id),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            isSelected
                                ? Icons.check_circle_rounded
                                : Icons.circle_outlined,
                            size: 18,
                            color:
                                isSelected ? cs.primary : cs.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              d.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _ConfirmBody extends StatelessWidget {
  final ColorScheme cs;
  final TextTheme tt;
  final String message;

  const _ConfirmBody({
    required this.cs,
    required this.tt,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: cs.error, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: tt.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
