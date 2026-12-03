## Collection: `bug_reports`

Problems reported from the app (Profile → **Report a Problem**, `/profile/report-problem`). The app only **creates** them; admins read and work through them (e.g. in the console or the admin site). Each report says what the user wrote plus everything the app could tell about itself and the device at the time (see `docs/ui/FEATURES.md` §15).

### Fields

| Field | Description |
|---|---|
| `user_id` *(string)* | `users/{uid}` of the sender (the signed-in user) |
| `user_snippet` *(map)* | The standard `{first_name, last_name, thumbnail}` ([user_snippets.md](user_snippets.md)), kept up to date by the backend. The email isn't copied: admins read it from `users/{uid}` |
| `category` *(string)* | `not_working`, `looks_wrong`, `crash` or `other` |
| `description` *(string)* | What happened, in the user's words. Trimmed, 1–2000 characters |
| `summary` *(string)* | One line: app version, device and OS, e.g. `Version 3.0.1 (12) · iPhone 16 Pro · iOS 18.1`. May be `''` |
| `status` *(string)* | `new` when sent. Admins change it in the admin console to `in_progress`, `resolved` or `wont_fix`; the app never reads it |
| `created_at` *(timestamp)* | Server time it was saved |
| `app` *(map)* | `version` (`APP_VERSION`), `build_number`, `package_version`, `package_name`, `installer_store` (e.g. `com.android.vending`, `com.apple.testflight`, or null), `installed_at` / `updated_at` *(timestamps)*, `environment` (`dev` / `localDev` / `prod`), `build_mode` (`release` / `profile` / `debug`), `flutter_version`, `dart_version`, `firebase_project` |
| `device` *(map)* | `platform` (`ios` / `android`), `os`, `os_version`, `os_version_detail`, `model`, `is_physical_device`, `ram_mb`, `ram_available_mb`, `disk_free_mb`, `disk_total_mb`, `processors`, `app_memory_mb`, `app_peak_memory_mb`. iOS also: `model_id` (e.g. `iPhone17,1`), `is_ios_app_on_mac`. Android also: `manufacturer`, `brand`, `device`, `product`, `hardware`, `sdk`, `security_patch`, `build`, `abis`, `is_low_ram_device` |
| `display` *(map)* | `width`, `height` (logical pixels), `pixel_ratio`, `orientation`, `refresh_rate`, `brightness` (`light` / `dark`) |
| `accessibility` *(map)* | `text_scale`, `screen_reader`, `bold_text`, `high_contrast`, `reduce_motion`, `invert_colors`, `on_off_switch_labels` |
| `locale` *(map)* | `locale` (e.g. `en-US`), `locales`, `time_zone`, `utc_offset` (e.g. `-05:00`), `uses_24_hour_clock`, `device_time` (the device's local time as ISO 8601 with offset; compare with `created_at` for a wrong clock) |
| `notifications` *(map)* | `permission` (`authorized`, `denied`, `notDetermined`, `provisional`), `push_token` (matches `users/{uid}/devices/{token}`; null when there is none). iOS also: `alert`, `badge`, `sound`, `lock_screen`, `notification_center` (`enabled` / `disabled` / `notSupported`) |
| `account` *(map)* | `user_id`, `is_admin`, `is_verified`, `email_verified`, `account_created`, `last_sign_in` *(timestamps)*, `sign_in_providers` |
| `session` *(map)* | `app_started_at` *(timestamp)*, `minutes_since_start`, `recent_screens` (up to 20 `{location, at}`, newest first, e.g. `/engage/series/s1/content/c1`), `recent_errors` (up to 10 `{type, message, stack, at}`, newest first; `stack` is the top 12 frames) |
| `history`, `admin_notes`, `updated_at`, `updated_by` | Written by the admin console (wpa-be-admin **Bug Reports** page): status changes `[{at, by, by_email, from, to}]` and notes for other admins `[{id, text, at, by, by_email}]`. The app never writes or reads them |

Any detail the app could not read is missing, and its section has a `<name>_error` string instead (e.g. `device.device_info_error`, `notifications.push_token_error`). A section that failed entirely is `{error: "…"}`. If collecting failed outright, the report has no diagnostics maps at all.

```json
{
  "user_id": "Yf5knOfwuUW3db4S9v2y9iG1xUj1",
  "user_snippet": {"first_name": "Ada", "last_name": "Lovelace", "thumbnail": null},
  "category": "not_working",
  "description": "The audio stops when I lock my phone.",
  "summary": "Version 3.0.1 (12) · Google Pixel 8 · Android 15",
  "status": "new",
  "created_at": "<30 November 2026 09:15:02 UTC-5>",
  "app": {"version": "3.0.1", "build_number": "12", "environment": "prod", "build_mode": "release", "installer_store": "com.android.vending", "…": "…"},
  "device": {"platform": "android", "manufacturer": "Google", "model": "Pixel 8", "os": "Android", "os_version": "15", "sdk": 35, "…": "…"},
  "display": {"width": 412, "height": 915, "pixel_ratio": 2.625, "orientation": "portrait", "refresh_rate": 120, "brightness": "light"},
  "accessibility": {"text_scale": 1.0, "screen_reader": false, "…": "…"},
  "locale": {"locale": "en-US", "time_zone": "EST", "utc_offset": "-05:00", "device_time": "2026-11-30T09:15:00.000-05:00", "…": "…"},
  "notifications": {"permission": "authorized", "push_token": "fK3x9w:APA91b…"},
  "account": {"user_id": "Yf5knOfwuUW3db4S9v2y9iG1xUj1", "is_admin": false, "email_verified": true, "…": "…"},
  "session": {
    "app_started_at": "<30 November 2026 09:00:12 UTC-5>",
    "minutes_since_start": 14,
    "recent_screens": [{"location": "/profile/report-problem", "at": "<…>"}, {"location": "/engage/series/s1/content/c1", "at": "<…>"}],
    "recent_errors": [{"type": "FirebaseException", "message": "[cloud_firestore/unavailable] …", "stack": "#0 …", "at": "<…>"}]
  }
}
```

### How the app writes it (`BugReportRepository`)

One `bug_reports.doc().set(...)` per report, by the signed-in user. Offline, Firestore keeps the write and sends it when back online; the app tells the user so after waiting 15 s.

### Backend (wpa-be-firebase, wpa-be-admin)

- **Security rules** (`firestore/firestore.rules` in wpa-be-firebase): signed-in users, including unverified ones, can `create` `bug_reports/{id}` when `user_id` is their own uid, `user_snippet` matches their profile, `status` is `new`, `category` is one of the four values, `description` is a string of 1 to 2000 characters, `created_at` is the server time, and there are no top-level fields beyond the ones the app writes. Users can't read, update or delete reports, or write anything under them; admins read and update. Until the rules are deployed (`firebase deploy --only firestore:rules`), sending fails with "You do not have permission to execute this operation".
- **Triage:** the admin console's **Bug Reports** page (`/bug-reports` in wpa-be-admin) lists reports newest first by status, shows the diagnostics, and lets admins change the status, add notes, email the reporter, copy a GitHub issue or delete a report. It works through the service account, so it doesn't depend on the admin rules above.
- **Optional:** a function on create that notifies the team (email or chat).
