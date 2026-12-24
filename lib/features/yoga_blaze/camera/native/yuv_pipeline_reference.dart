/// Phase 15 audit — Android inference path allocations (preview unchanged).
///
/// **Legacy ([YuvPipelineMode.legacyJpeg]) — production default**
/// 1. Dart copies Y/U/V planes per frame.
/// 2. Pack NV21 (`width*height*1.5` bytes, new each frame).
/// 3. JPEG compress q=75 → growable `ByteArrayOutputStream`.
/// 4. `BitmapFactory.decode` → full-size ARGB bitmap.
/// 5. Rotation → optional second full bitmap (`Matrix.postRotate`).
/// 6. Scale long side ≤480 → optional third bitmap.
/// 7. [LowLightPreprocessor] in-place on inference bitmap.
/// 8. MediaPipe `detectAsync` (bitmap held until callback).
///
/// **Direct ([YuvPipelineMode.directInference]) — experimental**
/// 1. Same Dart plane copies.
/// 2. Single pass YUV → inference-sized bitmap (rotate + scale), bilinear.
/// 3. Reuses one pooled inference bitmap + row buffer on worker thread.
/// 4. Low-light + MediaPipe unchanged.
/// 5. On failure → automatic fallback to legacy path for that frame.
library;