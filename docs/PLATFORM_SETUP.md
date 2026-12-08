# Eka Life Yoga — platform setup (migrated from Educer-MainApp)

## Application identity

| Platform | Identifier |
|----------|------------|
| Android `applicationId` | `com.dce.educer` |
| iOS `PRODUCT_BUNDLE_IDENTIFIER` | `com.dce.educer` |
| Native auth channel | `com.dce.educer/social_auth` |

## Firebase

- **Android:** `android/app/google-services.json` (package `com.dce.educer`, project `educer-notify`).
- **iOS:** `GoogleService-Info.plist` is **not** in either repo. Download it from the Firebase console for bundle `com.dce.educer` and add:

  `ios/Runner/GoogleService-Info.plist`

  Then add the file to the Runner target in Xcode if needed.

## Android release signing

1. Copy `android/key.properties.example` → `android/key.properties` (gitignored).
2. Point `storeFile` at your existing `upload-keystore.jks` (same as Educer-MainApp).
3. Do **not** commit passwords or keystore files.

## Assets

`pubspec.yaml` declares `assets/` and `.env`. Add feature-specific paths when you migrate screens from Educer-MainApp (e.g. `assets/audio/`, pose models).

## Dependencies

Runtime Dart packages are kept minimal for the current shell (GetX, dotenv, connectivity, etc.). Add packages from Educer-MainApp **when you port the feature** that needs them (camera, ML Kit, Firebase messaging, health, and so on).

## Notes

- Google Sign-In on Android is implemented in `MainActivity.kt` (native), not via `google_sign_in` pub package.
- Apple Sign-In is implemented in `AppDelegate.swift`.
- Old `AppDelegate` referenced `flutter_background_service_ios`; that package is not in `pubspec.yaml` and was intentionally omitted until step-counter migration adds it.
- Release builds use R8 only when `key.properties` is present; otherwise release signs with debug keys for local testing.