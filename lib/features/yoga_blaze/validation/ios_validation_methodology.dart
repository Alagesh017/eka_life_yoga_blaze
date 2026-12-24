/// Phase 17 physical-device validation matrix for iOS (debug reports).
///
/// Use [DeviceValidationMetadata] + E2E latency snapshot on device.
/// Simulator: smoke tests only — not performance or overlay sign-off.
///
/// ## Scenarios
/// 1. Front portrait  2. Rear portrait  3. Front landscape  4. Rear landscape
/// 5. Camera switch  6. Permission denied  7. Background/foreground
/// 8. Interruption recovery  9–10. Fast arms/legs  11. Low light  12. Long session
///
/// ## Native path
/// - Camera: Flutter `camera` plugin → BGRA8888 → `processCameraFrame`
/// - Conversion: [BgraInferencePipeline] pooled rotate+scale (≤480 long side)
/// - Low-light: [LowLightPreprocessor] inference-only, default OFF
/// - Coordinates: shared Dart mapper (same as Android Blaze)
library;