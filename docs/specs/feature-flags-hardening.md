# Spec: Harden the feature-flag decision logic

## Context

The app has a feature-flag framework in `lib/**/feature_flags/`, with devotionals as the first gated feature. It works, and it fails closed. That property must stay. The work below adds three things: richer targeting (a blocklist and a minimum app version), a defined order for the checks, and better recovery when reading flags fails.

Read these first:

- `lib/domain/feature_flags/entities.dart`: `FeatureFlag`
- `lib/domain/feature_flags/features.dart`: the `Feature` enum and its `defaultEnabled`
- `lib/domain/feature_flags/policies.dart`: `isFeatureEnabled`, `rolloutBucket`
- `lib/infrastructure/feature_flags/feature_flags_repository.dart`: `parseFeatureFlag`
- `lib/application/feature_flags/feature_flags_cubit.dart`
- `docs/firestore/feature_flags.md`, `docs/specs/admin_feature_flags.md`, `docs/ARCHITECTURE.md` §9d

## Non-negotiables

1. **Stay fail-closed.** If a field is missing, malformed or out of range, the feature must never reach *more* users. Keep these as they are:
   - A missing `rollout_percentage` means 0.
   - An out-of-range percentage rejects the document, so the feature falls back to its `defaultEnabled`.
   - A missing document uses `defaultEnabled`.
2. **Stay backward compatible.** An existing `feature_flags/*` document must evaluate exactly as it does today. Every new field is optional, and leaving it out has no effect.
3. **Don't change `rolloutBucket`.** The admin portal mirrors it. The existing test vectors must still pass.
4. **Keep the field names** `enabled`, `rollout_percentage`, `user_ids`, `admins`. Only add fields.
5. **Keep the domain layer pure.** It must not import from `lib/app/`. Pass the app version in as a string.

## Changes

### 1. New optional fields on `FeatureFlag` and in `parseFeatureFlag`

| Firestore field | Dart | Default | Meaning |
|---|---|---|---|
| `blocked_user_ids` | `Set<String> blockedUserIds` | `{}` | These users never get the feature, even if they're in `user_ids` or are admins. |
| `min_app_version` | `String? minAppVersion` | `null` | Builds older than this never get the feature, including allowlisted users and admins. |

Parsing rules (fail closed):
- `min_app_version`: trim it. Blank counts as `null`. If it's present but not a valid version (see §3), **throw a `FormatException`**. The existing `parseAllSkippingInvalid` path then skips that document and reports the error, and the feature uses its default. Don't ignore a bad value.
- `blocked_user_ids`: parse it the same way as `user_ids`.

### 2. Evaluation order in `isFeatureEnabled` (first match wins)

```
1. Build-time override for this feature (§4)            → that value
2. No usable flag (missing / malformed / not loaded)     → feature.defaultEnabled
3. Signed out                                            → off
4. enabled == false (off switch)                         → off
5. App version below min_app_version (§3)                → off
6. user in blocked_user_ids                              → off
7. admins && user.isAdmin                                → on
8. user in user_ids                                      → on
9. rolloutBucket(key, uid) < rollout_percentage          → on, otherwise off
```

Change the signature to accept the app version, e.g. `required String appVersion`. Put the order above in the function's doc comment. Steps 3–9 must stay pure: no I/O and no globals.

### 3. Version comparison (new, in `policies.dart`)

`bool meetsMinimumVersion({required String appVersion, String? minimumVersion})`
- If `minimumVersion` is null, return `true`.
- Parse both values as dotted numbers. Drop any `+build` or `-suffix` before parsing, and treat missing parts as `0`, so `3.1` equals `3.1.0`.
- **Fail closed:** if `appVersion` is empty or can't be parsed while a minimum is set, return `false`. (A bad `minimumVersion` never reaches this function, because the parser rejects it.)
- Expose a parse helper, e.g. `List<int>? parseVersion(String)`. The parser uses it to validate `min_app_version`, and the tests use it too.

### 4. Build-time overrides for development and QA

