
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class QuickPickSegment<T> {
  final T value;
  final String label;
  final IconData icon;
  const QuickPickSegment({
    required this.value,
    required this.label,
    required this.icon,
  });
}

class QuickPickBar<T> extends StatelessWidget {
  final Set<T> selected;
  final void Function(Set<T>) onSelectionChanged;
  final VoidCallback onClear;
  final List<QuickPickSegment<T>> items;

  
  final double iconSize;
  final double textSize;
  final double height;
  final double hPadding;
  final double vPadding;

  
  final double rowSpacing;        
  final double interRowClearGap;  

  final double clearTextSize;
  final double clearHPad;
  final double clearVPad;

  
  final double radius;
  final EdgeInsets outerPadding;
  final EdgeInsets innerPadding;
  final Gradient? frameGradient;  
  final Color? surfaceColor;      

  
  final Color? selectedColor;     
  final Color? selectedOnColor;   

  const QuickPickBar({
    super.key,
    required this.selected,
    required this.onSelectionChanged,
    required this.onClear,
    required this.items,
    this.iconSize = 18,
    this.textSize = 12.5,
    this.height = 36,
    this.hPadding = 8,
    this.vPadding = 6,
    this.rowSpacing = 8,
    this.interRowClearGap = 8,
    this.clearTextSize = 12,
    this.clearHPad = 10,
    this.clearVPad = 8,
    this.radius = 14,
    this.outerPadding = const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
    this.innerPadding = const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    this.frameGradient,
    this.surfaceColor,
    this.selectedColor,     
    this.selectedOnColor,   
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final Color selBg = selectedColor ?? AppColors.teal900; 
    final Color selFg = selectedOnColor ?? AppColors.white; 

    
    final Gradient ring = frameGradient ??
        LinearGradient(
          colors: [cs.primary.withValues(alpha:0.22), cs.secondary.withValues(alpha:0.18)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ); 
    final Color surface = surfaceColor ??
        (theme.brightness == Brightness.dark ? cs.surfaceContainer : cs.surface);

    
    lower(String s) => s.toLowerCase();
    final all = items.where((s) => lower(s.label) == 'all').toList();
    final ww = items.where((s) => lower(s.label) == 'weekdays' || lower(s.label) == 'weekend').toList();
    final List<QuickPickSegment<T>> firstRow = ww.isNotEmpty ? ww : (items.length > 1 ? items.sublist(1) : const []);
    final List<QuickPickSegment<T>> secondRow = all.isNotEmpty ? all : (items.isNotEmpty ? [items.first] : const []);

    ButtonStyle segmentedStyle() {
      return ButtonStyle(
        padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: hPadding, vertical: vPadding)),
        minimumSize: WidgetStatePropertyAll(Size(0, height)),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        side: WidgetStatePropertyAll(BorderSide(color: cs.outlineVariant, width: 1)),
        elevation: const WidgetStatePropertyAll(0),
        
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? selBg : cs.surfaceContainerHigh;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? selFg : cs.onSurface;
        }),
        iconColor: WidgetStateProperty.resolveWith((states) {
          
          return states.contains(WidgetState.selected) ? selFg : cs.onSurface;
        }),
        overlayColor: WidgetStatePropertyAll(selBg.withValues(alpha:0.10)),
        textStyle: WidgetStatePropertyAll(TextStyle(fontSize: textSize, fontWeight: FontWeight.w600)),
        visualDensity: VisualDensity.compact,
      ); 
    }

    Widget buildSegs(List<QuickPickSegment<T>> segs, {bool shrinkToFit = false}) {
      final w = SegmentedButton<T>(
        segments: segs
            .map((e) => ButtonSegment<T>(
                  value: e.value,
                  label: Text(e.label, style: TextStyle(fontSize: textSize, fontWeight: FontWeight.w600)),
                  icon: Icon(e.icon, size: iconSize),
                ))
            .toList(),
        selected: selected.intersection(segs.map((s) => s.value).toSet()),
        emptySelectionAllowed: true,
        onSelectionChanged: (set) => onSelectionChanged(set),
        style: segmentedStyle(),
        showSelectedIcon: false, 
      );
      return shrinkToFit ? IntrinsicWidth(child: w) : w;
    }

    Widget buildClear() {
      return Tooltip(
        message: 'Clear selection',
        child: OutlinedButton.icon(
          onPressed: onClear,
          icon: Icon(Icons.filter_alt_off_rounded, size: iconSize),
          label: Text('Clear', style: TextStyle(fontSize: clearTextSize)),
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: clearHPad, vertical: clearVPad),
            visualDensity: VisualDensity.compact,
            side: BorderSide(color: cs.outlineVariant, width: 1),
            foregroundColor: cs.onSurfaceVariant,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            overlayColor: selBg.withValues(alpha:0.10),
          ),
        ),
      ); 
    }

    return Container(
      padding: outerPadding,
      decoration: BoxDecoration(
        gradient: ring,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Container(
        padding: innerPadding,
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(radius - 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha:0.06),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            
            Row(
              children: [
                Expanded(child: buildSegs(firstRow)),
              ],
            ), 

            SizedBox(height: rowSpacing),

            
            Row(
              children: [
                buildSegs(secondRow, shrinkToFit: true),
                const Spacer(),
                SizedBox(width: interRowClearGap),
                buildClear(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
