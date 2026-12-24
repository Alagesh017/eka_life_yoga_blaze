/// Phase 16 end-to-end validation methodology (device-first).
///
/// ## Configuration matrix (change ONE profile per recording session)
/// See [E2eValidationProfile].
///
/// ## Pose scenarios (record separate JSONL per scenario × profile)
/// 1. Static standing  2. Fast arms  3. Fast legs  4. Forward bend
/// 5. Side stretch  6. Pose transition  7. Partial occlusion
/// 8. Moderate low-light  9. Uneven lighting
///
/// Tag recordings via [LowLightMeasurementScenario] + profile id in session notes.
///
/// ## Latency (live practice, debug monitor on)
/// - Dart plane copy: [YogaPerformanceMonitor] prepareCopy P50/P95
/// - Native YUV/JPEG: `getYuvPipelineStats` lastConversionMs + mode
/// - Low-light preprocess: `getLowLightFrameStats` preprocessMs
/// - Eval path: monitor eval P50/P95 (excludes full dart_eval if async)
/// - MediaPipe inference, EventChannel, overlay: **pending** — requires trace/profiler
///
/// ## Replay (landmark-only, same JSONL)
/// [LandmarkBenchmarkRunner] compares eval filter modes; **cannot** replay YUV/low-light
/// without pixel recordings — compare those on device with identical choreography.
///
/// ## Buffer safety (direct YUV pool)
/// - Conversion runs on the plugin worker thread; [YuvConversionBufferPool] reuses one
///   inference bitmap + row buffer (not recycled per frame).
/// - [PoseEngine] sets `inFlight` and skips new submits while MediaPipe `detectAsync` runs;
///   pooled bitmaps are held via `inFlightBitmap` until the LIVE_STREAM callback on main.
/// - `fromYuvConversionPool` bitmaps are never `recycle()`’d — only non-pool intermediates are.
/// - Pool is released on camera switch via [YuvPipelineConfig] reset path.
/// On-device sign-off: stress fast motion + verify no torn frames (visual/landmark spikes).
///
/// ## Production default remains profile A until device sign-off.
library;