/// Coordinate pipeline reference (Phase 13 audit).
///
/// ## Native → Dart
/// - Kotlin rotates the camera bitmap by `rotationDegrees` before MediaPipe.
/// - Landmarks are normalized (0–1) in that oriented bitmap space.
/// - EventChannel delivers sparse [PoseLandmark] with visibility/presence.
///
/// ## Yoga evaluation (angles)
/// 1. `PoseFrameMetadata.bufferSize` — raw camera buffer WxH.
/// 2. `orientedPixelSize` — swaps WxH when rotation is 90°/270°.
/// 3. `px = norm * oriented`, `py = norm * oriented`.
/// 4. `translateX` / `translateY` ([coordinates_translator]) → screen axes.
/// 5. Canvas size = [YogaCanvasMetrics.accuracyCanvasSize] (Blaze stage: 70% height).
/// 6. [YogaAngleInput.fromScreenAxes] — joint angles (legacy ML Kit math).
///
/// ## Overlay (preview dots)
/// 1. Same normalized landmarks from [LandmarkProcessor] overlay path.
/// 2. [PoseOverlayCoordinateMapper] — BoxFit.cover on **preview content** size.
/// 3. Front camera: optional `mirrorHorizontal` on norm X only (not on Y).
/// 4. Android: preview texture may get an extra horizontal flip via preference;
///    landmark dots flip when the preview is already selfie-mirrored.
///
/// Preview mirroring and evaluation mirroring are **different** code paths.
library;