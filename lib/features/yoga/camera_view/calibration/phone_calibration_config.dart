/// Tunable thresholds for floor-lean phone placement (portrait yoga setup).
abstract final class PhoneCalibrationConfig {
  /// Target tilt of the phone plane relative to the floor (degrees). Calibrate on device.
  static const double targetTiltMin = 58;
  static const double targetTiltMax = 78;

  static const double tiltTolerance = 4;

  /// Low-pass smoothing (0–1); higher = slower, smoother.
  static const double accelSmoothAlpha = 0.18;

  /// Gyro magnitude (rad/s) above which the phone is considered moving.
  static const double gyroMovementThreshold = 0.35;

  /// Accel delta between samples (m/s²) contributing to movement.
  static const double accelJitterThreshold = 1.2;

  static const Duration orientationHoldDuration = Duration(seconds: 2);
  static const Duration bodyHoldDuration = Duration(milliseconds: 2500);

  static const double landmarkVisibilityMin = 0.55;

  static const Duration sensorSampleInterval = Duration(milliseconds: 80);
}