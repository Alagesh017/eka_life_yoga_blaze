import '../model/daily_step_data.dart';

/// Platform step-counting facade (Health Connect / HealthKit + sensor fallback).
abstract class StepCounterRepository {
  Future<bool> isAvailable();

  /// Health Connect installed (Android) or HealthKit present (iOS).
  Future<bool> isHealthPlatformInstalled();

  Future<bool> hasPermissions();

  /// Step read in Health Connect / HealthKit (not activity recognition alone).
  Future<bool> hasHealthStepsReadAccess();

  Future<bool> requestPermissions();

  Future<void> openHealthPlatformInstall();

  /// Android: open Health Connect permission screen for this app.
  Future<void> openHealthConnectPermissionSettings();

  Future<DailyStepData> getTodaySteps();

  Future<DailyStepData> getStepsForDate(DateTime date);

  Stream<DailyStepData> watchTodaySteps();

  Future<DailyStepData> refreshTodaySteps();

  /// Human-readable tracking source for diagnostics UI.
  Future<String> trackingSourceLabel();
}