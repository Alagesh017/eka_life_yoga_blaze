import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../monitoring/yoga_performance_monitor.dart';
import '../../pose/overlay_landmark_mode.dart';

/// Debug overlay A/B + latency readout (practice or benchmark).
class OverlayLandmarkDebugPanel extends StatefulWidget {
  const OverlayLandmarkDebugPanel({
    super.key,
    this.onModeChanged,
  });

  final VoidCallback? onModeChanged;

  @override
  State<OverlayLandmarkDebugPanel> createState() =>
      _OverlayLandmarkDebugPanelState();
}

class _OverlayLandmarkDebugPanelState extends State<OverlayLandmarkDebugPanel> {
  OverlayLandmarkMode _mode = OverlayLandmarkConfig.load();

  Future<void> _setMode(OverlayLandmarkMode mode) async {
    await OverlayLandmarkConfig.save(mode);
    setState(() => _mode = mode);
    widget.onModeChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    return Card(
      color: const Color(0xE6070D28),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Overlay landmark mode',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 8),
            SegmentedButton<OverlayLandmarkMode>(
              segments: const [
                ButtonSegment(
                  value: OverlayLandmarkMode.responsive,
                  label: Text('A Responsive'),
                ),
                ButtonSegment(
                  value: OverlayLandmarkMode.stabilized,
                  label: Text('B Stabilized'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (s) {
                if (s.isNotEmpty) unawaited(_setMode(s.first));
              },
            ),
            const SizedBox(height: 8),
            Text(
              OverlayLandmarkConfig.label(_mode),
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
            if (YogaPerformanceMonitor.enabled) ...[
              const Divider(height: 16),
              Text(
                'frameAge=${YogaPerformanceMonitor.lastFrameAgeMs}ms '
                '(P50 ${YogaPerformanceMonitor.percentileOfFrameAge(50)}) · '
                'overlayProc=${YogaPerformanceMonitor.lastOverlayProcessMs}ms · '
                'coalesced=${YogaPerformanceMonitor.coalescedSkips}',
                style: const TextStyle(fontSize: 10, color: Colors.amber),
              ),
            ],
          ],
        ),
      ),
    );
  }
}