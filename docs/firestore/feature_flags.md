## Collection: `feature_flags`

Feature gates: release a feature to everyone or to a subset of users (admins, named users, a percentage of users), keep it from some users or from old app builds, and turn it off again, without an app release. One document per gated feature; the document id is the feature's key. Admins edit them in the admin portal (spec: [`../specs/admin_feature_flags.md`](../specs/admin_feature_flags.md)). The app only **reads** them.

The app listens to the whole collection while someone is signed in, so a change applies within seconds on open apps; no restart needed.

### Fields

| Field | Description |
|---|---|
| `enabled` *(bool)* | Master switch. `false`: off for everyone, whatever the audiences below. Required |
| `rollout_percentage` *(number, 0 to 100)* | Share of users who get the feature. `100` releases it to everyone. Optional (missing: 0). Whole numbers; a fraction is truncated |
| `user_ids` *(array of string)* | `users/{uid}` ids who get the feature whatever the percentage (testers, staff). Optional (missing: nobody) |
| `admins` *(bool)* | Every admin (`users/{uid}.is_admin`) gets the feature. Optional (missing: `false`) |
| `blocked_user_ids` *(array of string)* | `users/{uid}` ids who **never** get the feature, even if they're in `user_ids`, are admins, or the percentage is 100. Optional (missing, `null` or `[]`: nobody) |
| `min_app_version` *(string)* | The oldest app version that gets the feature, as dotted numbers (`3.2.0`; `3.2` means `3.2.0`). Older builds never get it, including listed users and admins. Optional (missing, `null` or blank: any version) |
| `description` *(string)* | What the flag controls, for admins. Not read by the app |
| `created_at`, `created_by`, `updated_at`, `updated_by` | Bookkeeping; not read by the app |

A document is skipped (and reported) when `enabled` is missing or not a boolean, `rollout_percentage` is outside 0 to 100, `min_app_version` is present but not a version (`latest`, `v3.2`, `3.`, a number), or `blocked_user_ids` is present but not a list. A skipped or missing document means the feature has its **default** (below). These are the cases where guessing could give the feature to more users than intended, so the app falls back instead (fail closed).

**Versions** (`parseVersion` / `meetsMinimumVersion` in `lib/domain/feature_flags/policies.dart`): surrounding spaces are trimmed and anything from the first `+` (build number) or `-` (pre-release suffix) is dropped, so `3.2.0+45` and `3.2.0-beta` are both `3.2.0`. The rest must be numbers separated by dots. Parts compare as numbers (`3.10.0` is newer than `3.9.9`) and missing parts are 0 (`3.1` equals `3.1.0`). The app's own version is `AppInfo.version` (`--dart-define=APP_VERSION`); if it can't be parsed while a flag has a minimum, the feature is off.

```json
{
  "enabled": true,
  "rollout_percentage": 10,
  "user_ids": ["Yf5knOfwuUW3db4S9v2y9iG1xUj1"],
  "admins": true,
  "description": "Community devotionals: home carousel, Community tab section, devotional screen",
  "updated_at": "<30 November 2026 10:00:00 UTC-5>",
  "updated_by": "<admin uid>"
}
```

### Who gets a feature

`isFeatureEnabled` in `lib/domain/feature_flags/policies.dart`. The first step that matches wins:

1. A build-time override for the feature (`FEATURE_OVERRIDES`, below; never in prod builds): that value.
2. No usable document (missing, skipped, or not loaded yet): the feature's default (`Feature.defaultEnabled`).
3. Signed out: off.
4. `enabled` is `false` (the off switch): off.
5. The app version is below `min_app_version` (or can't be parsed while a minimum is set): off.
6. The user's uid is in `blocked_user_ids`: off.
7. `admins` is `true` and the user is an admin: on.
8. The user's uid is in `user_ids`: on.
9. The user's **bucket** is below `rollout_percentage`: on. Otherwise off.

So the off switch beats everything stored in the document, and the version and the blocklist beat every audience. A document without `blocked_user_ids` and `min_app_version` evaluates exactly as before those fields existed.

The bucket is a stable number from 0 to 99 per flag and user: FNV-1a (32-bit) over the UTF-8 bytes of `"<key>:<uid>"`, modulo 100 (`rolloutBucket`). So:
- the same user always gets the same answer for a flag, on every device;
- raising the percentage only adds users (10% → 25% keeps the first 10%);
- each flag samples different users (the key is part of the hash).

The admin portal must use the same function to show who is in a rollout; test vectors are in `test/domain/feature_flags_test.dart`.

### Examples

| Goal | Document |
|---|---|
| Testers only | `{ "enabled": true, "user_ids": ["<tester uid>", "<tester uid>"] }` |
| Admins only | `{ "enabled": true, "admins": true }` (percentage missing = 0) |
| Everyone except X | `{ "enabled": true, "rollout_percentage": 100, "blocked_user_ids": ["<X's uid>"] }` |
| 3.2.0 and later only | `{ "enabled": true, "rollout_percentage": 100, "min_app_version": "3.2.0" }` (users on 3.1.x don't get it, admins included) |
| 25% of users on 3.2.0 and later, plus admins | `{ "enabled": true, "admins": true, "rollout_percentage": 25, "min_app_version": "3.2.0" }` |
| Off for everyone (kill switch) | `{ "enabled": false, ... }` (the audiences are kept for when it's turned back on) |

**Old builds and `min_app_version`.** Only builds that contain the feature-flag code read these documents, and all of them understand `blocked_user_ids` and `min_app_version`, because both fields shipped together with the flags. A build without the flag code never shows a gated feature it doesn't contain.

### Build-time overrides (development and QA)

`--dart-define=FEATURE_OVERRIDES=devotionals=on` forces a feature on or off on that build, whatever the documents say (step 1 above). The value is comma-separated `<key>=<on|off|true|false|1|0>`, case-insensitive; an unknown key or a malformed entry is ignored on its own (`parseFeatureOverrides` in `lib/domain/feature_flags/overrides.dart`). The **prod flavour ignores overrides** (`featureOverridesFor` in `lib/app/injection.dart`), so a stray define can't change what production users see.

### Known flags

Declared in `lib/domain/feature_flags/features.dart` (`Feature`). The key is a contract between the app, this collection and the admin portal: never rename one.

| Key | Gates | Default (no document) |
|---|---|---|
| `devotionals` | Community devotionals: the home "Community devotionals" carousel, the Community tab's Devotionals section (the switcher shows three sections without it, and `?section=devotionals` shows the groups) and the devotional screen (`/community/devotionals/<id>`, which says devotionals are not available yet). Nothing is read from `devotionals` for users without it. | off |

**Defaults.** An unreleased feature defaults to off, so it stays hidden until a document turns it on (and if flags can't be read). A feature that is already released and gated only as a kill switch should default to on, so a missing document or a read failure never takes it away.

**Releasing `devotionals` to everyone today** means creating `feature_flags/devotionals` with `enabled: true, rollout_percentage: 100`. Without that document, devotionals are hidden from every user once this version ships.

### Backend changes needed (wpa-be-firebase)

- **Security rules:** signed-in users can `get` and `list` `feature_flags/{key}`; nobody writes from clients (the admin portal uses the Admin SDK, which bypasses rules):

  ```
  match /feature_flags/{key} {
    allow read: if request.auth != null;
    allow write: if false;
  }
  ```

  Without the rule, the listener fails with `permission-denied` (reported, not shown) and every feature keeps its default.
- **No index** is needed (the app reads the whole collection).
- `user_ids` are readable by every signed-in user. They are opaque uids, but don't put anything else private in a flag document.
