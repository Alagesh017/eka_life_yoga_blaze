# Step counter (Health Connect / Apple Health)

## Architecture

- **`StepCounterRepository`** (`repository/`) — permissions, daily reads, live polling.
- **`health` package** — Android Health Connect + iOS HealthKit (`getTotalStepsInInterval`, distance).
- **Android fallback** — native `TYPE_STEP_COUNTER` via method channel `com.dce.educer/step_sensor` when Health Connect is not installed (steps while app is killed are limited; see limitations).
- **`StepCounterService`** — unchanged backend sync (`/step_data`).
- **`StepEngine`** — day rollover, server/local merge, Android sensor baseline (fallback only).
- **No foreground background service** — steps after kill/resume come from Health Connect / HealthKit.

## Packages

| Added | Removed |
|-------|---------|
| `health` ^13.1.3 | `pedometer` |
| | `pedometer_2` |
| | `flutter_background_service` |
| | `flutter_local_notifications` (was step-only) |

## Platform setup

### Android

- `MainActivity` extends `FlutterFragmentActivity` (Health Connect permission UI).
- Manifest: `health.READ_STEPS`, `READ_DISTANCE`, `READ_HEALTH_DATA_HISTORY`, Health Connect queries + permission rationale intent.
- User should install **Health Connect** (Play Store) on devices where it is not bundled (Android 13 and below).

### iOS

- `NSHealthShareUsageDescription`, `NSHealthUpdateUsageDescription` in Info.plist.
- `Runner/Runner.entitlements` with HealthKit.
- Enable **HealthKit** capability in Xcode for your team (if not already).

## Testing terminated-app tracking

1. Grant activity + Health permissions on Steps screen.
2. Walk with app in background, then force-stop the app.
3. Walk 5–10 minutes.
4. Reopen app — today's total should increase from Health Connect / Apple Health.
5. Pull to refresh / resume app — backend sync via existing API.

**Android without Health Connect:** only sensor fallback; steps while killed are captured on next open from cumulative sensor delta (not full history).

## Known limitations

- **Android < 14 / no HC:** install Health Connect or use limited sensor fallback.
- **Health Connect recording** depends on device OEM and HC version; not all devices expose on-device recording to third-party apps.
- **iOS:** no Flutter process after force-quit; steps catch up on next open from HealthKit.
- **Estimated distance** when platform distance is missing (`Distance (est.)` in UI).