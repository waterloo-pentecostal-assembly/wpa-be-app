# WPA Bible Engagement App

A Flutter app (iOS and Android) for the WPA community: Bible series with daily engagement content, challenge groups, prayer requests, testimonies and a discussion forum, backed by Firebase. The backend (Firestore rules, Cloud Functions, emulator setup) lives in a separate repo, [wpa-be-firebase](https://github.com/waterloo-pentecostal-assembly/wpa-be-firebase).

## Documentation

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md): layers and dependency rules, DI, state, routing, deep links, testing, and how to add a feature.
- [`CHANGELOG.md`](CHANGELOG.md): what changed in each tester build, and the backend changes it relies on.
- [`docs/DEPLOYMENT.md`](docs/DEPLOYMENT.md): shipping dev and prod builds to testers and the stores (Firebase App Distribution, Google Play, TestFlight, App Store), signing and versioning.
- [`docs/ui/FEATURES.md`](docs/ui/FEATURES.md): features and business rules.
- [`docs/ui/SCREENS.md`](docs/ui/SCREENS.md): the UI contract, screen by screen.
- [`docs/ui/UI_REBUILD_GUIDE.md`](docs/ui/UI_REBUILD_GUIDE.md): what a UI redesign may and may not change.
- [`docs/ui/REDESIGN_NOTES.md`](docs/ui/REDESIGN_NOTES.md): the November 2026 redesign (Figma source, design system, phone/tablet layouts) and the Figma features still to build.
- [`docs/firestore/`](docs/firestore/): Firestore schema notes (`bible_series`, `completions`, `saved_verses`, `challenge_groups`, `feature_flags`, …). `challenge_groups.md` also lists the rules and the callable function the backend needs for challenge groups.
- [`docs/specs/admin_feature_flags.md`](docs/specs/admin_feature_flags.md): spec for the admin portal's Feature flags page (to be built in [wpa-be-admin](https://github.com/waterloo-pentecostal-assembly/wpa-be-admin)).

## Prerequisites

