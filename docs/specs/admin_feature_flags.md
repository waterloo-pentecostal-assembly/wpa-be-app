# Spec: Feature flags page in the admin portal

**Repo to change:** [wpa-be-admin](https://github.com/waterloo-pentecostal-assembly/wpa-be-admin) (Express API + React/Vite UI).
**Context repo (read-only):** wpa-be-app (this repo). The app side is already built. Read [`docs/firestore/feature_flags.md`](../firestore/feature_flags.md) first; it is the contract this page writes to.

## 1. Goal

Admins can release app features to everyone or to some users, and switch them off, without an app release. The app reads one Firestore document per feature in `feature_flags/{key}` and listens live, so a save here reaches open apps within seconds.

The page must let an admin:
1. see every flag and who it is currently on for;
2. create a flag for a key the app knows (today: `devotionals`);
3. change the master switch, the audiences (admins, named users, a percentage), the restrictions (blocked users, a minimum app version) and the description;
4. turn a flag off for everyone in one click (kill switch), with a confirmation;
5. check whether a given user (on a given app version) gets a flag, and why;
6. delete a flag document, with a warning that the app falls back to the feature's default.

Out of scope: targeting by platform or user attributes other than admin; scheduling; flag history beyond `updated_at` / `updated_by`; changing the app.

## 2. Data contract (must match the app exactly)

Collection `feature_flags`; document id = the flag **key**.

| Field | Type | Written by this page | Notes |
|---|---|---|---|
| `enabled` | bool | always | Master switch. **Required**: the app skips a document without a boolean `enabled` |
| `rollout_percentage` | integer 0 to 100 | always | `100` = everyone. Write an integer; the app skips values outside 0 to 100 |
| `user_ids` | array of string | always (may be `[]`) | `users/{uid}` ids. De-duplicate, trim, drop empty values |
| `admins` | bool | always | Every user with `users/{uid}.is_admin == true` |
| `blocked_user_ids` | array of string | always (may be `[]`) | Users who never get the feature. Same rules as `user_ids`. A uid can't be in both lists |
| `min_app_version` | string | only when set | Oldest app version that gets the feature, e.g. `3.2.0`. Trimmed; must pass `parseVersion` (2.4). Clearing it in the editor removes the field. The app skips a document with an invalid value |
| `description` | string | always (may be `''`) | Shown to admins only. Max 500 chars |
| `created_at`, `created_by` | server timestamp, admin uid | on create; kept on update | |
| `updated_at`, `updated_by` | server timestamp, admin uid | every write | |

Do not add other fields the app might misread; extra fields are ignored by the app but keep the document minimal.

**Key format:** `^[a-z][a-z0-9_]{1,49}$` (snake_case, 2 to 50 chars). The key is immutable after creation (it is the document id and a contract with app code). A rename is a delete plus a create.

### 2.1 Evaluation (show the same answer the app computes)

From `isFeatureEnabled` in the app's `lib/domain/feature_flags/policies.dart`. First match wins:

```
1. build-time override (dev/QA builds only)  -> that value   (invisible to the portal)
2. no usable document                        -> the feature's default (see 2.3)
3. signed out                                -> off
4. !enabled                                  -> off
5. min_app_version set and
   !meetsMinimumVersion(appVersion, min)     -> off          (also when appVersion can't be parsed)
6. blocked_user_ids has uid                  -> off
7. admins && user.is_admin                   -> on
8. user_ids has uid                          -> on
9. bucket(key, uid) < rollout_percentage     -> on, otherwise off
```

"No usable document" includes a document the app skips: `enabled` not a boolean, `rollout_percentage` outside 0 to 100, `min_app_version` present but not a version (or not a string), `blocked_user_ids` present but not a list. Blank or `null` `min_app_version` and missing/`null` `blocked_user_ids` mean none.

### 2.2 Bucket function (must be byte-for-byte identical)

FNV-1a, 32-bit, over the UTF-8 bytes of `` `${key}:${uid}` ``, modulo 100. Put it in `src/services/featureFlags.js` (server) and import or copy it into the UI if the UI needs it (prefer computing on the server, section 3):

```js
export function rolloutBucket(key, uid) {
  let hash = 0x811c9dc5;
  for (const byte of new TextEncoder().encode(`${key}:${uid}`)) {
    hash ^= byte;
    hash = Math.imul(hash, 0x01000193) >>> 0;
  }
  return hash % 100;
}
```

**Required test vectors** (the same vectors are asserted in the app's `test/domain/feature_flags_test.dart`; this snippet was run against them):

| key | uid | bucket |
|---|---|---|
| `devotionals` | `Yf5knOfwuUW3db4S9v2y9iG1xUj1` | 41 |
| `devotionals` | `user-1` | 42 |
| `devotionals` | `user-2` | 23 |
| `devotionals` | `u3` | 91 |
| `prayer_wall` | `user-1` | 70 |
| `devotionals` | *(empty string)* | 47 |
| `dévotionals` | `ü-1` | 99 |

### 2.3 Known flags

The app only reacts to keys it declares in code (`Feature` enum in `lib/domain/feature_flags/features.dart`). Mirror that list in the portal as a constant `KNOWN_FLAGS` in `src/services/featureFlags.js`:

```js
export const KNOWN_FLAGS = [
  {
    key: 'devotionals',
    label: 'Community devotionals',
    description: 'Home "Community devotionals" carousel, the Community tab\'s Devotionals section and the devotional screen.',
    defaultEnabled: false,
  },
];
```

- The UI offers these keys in the "New flag" form (a select), plus an "Other key" option for keys the app may add later (validated by the key regex, with a warning: "The app ignores keys it doesn't know. Make sure an app version that reads this key is released.").
- Documents found in Firestore whose key is not in `KNOWN_FLAGS` are still listed, labelled "Unknown to this portal".
- Known keys with no document are listed as "Not configured — app default: off/on" with a **Configure** button.

### 2.4 Versions (must match the app)

The JS mirror of the app's `parseVersion` and `meetsMinimumVersion` (in the admin portal: `ui/src/featureFlags/flagRules.js`, shared by the server and the page):

```js
// Trim; drop everything from the first "+" (build) or "-" (pre-release);
// every remaining dot-separated part must be ASCII digits. BigInt so long
// parts compare exactly; parts above 2^63-1 are rejected (the app's
// int.tryParse returns null for them).
export function parseVersion(version) {
  if (typeof version !== 'string') return null;
  let core = version.trim();
  const cut = core.search(/[+-]/);
  if (cut >= 0) core = core.slice(0, cut);
  if (!core) return null;
  const parts = [];
  for (const part of core.split('.')) {
    if (!/^[0-9]+$/.test(part)) return null;
    const value = BigInt(part);
    if (value > 9223372036854775807n) return null;
    parts.push(value);
  }
  return parts;
}

// Missing parts are 0; fails closed (empty or unparseable -> false).
export function meetsMinimumVersion(appVersion, minimumVersion) {
  if (minimumVersion == null) return true;
  const app = parseVersion(appVersion), min = parseVersion(minimumVersion);
  if (!app || !min) return false;
  for (let i = 0; i < Math.max(app.length, min.length); i++) {
    const a = app[i] ?? 0n, m = min[i] ?? 0n;
    if (a !== m) return a > m;
  }
  return true;
}
```

Required cases (the same as the app's `test/domain/feature_flags_test.dart`): `3.2.0` meets `3.2.0`; `3.1` meets `3.1.0` and vice versa; `3.1` doesn't meet `3.1.1`; `3.10.0` meets `3.9.9`; `3.2.0+45` and `3.2.0-beta` meet `3.2.0`; `3.1.9+999` doesn't meet `3.2.0`; `''` and `dev` don't meet `3.0.0`; anything meets no minimum. `parseVersion` rejects `''`, `3.`, `.3`, `3..1`, `v3.1`, `3.x`, `3,1`, `-beta`.

## 3. API (server)

Follow the featured-content pair exactly: `src/routes/featuredRoutes.js` + `src/services/featuredContent.js`.

### 3.1 Service: `src/services/featureFlags.js`

```js
export const FEATURE_FLAGS_COLLECTION = 'feature_flags';
export class FeatureFlagError extends Error { constructor(message, status = 400, details = null) { … } }
export class FeatureFlagsService {
  constructor(firestore, { serverTimestamp }) { … }
  async list()                         // -> { flags: Flag[], users: UserRef[] }
  async create(input, actor)           // -> Flag   (409 if the doc exists)
  async update(key, input, actor)      // -> Flag   (404 if missing; keeps created_*)
  async setEnabled(key, enabled, actor)// -> Flag   (404 if missing) — kill switch / quick toggle
  async remove(key)                    // 404 if missing
  async check(key, uid)                // -> CheckResult
}
```

- **Firestore** is injected (`admin.firestore()`), with `serverTimestamp` injected like `FeaturedContentService` so tests can pass `() => 'SERVER_TIME'`.
- **Validation** (hand-written, like `featuredContent.js`; throw `FeatureFlagError(message, 400)`):
  - `key`: string matching the regex (create only; on update the key comes from the path).
  - `enabled`, `admins`: booleans (required).
  - `rollout_percentage`: integer, `0 <= n <= 100` (reject `12.5`, strings, `NaN`).
  - `user_ids`: array of non-empty strings, max 500 entries after de-duplication; each must be a `users/{uid}` that exists (reject with 400 and `{ missing: [uids] }` in details). Read them with parallel `doc().get()` (`test/helpers/memoryFirestore.js` has no `getAll`).
  - `blocked_user_ids` (optional in the request; missing = `[]`): the same rules as `user_ids` (missing users in the same `missing` list). A uid in both lists is a 400 with `{ conflicting: [uids] }`.
  - `min_app_version` (optional; missing, `null` or blank = none): a string of at most 50 characters that passes `parseVersion` (2.4); otherwise 400. Stored trimmed, and only when set.
  - `description`: string, trimmed, max 500.
- **Writes** are whole-document `set` (create) or `set` with `created_at` / `created_by` copied from the existing document (update), like `FeaturedContentService.update`. `setEnabled` uses `update({ enabled, updated_at, updated_by })`.
- **`Flag` (API shape):**
  ```json
  {
    "key": "devotionals",
    "known": true,
    "label": "Community devotionals",
    "defaultEnabled": false,
    "configured": true,
    "enabled": true,
    "rolloutPercentage": 10,
    "userIds": ["Yf5k…"],
    "admins": true,
    "blockedUserIds": [],
    "minAppVersion": "3.2.0",
    "description": "…",
    "updatedAt": 1764514800000,
    "updatedBy": { "uid": "…", "name": "Ada Lovelace" },
    "summary": "Admins, 1 user and 10% of users"
  }
  ```
  `list()` returns every document **plus** a `configured: false` entry for each known key without a document (with `enabled: false`, empty audiences). Sort: known flags in `KNOWN_FLAGS` order, then unknown keys alphabetically. Timestamps as millis, like the featured route.
- **`users`** in `list()`: `{ uid, name, email, photoUrl, isAdmin }` for every uid referenced by any flag's `user_ids`, `blocked_user_ids` and `updated_by`, read from `users/{uid}` (`first_name` + `last_name`, `email`, `is_admin`). Missing users are returned as `{ uid, missing: true }` so the UI can flag stale ids. Reuse `userAdminService` helpers for names/photos if convenient; don't load the whole directory for this.
- **`summary`** (string, server-computed so UI and tests agree):
  - not configured → `"Not configured (app default: off)"`
  - `!enabled` → `"Off for everyone"`
  - `rollout_percentage == 100` → `"Everyone"`, otherwise join the non-empty parts with `", "` and a final `" and "`: `"Admins"`, `"N user(s)"`, `"P% of users"`; if none → `"On, but nobody is targeted"` (and stop).
  - then append `" except N blocked user(s)"` when users are blocked, and `", on app X or later"` when `min_app_version` is set: `"Everyone except 1 blocked user, on app 3.2.0 or later"`.
- **`check(key, uid, appVersion)`** → `{ uid, name, enabled: bool, reason, bucket, rolloutPercentage, appVersion, minAppVersion }`. Evaluate in exactly the order of section 2.1 (steps 2 and 4 to 9; the portal can't see overrides, and the checked user is signed in). Every result has a `reason`:
  - `not_configured_default_on` / `_off`: no document;
  - `invalid_default_on` / `_off`: a document the app skips;
  - `flag_disabled`;
  - only when `min_app_version` is set: `below_min_version` (a valid `appVersion` that is older), `invalid_app_version` (an `appVersion` the app can't parse: off, fail closed), `app_version_needed` (no `appVersion` given: `enabled: false`, as an app that can't report a version);
  - `blocked`, `admin`, `listed`, `in_rollout`, `not_in_rollout`.

  `bucket` is `rolloutBucket(key, uid)`. Without a minimum the app version is ignored. 404 if the user doesn't exist.

### 3.2 Router: `src/routes/featureFlagRoutes.js`

Mounted at `/api/feature-flags`. Copy the `handle(handler, { write, status })` wrapper from `featuredRoutes.js` (503 without a service; writes must carry `env` equal to the server's current env, otherwise 409; `actor = req.admin?.uid ?? null`; `FeatureFlagError` → its status with `{ error, ...details }`; else 500).

| Verb and path | Body | Response |
|---|---|---|
| `GET /` | — | `{ env, flags: Flag[], users: UserRef[], knownFlags: KNOWN_FLAGS }` |
| `POST /` | `{ env, key, enabled, rollout_percentage, user_ids, admins, blocked_user_ids?, min_app_version?, description }` | `201` + `Flag` |
| `PUT /:key` | `{ env, enabled, rollout_percentage, user_ids, admins, blocked_user_ids?, min_app_version?, description }` | `Flag` |
| `POST /:key/enabled` | `{ env, enabled }` | `Flag` |
| `DELETE /:key` | `{ env }` | `{ success: true }` |
| `GET /:key/check?uid=&appVersion=` | — | `CheckResult` (`appVersion` optional) |

Document the routes in a JSDoc block at the top of the file like `featuredRoutes.js` does.

### 3.3 Wiring in `server.js`

1. `import { FeatureFlagsService } from './src/services/featureFlags.js'` and the router.
2. In `initializeFirebase`: add `featureFlagsService = null;` with the other resets, and construct it after `featuredContentService`:
   ```js
   featureFlagsService = new FeatureFlagsService(db, {
     serverTimestamp: () => admin.firestore.FieldValue.serverTimestamp(),
   });
   ```
3. Mount next to `/api/featured` (above the JSON 404 for unknown `/api` paths):
   ```js
   // Feature flags: release app features to everyone or some users.
   app.use('/api/feature-flags', requireAdmin, createFeatureFlagRouter(() => ({ service: featureFlagsService, env: currentEnv })));
   ```
   The `/api`-wide `protectApi(requireAdmin)` already applies; keep the explicit `requireAdmin` like the other admin routers. `test/apiAuth.test.js` asserts the guard is mounted before every `/api` route, so make sure it still passes.

## 4. UI

### 4.1 Files

- `ui/src/api/featureFlagsApi.js`: thin wrappers over `authed` (`request` from `seriesBuilderApi.js`), like `featuredApi.js`. Every write includes the page's `env` (from `useEnv()`).
  ```js
  export const listFlags = () => authed(BASE);
  export const createFlag = (flag, env) => authed(BASE, { method: 'POST', json: { ...flag, env } });
  export const updateFlag = (key, flag, env) => authed(`${BASE}/${encodeURIComponent(key)}`, { method: 'PUT', json: { ...flag, env } });
  export const setFlagEnabled = (key, enabled, env) => authed(`${BASE}/${encodeURIComponent(key)}/enabled`, { method: 'POST', json: { enabled, env } });
  export const deleteFlag = (key, env) => authed(`${BASE}/${encodeURIComponent(key)}`, { method: 'DELETE', json: { env } });
  export const checkFlag = (key, uid, appVersion = '') => authed(`${BASE}/${encodeURIComponent(key)}/check?uid=${encodeURIComponent(uid)}${appVersion ? `&appVersion=${encodeURIComponent(appVersion)}` : ''}`);
  ```
- `ui/src/featureFlags/FeatureFlagsPage.jsx`: the page (list + editor).
- `ui/src/featureFlags/FlagEditor.jsx`: create/edit form (dialog or inline card, follow `FeaturedContentPage`'s `ItemForm`).
- `ui/src/featureFlags/FlagUserPicker.jsx`: copy the search part of `ui/src/notifications/UserPicker.jsx` (250 ms debounce, `usersApi.searchUsers({ q })`, first 8 results); drop the device/mode parts. Chosen users render as chips (avatar, name, email, remove ×); stale ids (`missing: true`) render as a red chip "Unknown user `<uid>`" that can be removed.
- `ui/src/App.jsx`: `<Route path="/feature-flags" element={<ProtectedRoute><FeatureFlagsPage /></ProtectedRoute>} />` above the `*` fallback.
- `ui/src/Home.jsx`: add to `TOOLS` `{ to: '/feature-flags', icon: ToggleRight /* lucide-react */, title: 'Feature flags', description: 'Release app features to everyone or to some users, and switch them off.' }`.

Use the existing building blocks: `Header` (`ui/src/components/Header.jsx`), `ConfirmModal` (`title`, `message`, `confirmText`, `isDangerous`, `onCancel`, `onConfirm`), `Avatar` / `Badge` from `ui/src/users/shared.jsx`, `Toasts` from `ui/src/seriesBuilder/ui.jsx`, and the Tailwind component classes in `ui/src/index.css` (`.card`, `.btn-primary`, `.btn-danger`, `.input`, `.label`, `.checkbox`, `.alert-*`).

### 4.2 Page layout

`Header` title "Feature flags", subtitle "Release app features to everyone or to some users. Changes reach open apps within seconds.", icon `ToggleRight`, action **New flag** (opens the editor in create mode).

An info alert at the top: "These flags control the **{env}** app." (the current environment, so admins don't edit prod thinking it's dev).

One `.card` per flag (from `GET /`):
- Title: `label` (or the key for unknown flags), with the key in monospace beside it, and badges: **On** (green) / **Off** (grey) / **Not configured** (amber) / **Unknown to this portal** (grey outline).
- The `summary` line, the description, and "Updated <RelativeTime> by <name>" (`RelativeTime` takes `iso`: pass `new Date(updatedAt).toISOString()`).
- Audience details when configured: "Admins" (yes/no), the percentage as a bar with the number, and the listed users as avatars (first 5 + "+N"); when restrictions are set, also the minimum app version and the blocked users as avatars. Clicking opens the editor.
- Actions:
  - **Edit** (or **Configure** when not configured) → editor.
  - A switch for `enabled`. Turning **off** asks for confirmation (`ConfirmModal`, `isDangerous`): "Turn off <label> for everyone? Users lose it within seconds." Turning **on** asks: "Turn on <label> for: <summary of the audiences>?" Then `POST /:key/enabled`.
  - **Check a user** → small dialog: an **app version** input (optional; labelled required-looking when the flag has a minimum, with a hint that the version is on the app's Profile screen; a "Check again" button when it changes after a check) and a user picker (single), then shows the `check` result: "✓ Ada gets Community devotionals — listed by name" / "✗ … — not in the 10% rollout (bucket 42)". Reason copy:
    - `admin`: "is an admin, and admins are included"
    - `listed`: "is listed by name"
    - `in_rollout`: "is in the {p}% rollout (bucket {b})"
    - `not_in_rollout`: "is not in the {p}% rollout (bucket {b}; needs more than {b}%)"
    - `flag_disabled`: "the flag is off for everyone"
    - `blocked`: "is blocked from this flag"
    - `below_min_version`: "is on app {v}, older than the minimum {min}"
    - `invalid_app_version`: "“{v}” isn’t a version the app understands, and the flag needs {min} or later"
    - `app_version_needed`: "the flag needs app {min} or later; enter the user’s app version to check"
    - `invalid_default_off` / `_on`: "the flag’s document is invalid, so the app ignores it and the default applies (off/on)"
    - `not_configured_default_off` / `_on`: "the flag isn't configured, so the app default applies (off/on)"
  - Overflow → **Delete** (only for configured flags) → `ConfirmModal` (`isDangerous`): "Delete the <key> flag? The app falls back to its default for this feature: **off** for everyone." (or **on**).

### 4.3 Editor

Fields:
1. **Feature** (create only): select of known keys without a document, plus "Other key…" (text input, validated with the key regex live; show the "app ignores unknown keys" warning).
2. **Description** (textarea, 500 max, prefilled from `KNOWN_FLAGS` on create).
3. **On** (checkbox, the master switch). Helper: "When off, nobody gets the feature, whatever the audience below."
4. **Audience** (all combinable; a user who matches any of them gets the feature):
   - Preset buttons that set the fields below: **Nobody yet** (0%, no admins, no users), **Admins only** (admins, 0%), **Everyone** (100%).
   - **Admins** checkbox: "All admins".
   - **Specific users**: `FlagUserPicker`.
   - **Percentage of users**: number input 0 to 100 with a slider; helper: "Each user always lands in the same place for this flag, so raising the percentage only adds users. 100% is everyone."
5. **Restrictions** (a separate group, "These win over the audience: they apply to listed users and admins too"):
   - **Blocked users**: a second `FlagUserPicker`. Helper: "These users never get the feature, even at 100% or if they’re admins." A user in both lists shows an inline error and disables Save.
   - **Minimum app version**: a text input (placeholder "Any version") that accepts only values passing `parseVersion`; show "Use numbers separated by dots, like 3.2.0" otherwise and disable Save. Helper: "App builds older than this never get the feature (e.g. 3.2.0; 3.2 is the same as 3.2.0). Leave blank for every version."
6. A live preview line using the same summary rules as the server: "Who gets it: Admins, 2 users and 10% of users except 1 blocked user, on app 3.2.0 or later."

Validation errors from the API (`400` with `error`, and `missing` uids) show inline. `409` (env changed) shows the server's message and a **Reload** button.

Save → `POST /` or `PUT /:key`, close, toast "Saved. Open apps update within seconds.", reload the list.

Lowering the percentage or removing users/admins removes the feature from those users; when a save would reduce the audience (any of: percentage lowered, admins unticked, users removed, users blocked, minimum app version set or raised, or `enabled` turned off), show a `ConfirmModal` (not dangerous) summarizing "This removes the feature from: …" before saving.

## 5. Tests

`node --test` with `test/helpers/memoryFirestore.js`, like `test/featuredContent.test.js`. Add `test/featureFlags.test.js`:

- `rolloutBucket` matches every vector in section 2.2.
- `create` writes exactly `{ enabled, rollout_percentage, user_ids, admins, description, created_at: 'SERVER_TIME', created_by, updated_at: 'SERVER_TIME', updated_by }` to `feature_flags/<key>` (assert the stored map via `firestore.store`).
- `create` rejects: bad key (`Devotionals`, `a`, `1abc`, `with-dash`), duplicate key (409), non-boolean `enabled`, `rollout_percentage` of `-1`, `101`, `12.5`, `'50'`, unknown user ids (400 with `missing`), description over 500.
- `user_ids` are trimmed and de-duplicated.
- `update` keeps `created_at` / `created_by`, replaces the rest, 404 when missing.
- `setEnabled` only changes `enabled` and `updated_*`.
- `remove` deletes; 404 when missing.
- `list` includes known-but-missing keys as `configured: false`, unknown keys flagged `known: false`, the right order, resolved `users` (and `missing: true` for deleted users), and each `summary` case in section 3.1.
- `blocked_user_ids` and `min_app_version` are written (the version only when set), validated (bad versions, non-list, missing users, listed-and-blocked), and read back by `appView` exactly as the app would; documents with a bad `min_app_version` or non-list `blocked_user_ids` are shown as ignored.
- `parseVersion` / `meetsMinimumVersion` pass every case in section 2.4.
- `check` with a blocklist and a minimum: the version beats listed users and admins, blocked beats listed and admin, the off switch beats both, `app_version_needed` / `invalid_app_version` when the version is missing or unparseable, and the version is ignored without a minimum.
- `check` returns each `reason` in the section 2.1 order: an admin who is also listed → `admin`; listed user at 0% → `listed`; `user-1` at 43% on `devotionals` → `in_rollout` (bucket 42); `user-1` at 42% → `not_in_rollout`; disabled → `flag_disabled`; no document → `not_configured_default_off`.
- Router (mount on a bare express app with `req.admin = { uid: 'uid-admin' }`, like the featured router test): `GET` 200 shape; `POST` 201; write without/with wrong `env` → 409; validation → 400 with `error`; `DELETE` → `{ success: true }`; no service → 503.
- `test/apiAuth.test.js` still passes (guard mounted before `/api/feature-flags`).

Run `npm test`, `npm run lint` and `npm run build` before opening the PR (CI only runs lint).

## 6. README

Add a "Feature flags (web UI)" section next to "Featured Content (web UI)": what the page does, the `feature_flags` fields (link to this repo's `docs/firestore/feature_flags.md` as the source of truth), the API table, and the bucket function with a note that it must match the app.

## 7. Acceptance checklist

- [ ] An admin can create `feature_flags/devotionals` with **Admins only**, see the summary "Admins", and an admin account in the app sees devotionals within seconds while a non-admin doesn't.
- [ ] Adding a tester by name gives them devotionals; **Check a user** says "is listed by name".
- [ ] Setting 100% shows "Everyone"; every user sees devotionals.
- [ ] The switch turns it off for everyone after confirmation; open apps hide devotionals within seconds.
- [ ] The page shows which environment it edits, and a write after switching env elsewhere is refused (409) with a reload prompt.
- [ ] Deleting the document warns that the app default (off) applies.
- [ ] Every value written passes the app's parser: boolean `enabled`, integer `rollout_percentage` in 0 to 100, string array `user_ids`, boolean `admins`, string array `blocked_user_ids`, and `min_app_version` either absent or a valid version.
- [ ] Blocking a user hides the feature from them even at 100%; **Check a user** says "is blocked from this flag".
- [ ] With a minimum of `3.2.0`, **Check a user** on `3.1.0` says "older than the minimum", and an app on an older build doesn't get the feature.
- [ ] `rolloutBucket` vectors pass; `npm test`, `npm run lint`, `npm run build` pass.

## 8. Backend reminder (wpa-be-firebase, not this repo)

The app needs this Firestore rule, or every feature stays at its default:

```
match /feature_flags/{key} {
  allow read: if request.auth != null;
  allow write: if false; // admin portal writes with the Admin SDK
}
```
