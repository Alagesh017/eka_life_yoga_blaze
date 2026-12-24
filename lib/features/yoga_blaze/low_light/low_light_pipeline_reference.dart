/// Phase 14 audit — inference image path (preview is separate [CameraPreview]).
///
/// 1. **Format:** Android YUV420 (NV21 path) or iOS BGRA via [PoseLandmarkerService].
/// 2. **YUV→Bitmap:** NV21 pack → JPEG q=75 → decode → optional rotation (new bitmap).
/// 3. **Pre-inference:** scale long side to ≤480px ([PoseEngine.scaleForInference]).
/// 4. **Low-light (optional):** [LowLightPreprocessor] in-place on inference bitmap only.
/// 5. **MediaPipe:** LIVE_STREAM CPU, coalesced single in-flight frame.
/// 6. **Exposure:** CameraX / AVFoundation auto-exposure — not adjusted in app code.
/// 7. **Allocations:** YUV bytes from Dart copy; JPEG byte[]; decoded bitmap; rotation/
///    scale may allocate; enhancement reuses one row buffer where possible.
library;