- **Flutter stable 3.50.0**, the version CI pins in `.github/workflows/ci.yml`. The resolved dependencies in `pubspec.lock` need at least Flutter 3.47 / Dart 3.13. Install it from [flutter.dev](https://docs.flutter.dev/get-started/install), then run `flutter doctor` and fix any errors.
- **Android:** Android Studio / Android SDK and JDK 17 (the Gradle build targets Java 17).
- **iOS (macOS only):** Xcode and CocoaPods.

Then fetch dependencies:

```sh
flutter pub get
```

## Firebase config files (required, gitignored)

The app won't build without these files. They are not in the repo; get them from the Firebase console (*Project settings → General → Your apps*). Ask for access to the projects.

| File | Firebase project | App |
|---|---|---|
| `android/app/src/dev/google-services.json` | `wpa-be-app-dev` | Android `church.wpassembly.beapp.dev` |
| `android/app/src/prod/google-services.json` | `wpa-be-app` | Android `church.wpassembly.beapp` |
| `ios/config/dev/GoogleService-Info.plist` | `wpa-be-app-dev` | iOS `church.wpa.beapp.dev` |
| `ios/config/prod/GoogleService-Info.plist` | `wpa-be-app` | iOS `church.wpa.beapp` |

You don't need to add the iOS plists to the Xcode project. The **Firebase setup** build phase copies `ios/config/<flavor>/GoogleService-Info.plist` into the app bundle, choosing the flavor from the build configuration name (`Debug-Dev`, `Release-Prod`, …).

Optional: `android/key.properties` (also gitignored) holds the release keystore (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Without it, release builds are not signed with the upload key; debug builds work fine.

## Flavors

| Mode | Entry point (`-t`) | `--flavor` | iOS scheme | Backend |
|---|---|---|---|---|
| `dev` | `lib/app/flavors/main_dev.dart` | `dev` | `Dev` | Firebase project `wpa-be-app-dev` |
| `local_dev` | `lib/app/flavors/main_local_dev.dart` | `dev` | `Dev` | Firestore on a **local emulator** at `localhost:8081` (`10.0.2.2:8081` from the Android emulator). Auth, Storage and Messaging still use `wpa-be-app-dev`. |
| `prod` | `lib/app/flavors/main_prod.dart` | `prod` | `Prod` | Firebase project `wpa-be-app` |

`local_dev` has no native flavor of its own; it reuses `dev`. Start the Firestore emulator first (see [wpa-be-firebase](https://github.com/waterloo-pentecostal-assembly/wpa-be-firebase)).

App Check uses the debug providers in `dev` and `local_dev`, and Play Integrity / App Attest (with DeviceCheck fallback) in `prod`. If App Check is enforced on the dev project, register the debug token that the app prints in the device logs on first run (Firebase console → App Check → Manage debug tokens).

Crash reports go to Firebase Crashlytics in the flavor's own project (Firebase console → Crashlytics). Debug builds don't report, so test crash reporting with a profile or release build. Uncaught errors show up as crashes. Errors the app catches but doesn't expect (`reportError`, `userMessageFor`) show up as non-fatal issues. Each report includes the signed-in user's uid, the `environment` key and the screens visited before the crash. Everything goes through `lib/app/error_handling.dart`. Release builds upload symbols automatically: Android R8 mapping files through the Crashlytics Gradle plugin, and iOS dSYMs through the **Upload Crashlytics symbols** build phase.

## Running

```sh
# dev (remote dev Firebase)
flutter run -t lib/app/flavors/main_dev.dart --flavor dev

# local_dev (Firestore emulator must be running)
flutter run -t lib/app/flavors/main_local_dev.dart --flavor dev

# prod
flutter run -t lib/app/flavors/main_prod.dart --flavor prod
```

### iOS notes

- `flutter run` / `flutter build ios` run `pod install` for you. If Xcode reports that the Pods sandbox is out of sync, run `cd ios && pod install`.
- To change signing or run from Xcode, open `ios/Runner.xcworkspace` (not the `.xcodeproj`) and pick the `Dev` or `Prod` scheme.
- iPhone is portrait-only; iPad and Android support all orientations.

### Background audio

Audio keeps playing in the background and when the app is closed, with lock screen / notification controls (`audio_service`). This needs the platform setup already in the repo: the iOS `audio` background mode in `Info.plist`, and on Android `MainActivity` extending `AudioServiceActivity` plus the `AudioService` / `MediaButtonReceiver` entries and foreground-service permissions in `AndroidManifest.xml`. Verify background and lock screen behaviour on physical devices. See `docs/ARCHITECTURE.md` §9b.

### VS Code

`.vscode/` is gitignored. To run and debug from VS Code, create `.vscode/launch.json`:

```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "wpa-be-app-dev",
      "request": "launch",
      "type": "dart",
      "program": "lib/app/flavors/main_dev.dart",
      "args": ["--flavor", "dev"]
    },
    {
      "name": "wpa-be-app-local-dev",
      "request": "launch",
      "type": "dart",
      "program": "lib/app/flavors/main_local_dev.dart",
      "args": ["--flavor", "dev"]
    },
    {
      "name": "wpa-be-app-prod",
      "request": "launch",
      "type": "dart",
      "program": "lib/app/flavors/main_prod.dart",
      "args": ["--flavor", "prod"]
    }
  ]
}
```

## App version (`APP_VERSION`)

The Profile screen shows `Version <x>`, taken from `AppInfo.version` in `lib/app/app_info.dart`:

```dart
String.fromEnvironment('APP_VERSION', defaultValue: '4.0.0');
```

- Pass `--dart-define=APP_VERSION=x.y.z` to `flutter run` or `flutter build` to override it.
- The default must match `version:` in `pubspec.yaml`. `test/app/routes_test.dart` fails if they differ, so update both when you bump the version.
- Feature flags compare it with `min_app_version` (`docs/firestore/feature_flags.md`), so release builds must pass the real version: a flag with a minimum is off on a build whose version is wrong or can't be parsed.

## Feature overrides (`FEATURE_OVERRIDES`)

For development and QA, force gated features on or off on one build, whatever the `feature_flags` documents say:

```sh
flutter run -t lib/app/flavors/main_dev.dart --flavor dev --dart-define=FEATURE_OVERRIDES=devotionals=on
```

The value is comma-separated `<key>=<on|off|true|false|1|0>` (case-insensitive); unknown keys and malformed entries are ignored. The prod flavour ignores it.

## Checks (same as CI)

CI (`.github/workflows/ci.yml`) runs on pull requests to `dev` and `master`:

```sh
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

Tests need no Firebase project or config files. They use fakes, `mocktail` and `fake_cloud_firestore`. Layout:

- `test/domain`: rules
- `test/application`: cubits
- `test/infrastructure`: repositories
- `test/app`: router, redirects, deep links
- `test/presentation`: screen smoke tests at phone and tablet widths, plus layout primitives

To review the UI visually, run the smoke tests in screenshot mode. They render each screen inside the real shell with the bundled fonts at phone, tablet-portrait and tablet-landscape sizes and write PNGs to `build/screenshots/`:

```sh
flutter test test/presentation/screens_test.dart --dart-define=SCREENSHOTS=true
```

## Building for release

Signing, versioning and how to upload each build are covered in [`docs/DEPLOYMENT.md`](docs/DEPLOYMENT.md). Use the `prod` flavor and pass the version:

```sh
# Android
flutter build appbundle -t lib/app/flavors/main_prod.dart --flavor prod --dart-define=APP_VERSION=4.0.0
flutter build apk       -t lib/app/flavors/main_prod.dart --flavor prod --dart-define=APP_VERSION=4.0.0

# iOS
flutter build ipa -t lib/app/flavors/main_prod.dart --flavor prod --dart-define=APP_VERSION=4.0.0
```

Release binaries are published as GitHub Releases, not committed (`releases/` is gitignored).
