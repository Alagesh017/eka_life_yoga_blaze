import 'package:flutter_test/flutter_test.dart';
import 'package:eka_life_yoga/features/yoga_blaze/monitoring/yoga_performance_monitor.dart';
import 'package:eka_life_yoga/features/yoga_blaze/validation/pipeline_latency_snapshot.dart';

void main() {
  test('snapshot lists pending stages explicitly', () {
    YogaPerformanceMonitor.enabled = true;
    YogaPerformanceMonitor.reset();
    YogaPerformanceMonitor.recordSubmittedFrame(prepareCopyMs: 4);
    YogaPerformanceMonitor.recordSubmittedFrame(prepareCopyMs: 8);
    final snap = PipelineLatencySnapshot.capture();
    expect(snap.dartPlaneCopyP50Ms, greaterThan(0));
    expect(snap.toJson()['pendingStages'], isNotEmpty);
  });
}