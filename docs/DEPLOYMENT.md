# Deploying the app

How to build and ship the app to testers and to the stores, for both flavors on both platforms.

| | Android | iOS |
|---|---|---|
| **dev** (testers, `wpa-be-app-dev` backend) | Firebase App Distribution | TestFlight, App Store Connect app **WPA Bible Engagement Dev** |
| **prod** (`wpa-be-app` backend) | Google Play Console (internal testing → production) | TestFlight, then the App Store, App Store Connect app **WPA Bible Engagement App** |

Dev builds talk to the dev Firebase project, so testers need a separate account created in the dev app. Their real login doesn't exist there. Dev builds install alongside the store app and show up as **WPA BE DEV** on the home screen.

## Identifiers

Each store record and Firebase app is tied to one package name or bundle ID, and they must match the build exactly.

| | Package / bundle ID | Firebase project | Store record |
|---|---|---|---|
| Android dev | `church.wpassembly.beapp.dev` | `wpa-be-app-dev` | none (App Distribution only) |
| Android prod | `church.wpassembly.beapp` | `wpa-be-app` | Play Console |
| iOS dev | `church.wpa.beapp.dev` | `wpa-be-app-dev` | App Store Connect: WPA Bible Engagement Dev |
| iOS prod | `church.wpa.beapp` | `wpa-be-app` | App Store Connect: WPA Bible Engagement App |

The Android IDs moved from `church.wpa.beapp*` to `church.wpassembly.beapp*` after a Play Console issue. iOS kept the original IDs. Firebase can't rename an app's package, so after a rename you have to register a **new** Firebase app and download a fresh config file. Editing the package name inside `google-services.json` by hand makes the app build, but App Distribution, Crashlytics and App Check break. In the dev project, the old Android app is labelled `wpa-be-app-dev-andriod-OLD`.

> **Known gap (prod Android):** `wpa-be-app` has no Firebase Android app registered as `church.wpassembly.beapp`. The prod `google-services.json` entry for it reuses an old `church.wpa.beapp` app ID. Register a new Android app with that package in `wpa-be-app` and replace `android/app/src/prod/google-services.json` before relying on prod Crashlytics or App Check (Play Integrity).

## One-time setup

### Both platforms

