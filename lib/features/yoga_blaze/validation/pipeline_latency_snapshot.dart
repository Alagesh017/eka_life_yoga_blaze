import '../monitoring/yoga_performance_monitor.dart';

/// Point-in-time pipeline counters (debug). Not a single end-to-end latency.
class PipelineLatencySnapshot {
  const PipelineLatencySnapshot({
    required this.cameraFrames,
    required this.submittedFrames,
    required this.coalescedSkips,
    required this.landmarkEvents,
    required this.staleEvalDropped,
    required this.dartPlaneCopyP50Ms,
    required this.dartPlaneCopyP95Ms,
    required this.dartPlaneCopyAvgMs,
    required this.lowLightPreprocessP50Ms,
    required this.lowLightPreprocessP95Ms,
    required this.evalP50Ms,
    required this.evalP95Ms,
    required this.evalAvgMs,
    required this.evalFilterMode,
    required this.lowLightModeLabel,
    required this.lastInferenceMeanLuma,
    this.nativeYuvConversionMs,
    this.nativeYuvMode,
    this.nativeYuvFallback,
  });

  final int cameraFrames;
  final int submittedFrames;
  final int coalescedSkips;
  final int landmarkEvents;
  final int staleEvalDropped;
  final int dartPlaneCopyP50Ms;
  final int dartPlaneCopyP95Ms;
  final double dartPlaneCopyAvgMs;
  final int lowLightPreprocessP50Ms;
  final int lowLightPreprocessP95Ms;
  final int evalP50Ms;
  final int evalP95Ms;
  final double evalAvgMs;
  final String evalFilterMode;
  final String lowLightModeLabel;
  final double lastInferenceMeanLuma;
  final int? nativeYuvConversionMs;
  final String? nativeYuvMode;
  final bool? nativeYuvFallback;

  Map<String, dynamic> toJson() => {
        'cameraFrames': cameraFrames,
        'submittedFrames': submittedFrames,
        'coalescedSkips': coalescedSkips,
        'landmarkEvents': landmarkEvents,
        'staleEvalDropped': staleEvalDropped,
        'dartPlaneCopyP50Ms': dartPlaneCopyP50Ms,
        'dartPlaneCopyP95Ms': dartPlaneCopyP95Ms,
        'dartPlaneCopyAvgMs': dartPlaneCopyAvgMs,
        'lowLightPreprocessP50Ms': lowLightPreprocessP50Ms,
        'lowLightPreprocessP95Ms': lowLightPreprocessP95Ms,
        'evalP50Ms': evalP50Ms,
        'evalP95Ms': evalP95Ms,
        'evalAvgMs': evalAvgMs,
        'evalFilterMode': evalFilterMode,
        'lowLightModeLabel': lowLightModeLabel,
        'lastInferenceMeanLuma': lastInferenceMeanLuma,
        if (nativeYuvConversionMs != null)
          'nativeYuvConversionMs': nativeYuvConversionMs,
        if (nativeYuvMode != null) 'nativeYuvMode': nativeYuvMode,
        if (nativeYuvFallback != null) 'nativeYuvFallback': nativeYuvFallback,
        'pendingStages': const [
          'cameraCallbackToDart',
          'mediaPipeInference',
          'eventChannelDelivery',
          'overlayRender',
        ],
      };

  static PipelineLatencySnapshot capture({
    Map<String, dynamic>? nativeYuvStats,
  }) {
    return PipelineLatencySnapshot(
      cameraFrames: YogaPerformanceMonitor.cameraFrames,
      submittedFrames: YogaPerformanceMonitor.submittedFrames,
      coalescedSkips: YogaPerformanceMonitor.coalescedSkips,
      landmarkEvents: YogaPerformanceMonitor.landmarkEvents,
      staleEvalDropped: YogaPerformanceMonitor.droppedAccuracy,
      dartPlaneCopyP50Ms: YogaPerformanceMonitor.percentileOfPrepareCopy(50),
      dartPlaneCopyP95Ms: YogaPerformanceMonitor.percentileOfPrepareCopy(95),
      dartPlaneCopyAvgMs: YogaPerformanceMonitor.averagePrepareCopyMs(),
      lowLightPreprocessP50Ms: YogaPerformanceMonitor.percentileOfPreprocess(50),
      lowLightPreprocessP95Ms: YogaPerformanceMonitor.percentileOfPreprocess(95),
      evalP50Ms: YogaPerformanceMonitor.percentileOfEval(50),
      evalP95Ms: YogaPerformanceMonitor.percentileOfEval(95),
      evalAvgMs: YogaPerformanceMonitor.averageEvalMs(),
      evalFilterMode: YogaPerformanceMonitor.evalLandmarkFilterMode,
      lowLightModeLabel: YogaPerformanceMonitor.lowLightInferenceMode,
      lastInferenceMeanLuma: YogaPerformanceMonitor.lastInferenceMeanLuma,
      nativeYuvConversionMs:
          (nativeYuvStats?['lastConversionMs'] as num?)?.toInt(),
      nativeYuvMode: nativeYuvStats?['lastUsedMode'] as String?,
      nativeYuvFallback: nativeYuvStats?['lastFallbackToLegacy'] as bool?,
    );
  }
}