# Step counter – final setup (Android + iOS, no HealthKit)

## 1. pubspec.yaml
```yaml
dependencies:
  flutter_background_service: ^5.0.10
  flutter_background_service_android: ^6.2.7   # AndroidServiceInstance
  flutter_local_notifications: ^17.0.0
  pedometer: ^4.0.2          # Android sensor stream
  pedometer_2: ^5.0.4        # iOS steps between two times (CoreMotion)
  permission_handler: ^11.3.1
  shared_preferences: any
  flutter_secure_storage: any
  get: any
```
Do NOT add the `health` package.

## 2. Android – `android/app/src/main/AndroidManifest.xml`
Add `xmlns:tools="http://schemas.android.com/tools"` to `<manifest>`, then inside it:
```xml
<uses-permission android:name="android.permission.ACTIVITY_RECOGNITION"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_HEALTH"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.WAKE_LOCK"/>
<uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS"/>
```
Inside `<application>`:
```xml
<service
    android:name="id.flutter.flutter_background_service.BackgroundService"
    android:foregroundServiceType="health"
    android:exported="false"
    tools:replace="android:exported,android:foregroundServiceType"/>
```
`android/app/build.gradle`: compileSdk and targetSdk 34 or higher.

Play Console → App content → Foreground services → declare type **Health**:
"Counts the user's daily steps while the app is closed and shows the count in the notification."
Also fill the Data safety form and add a privacy policy URL.

## 3. iOS
1. `ios/Runner/Info.plist`:
```xml
<key>NSMotionUsageDescription</key>
<string>We use your motion data to count your daily steps.</string>
<key>UIBackgroundModes</key>
<array>
  <string>fetch</string>
  <string>processing</string>
</array>
<key>BGTaskSchedulerPermittedIdentifiers</key>
<array>
  <string>dev.flutter.background.refresh</string>
</array>
```
2. Xcode → Runner → Signing & Capabilities → `+ Capability` → **Background Modes** → tick **Background fetch** and **Background processing**. (No HealthKit capability needed.)
3. `ios/Podfile`, in `post_install` (permission_handler needs this for Motion):
```ruby
target.build_configurations.each do |config|
  config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] ||= [
    '$(inherited)',
    'PERMISSION_SENSORS=1',
  ]
end
```
4. `ios/Runner/AppDelegate.swift`:
```swift
import flutter_background_service_ios
// inside didFinishLaunchingWithOptions, before `return`:
SwiftFlutterBackgroundServicePlugin.taskIdentifier = "dev.flutter.background.refresh"
```
5. Test on a real iPhone (the simulator has no step data). After a fresh install the first call may return 0.

## 4. main.dart
```dart
WidgetsFlutterBinding.ensureInitialized();
await StepBackgroundService.initialize();
await StepBackgroundService.saveApiBaseUrl(dotenv.env['BASE_URL'] ?? '');
await StepBackgroundService.restoreIfEnabled();   // after login state is known
```

## 5. Step counter page
`step_counter_page.dart` is already rewritten (replace your file). It now uses `StepTracker()`, refreshes on app resume, and shows an "Open Settings" button when the permission is permanently denied. Nothing else to change.

## How "app terminated" behaves
| | Android | iOS |
|---|---|---|
| Steps counted while app is swiped away | Yes (foreground service + hardware counter) | Yes (iPhone records them, CoreMotion keeps 7 days) |
| Server sync while swiped away | Yes, every N minutes | Only through iOS background fetch (OS picks the timing; none if the user force-quit) |
| After reboot | Auto-restarts (`autoStartOnBoot`) | Fetch resumes |
| When app reopens | Catches up from the sensor | Catches up from CoreMotion, then syncs |

iOS limits: it never relaunches a force-quit app, so the server sync waits until the next launch (the numbers are not lost). CoreMotion only counts steps from the iPhone itself, not Apple Watch.

## Store review checklist
- Privacy policy URL + Play Data safety form + Apple App Privacy label (steps are sent to your server).
- Don't use step data for ads or sell it. Apple's rule covers Motion & Fitness data too.
- Ask for permission only when the user opens the step feature, with a short explanation first.
- Keep the Android notification visible and let the user turn background tracking off (`StepBackgroundService.stop()`).