- The Firebase config files listed in the [README](../README.md#firebase-config-files-required-gitignored).
- Firebase CLI (`npm i -g firebase-tools`, then `firebase login`) if you upload Android builds from the command line.

### Android: release signing

Release builds are signed with the **upload key** when `android/key.properties` exists (it's gitignored):

```properties
storePassword=<password>
keyPassword=<password>
keyAlias=upload
storeFile=/absolute/path/to/upload-keystore.jks
```

- The keystore and its passwords are kept **outside the repo** (currently in an `android-upload-certs/` folder next to the checkout). Never commit them. Ask the maintainer for a copy.
- Upload certificate SHA-256: `4E:BE:6A:AB:13:7B:5A:CC:83:26:C6:55:53:E9:A0:A1:97:54:61:18:48:02:24:6C:AA:F7:59:8A:09:A1:C7:3B`. Check a build with `apksigner verify --print-certs <apk>`.
- Play uses Play App Signing: you sign with the upload key, and Google re-signs with the app signing key. If the upload key is lost, request an upload key reset in Play Console. Don't create a new Play app.
- Without `key.properties`, release builds fall back to the debug key, and Play rejects them.

### iOS: Apple account

- Sign in to Xcode: **Settings → Accounts → + → Apple ID**, team **Waterloo Pentecostal Assembly** (`8Q697G68CB`). Signing is automatic.
- Your App Store Connect role must be **Admin** (or have access to cloud-managed distribution certificates) so Xcode can create the distribution certificate. Only the Account Holder can grant that.
- Optional, for command-line uploads: an App Store Connect API key (Users and Access → Integrations → App Store Connect API). The Account Holder has to request API access once. Keep the `.p8` file out of the repo.

## Versioning

Bump these before every release. Stores reject a build number they've already seen.

| What | Where | Notes |
|---|---|---|
| Version name (`4.0.0`) | `version:` in `pubspec.yaml` **and** the `APP_VERSION` default in `lib/app/app_info.dart` | `test/app/routes_test.dart` fails if they differ. Also pass `--dart-define=APP_VERSION=x.y.z` to every build, since feature flags compare it with `min_app_version`. |
| Android build number (`versionCode`) | the `+N` in `pubspec.yaml` (`4.0.0+1`) | Must be higher than any build already uploaded to the Play app on any track. Check Play Console first. App Distribution doesn't enforce it, but bump it anyway so testers get it as an update. |
| iOS version (`MARKETING_VERSION`) | Xcode project (Runner target → General → Version) | **Hard-coded in `ios/Runner.xcodeproj/project.pbxproj`**, not read from `pubspec.yaml`. Keep it in step with the version name. |
| iOS build number (`CURRENT_PROJECT_VERSION`) | Xcode project (Runner target → General → Build) | **Also hard-coded** (currently `7`). `--build-number` and the pubspec `+N` don't change it. It must be unique per version in each App Store Connect app. |

## Before you ship

1. Run the checks from the README ([Checks](../README.md#checks-same-as-ci)): format, analyze, test.
2. Release the backend first. Deploy the latest rules, indexes and functions from wpa-be-firebase to the matching project, and run any backfills. See [Releasing the backend](#releasing-the-backend-wpa-be-firebase).
3. **App Check:** dev builds use the App Check *debug* provider, which gives each install a random token. If App Check is enforced in `wpa-be-app-dev`, testers' requests are rejected unless their tokens are registered. Keep enforcement off in the dev project. Prod uses Play Integrity and App Attest, so the prod Firebase apps need to be registered correctly (see the known gap above).
4. **Push on iOS:** TestFlight and App Store builds use Apple's production push service. Each Firebase project needs an APNs auth key (`.p8`) under Project settings → Cloud Messaging → Apple app configuration.

## Releasing the backend (wpa-be-firebase)

The app depends on Firestore rules, indexes and Cloud Functions that live in [wpa-be-firebase](https://github.com/waterloo-pentecostal-assembly/wpa-be-firebase). Without them, new features fail at runtime: the rules end with a catch-all deny, so a collection without its own rules block is refused, a missing index fails its query, and a missing callable (such as `nudgeChallengeGroupMember`) returns `not-found`. The wpa-be-firebase README has the full deployment reference. This section covers what to do for each app release.

**Order:** backend first, then the app.
- Deploy to `wpa-be-app-dev` before sending a dev build to testers.
- Deploy to `wpa-be-app` before a prod build reaches anyone, meaning before the Play internal track or TestFlight, and well before store rollout.
- Prod users keep running the old app (currently 3.0.1) until they update. Backend changes must keep working for that version, for example the legacy forum author fields and the placeholder `user_snippet` on anonymous posts (see `docs/firestore/user_snippets.md`).

### 1. Get the right code and test it

```sh
cd wpa-be-firebase
git checkout dev && git pull           # prod: deploy the exact commit you tested on dev
npm --prefix functions-v2 ci
npm --prefix functions-v2 run lint
npm --prefix functions-v2 test
npm --prefix functions-v2 run test:integration   # rules + functions against the emulator
```

### 2. Deploy

Always pass `--project` so you can't deploy to the wrong environment by accident. The CLI's default project is `wpa-be-app-dev`.

```sh
P=wpa-be-app-dev   # or wpa-be-app for prod

# Rules: check they compile, then deploy
firebase deploy --only firestore:rules --project $P --dry-run
firebase deploy --only firestore:rules --project $P

# Indexes, including TTL field overrides such as challenge_group_nudges.expire_at
firebase deploy --only firestore:indexes --project $P

# Functions (all, or only what changed)
firebase deploy --only functions --project $P
firebase deploy --only functions:nudgeChallengeGroupMember,functions:syncUserSnippets --project $P
```

- **Never run a bare `firebase deploy`.** Always use `--only`.
- **Index deploys:** the CLI offers to delete live indexes that aren't in `firestore.indexes.json`. Answer **No** unless you mean to remove them, and never pass `--force`. New indexes take a few minutes to build, and queries that need them fail until they show **Enabled** (Firebase console → Firestore → Indexes, or `firebase firestore:indexes --project $P`).
- **Function deploys:** the CLI offers to delete functions that are live but no longer in the source. Read the list before answering.

> **Warning: series snippet functions.** The admin console now writes `series_content_snippet` itself, and its README says the `updateSeriesContentSnippetOnWrite` / `OnUpdate` / `OnDelete` functions must be undeployed, because they append duplicate snippet entries. They are **still exported** in `functions-v2/src/updates/`, so `firebase deploy --only functions` deploys them again. Until they're removed from the source, either deploy only the functions you need by name, or delete them again after a full deploy:
>
> ```sh
> firebase functions:delete updateSeriesContentSnippetOnWrite updateSeriesContentSnippetOnUpdate updateSeriesContentSnippetOnDelete --project $P
> ```

### 3. Backfills (wpa-be-admin)

Data written before a new trigger existed doesn't get fixed up on its own. Run the matching backfill from wpa-be-admin **after** the functions are deployed. Do a dry run first, and do dev before prod:

```sh
cd wpa-be-admin-2
npm run backfill:search-tokens -- --env dev --dry-run    # people / group search tokens
npm run backfill:search-tokens -- --env dev
npm run backfill:user-snippets -- --env dev --dry-run    # user_snippet on posts, threads, groups…
npm run backfill:user-snippets -- --env dev
# repeat with --env prod
```

The backfills are safe to run again. See the wpa-be-admin README for the options.

### 4. Configure data

Some app behaviour is controlled by data, not code, and is set separately in each project:
- **Feature flags** (`feature_flags/{key}`, e.g. `devotionals`): set them in the admin console's Feature flags page.
- **App Check enforcement and APNs keys:** set them in the Firebase console (see [Before you ship](#before-you-ship)).

### 5. Check it worked

```sh
firebase functions:list --project $P       # the expected functions, and no series snippet functions
firebase firestore:indexes --project $P    # matches firestore.indexes.json
```

Then do a quick check in the app built for that environment: sign in, open a series, open a challenge group and send a report from Report a Problem.

## Android dev → Firebase App Distribution

```sh
flutter build apk --release --flavor dev -t lib/app/flavors/main_dev.dart --dart-define=APP_VERSION=4.0.0
# → build/app/outputs/flutter-apk/app-dev-release.apk
```

Upload it in the **console**: Firebase console → `wpa-be-app-dev` → App Distribution → select the app **wpa-be-app-dev-andriod** (`church.wpassembly.beapp.dev`, not the `-OLD` one) → drag in the APK → add testers or a group and release notes → Distribute.

Or use the **CLI**:

```sh
firebase appdistribution:distribute build/app/outputs/flutter-apk/app-dev-release.apk \
  --app 1:744695216061:android:ccbe84bcf710da4dda84d4 \
  --groups "testers" \
  --release-notes "4.0.0 dev build 2: ..."
```

Testers get an email invite. On first install they need to allow installs from unknown sources.

## Android prod → Google Play

```sh
flutter build appbundle --release --flavor prod -t lib/app/flavors/main_prod.dart --dart-define=APP_VERSION=4.0.0
# → build/app/outputs/bundle/prodRelease/app-prod-release.aab
```

1. Play Console → the app → **Testing → Internal testing → Create new release**.
2. Upload the `.aab`, add release notes, then **Next → Save and publish**. Internal testers get it within minutes, with no review.
3. Optional: promote the same release to **Closed testing** for a wider group. This goes through review.
4. When it's ready, promote it to **Production**. You can roll it out to a percentage of users first.

Play only accepts the prod package, release-signed with the upload key. Dev builds (`.dev` package) and debug builds can't go on this listing.

## iOS dev → TestFlight

```sh
flutter build ipa --release --flavor dev -t lib/app/flavors/main_dev.dart --dart-define=APP_VERSION=4.0.0
# archive → build/ios/archive/Runner.xcarchive
# ipa     → build/ios/ipa/  (only when export signing succeeds)
```

If the export step fails ("No Accounts" or "No signing certificate 'iOS Distribution' found"), upload from Xcode instead:

1. `open build/ios/archive/Runner.xcarchive` opens it in the Organizer.
2. **Distribute App → App Store Connect → Distribute**, with automatic signing. Don't choose *TestFlight Internal Only*, because that build can't be given to external testers.
3. Wait for "Upload completed". Warnings saying *Upload Symbols Failed* for Firebase or Google frameworks are expected (Google doesn't ship dSYMs for them) and harmless.

If you exported an `.ipa`, you can upload it with the **Transporter** app instead.

Then, in App Store Connect → **WPA Bible Engagement Dev → TestFlight**:

1. The build appears after about 5–15 minutes of processing.
2. **Missing Compliance:** choose **None of the algorithms mentioned above**. The app only uses standard HTTPS. Adding `ITSAppUsesNonExemptEncryption = NO` to `ios/Runner/Info.plist` would skip this question on every upload.
3. **Internal testers** (users on the App Store Connect team): add them to an internal group with the build. They can install right away.
4. **External testers** (church members): fill in **Test Information** once (description, feedback email, privacy policy URL, and a demo account *on the dev backend* for Apple's reviewer). Add the build to an external group and submit it for beta review. After approval, invite people by email or share a public link.

Testers install the **TestFlight** app and accept the invite.

## iOS prod → TestFlight → App Store

```sh
flutter build ipa --release --flavor prod -t lib/app/flavors/main_prod.dart --dart-define=APP_VERSION=4.0.0
```

1. Upload it the same way as dev. It goes to **WPA Bible Engagement App**, which Xcode picks from the `church.wpa.beapp` bundle ID.
2. Optional: test it through that app's TestFlight first.
3. **Distribution** tab → create version `4.0.0` (it must match `MARKETING_VERSION`) → fill in What's New and any updated screenshots or metadata → select the build → **Add for Review → Submit**.
4. Once it's approved, release it manually or automatically, depending on what you chose.

## Release notes for testers

Testers send feedback from the app: **Profile → Report a Problem**. Each report automatically includes the app version, device and recent screens. Login problems can't be reported in the app (you have to be signed in), so give testers an email contact in the release notes.

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| App Distribution: *APK package name 'X' does not match your Firebase app's package name 'Y'* | You uploaded to the wrong Firebase app, or the app was never registered with the current package. Pick the right app, or register a new one and replace `google-services.json` (see [Identifiers](#identifiers)). |
| Play: version code already used | Bump the `+N` in `pubspec.yaml` above the highest version code in Play Console. |
| Play: APK/AAB signed in debug mode or with the wrong key | `android/key.properties` is missing or points at the wrong keystore. |
| Xcode / `flutter build ipa`: *No Accounts*, *No signing certificate "iOS Distribution" found* | Xcode isn't signed in, or your role can't create distribution certificates. Sign in, ask the Account Holder for Admin, or use the Organizer upload. |
| App Store Connect: build number already used | Bump `CURRENT_PROJECT_VERSION` in Xcode (Runner → General → Build). |
| Upload *Upload Symbols Failed* for FirebaseAnalytics, FirebaseFirestoreInternal, GoogleAds… | Expected. Ignore it. |
| Firebase email *Crashlytics has detected a missing dSYM for version X (N)* | The build's **Upload Crashlytics symbols** phase couldn't reach Firebase (for example, a build made behind a proxy), so crashes from that build aren't symbolicated. Upload the archive's dSYMs by hand: `build/ios/SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/upload-symbols -gsp ios/config/<dev\|prod>/GoogleService-Info.plist -p ios ~/Library/Developer/Xcode/Archives/<date>/Runner.xcarchive/dSYMs`. The UUID in the email tells you which dSYM (`dwarfdump --uuid <dSYM>`). |
| Testers can't log in to the dev build | The dev backend has separate accounts. They need to sign up in the dev app. |
| Dev build: every Firestore call fails with permission errors | App Check is enforced in `wpa-be-app-dev`. Turn enforcement off or register the device's debug token. |