- Read `const String.fromEnvironment('FEATURE_OVERRIDES')` once at DI time, for example `--dart-define=FEATURE_OVERRIDES=devotionals=off,other=on`.
- Format: comma-separated `<key>=<on|off|true|false|1|0>`, case-insensitive. Ignore unknown keys and malformed entries, so a typo affects only its own entry.
- **Ignore overrides in the prod flavor.** If the flavor config can't easily support that, add a doc comment saying prod builds must not set this, and add a check to CI.
- Pass the parsed `Map<Feature, bool>` into the cubit. Overrides are evaluated before everything else (step 1).

### 5. `FeatureFlagsCubit`

- Constructor: add `required String appVersion` and `Map<Feature, bool> overrides = const {}`. The app-scope instance gets `AppInfo.version` (`lib/app/app_info.dart`) and the parsed overrides from wherever it is created now (`lib/app/app.dart` / `lib/app/injection.dart`). Feed both into `FeatureFlagsState.isEnabled`.
- **Retry after an error.** Today, `onError` keeps the last flags, but `_flagsSub` stays non-null. Because the code uses `_flagsSub ??=`, the app never subscribes again until sign-out. Fix it like this:
  - In `onError`: report the error, keep the last flags, mark the state loaded, then cancel the subscription and set `_flagsSub = null`.
  - Resubscribe on the next session event that has a non-null user.
  - Don't retry in a tight loop.
- Keep the current sign-out behaviour: cancel the subscription and reset to defaults, so one user's access can't carry over to the next user.

### 6. Test helpers

Update `FakeFeatureFlagsRepository`, `flagsOn(...)` and `featureFlagsCubitFor(...)` in `test/helpers/` so existing widget tests compile unchanged. Give `appVersion` a default such as `'99.0.0'` in the helpers, so minimum-version checks never fail by accident.

### 7. Docs and admin-portal spec

- `docs/firestore/feature_flags.md`: add the new fields, the evaluation order from §2, and worked examples ("testers only", "everyone except X", "3.2.0 and later only").
- `docs/specs/admin_feature_flags.md`:
  - Add both fields to the data contract.
  - Update the JS evaluation reference so it matches §2 and §3 exactly.
  - Editor: add a "Blocked users" picker, and a "Minimum app version" input that only accepts valid versions.
  - "Check a user": add an app-version input, and give a reason for every result ("blocked", "below minimum version", ...).
- `docs/ARCHITECTURE.md` §9d: mention overrides and the new fields.

## Tests (required)

`test/domain/feature_flags_test.dart`:
- Each step of the order in §2 wins over every step after it:
  - The off switch beats allowlisted users and admins.
  - Blocked beats allowlisted and admin.
  - Minimum version beats allowlisted and admin.
- Signed out means off, even at 100%.
- Every version case:
  - equal versions pass
  - `3.1` equals `3.1.0`
  - `3.10.0` is newer than `3.9.9`
  - `+build` and `-beta` suffixes are ignored
  - an empty or unparseable app version with a minimum set means off
  - no minimum means on
- Override parsing:
  - each accepted value spelling
  - case-insensitive
  - unknown keys and malformed entries are ignored
  - an override beats a remote flag in both directions
- The existing bucket vectors still pass.

`test/infrastructure/feature_flags_repository_test.dart`:
- The new fields are parsed, and leaving them out has no effect.
- A malformed `min_app_version` causes the document to be skipped.
- A document written in today's format evaluates exactly as before.

`test/application/feature_flags/feature_flags_cubit_test.dart`:
- After a stream error, it keeps the last flags and resubscribes on the next signed-in session event.
- Sign-out still resets to defaults.

## Out of scope

- An `admins_only` restriction. `admins: true` with `rollout_percentage: 0` already gives admins-only.
- Router redirects for gated screens. The current `FeatureGate` / `UnavailablePage` approach stays.
- Any change to defaults (`devotionals` stays `defaultEnabled: false`) or to `rolloutBucket`.

## Done when

`dart format --set-exit-if-changed .`, `flutter analyze` and `flutter test` all pass. Every test above exists. The docs and the admin spec match the code. In your summary, list any behaviour change for existing flag documents (there should be none).
