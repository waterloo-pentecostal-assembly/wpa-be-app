## Collection: `devotionals`

Reflections written by people in the church, approved for everyone to read. The app only **reads** them for now: they are written by admins (e.g. in the console or the admin site). Submitting a devotional for review from the app is planned but not built; the `is_approved` flag is there for it.

Devotionals are **gated** by the `devotionals` feature flag ([`feature_flags.md`](feature_flags.md)): users without it see none of the places below, and the app reads nothing from this collection for them.

The app shows them in the Community tab's **Devotionals** section (newest first, 10 at a time), as the newest three under "Community devotionals" on the home screen, and one at a time on the devotional screen (`/community/devotionals/<id>`).

### Fields

| Field | Description |
|---|---|
| `title` *(string)* | e.g. `Meeting God in the quiet`. Required (non-blank) |
| `body` *(string)* | The reflection. Paragraphs are separated by a blank line (`\n\n`). Required (non-blank) |
| `reference` *(string)* | The Scripture it reflects on, as shown, e.g. `Psalm 46:10`. Optional (missing or blank: no reference) |
| `author_uid` *(string)* | `users/{uid}` of the writer. Optional. The app reads that user's `first_name`, `last_name` and `thumbnail` for the byline; when there is no `author_uid`, or the user document is missing, malformed or not readable, the card just says "Community devotional" |
| `is_approved` *(bool)* | Only `true` devotionals are shown. Required |
| `published_at` *(timestamp)* | When it appears; the list is ordered by it, newest first. A future time schedules it. Required |
| `created_at`, `created_by`, `updated_at`, `updated_by` | Bookkeeping; not read by the app |

Documents missing a required field are skipped (and reported); opening one shows "This devotional is no longer available".

```json
{
  "title": "Meeting God in the quiet",
  "body": "In a world that is always loud, the invitation of Psalm 46 is to stop striving.\n\nStillness is not doing nothing…",
  "reference": "Psalm 46:10",
  "author_uid": "Yf5knOfwuUW3db4S9v2y9iG1xUj1",
  "is_approved": true,
  "published_at": "<20 November 2026 06:00:00 UTC-5>",
  "created_at": "<18 November 2026 14:12:00 UTC-5>"
}
```

### How the app reads it (`DevotionalsRepository`)

- **The list** (Community tab and home, on load, pull to refresh and scrolling near the end):

  ```
  devotionals
    .where('is_approved', isEqualTo: true)
    .where('published_at', isLessThanOrEqualTo: now)
    .orderBy('published_at', descending: true)
    .startAfterDocument(<last of the previous page>)   // next pages
    .limit(10)                                          // 3 on home
  ```

- **One devotional** (the devotional screen): a document get. Missing, not approved, malformed or not readable → "This devotional is no longer available".
- **The writer:** a get of `users/{author_uid}`, once per app session (shared with pastors' encouragements; a failed read is tried again next time).

### Backend changes needed (wpa-be-firebase)

- **Composite index** on `devotionals`: `is_approved` ascending, `published_at` descending. Without it the Community section shows an error, the home card is left out, and the device logs show a missing-index error with a link that creates it.
- **Security rules:**
  - signed-in users can `get` and `list` `devotionals/{id}` when `resource.data.is_approved == true` (the list query filters on it, so the rule holds for queries); only admins write.
  - signed-in users can `get` the `users/{uid}` document of a writer (as for pastors' encouragements; people search already lists verified users).
- When submissions are added: users create their own with `is_approved: false` (and can read their own pending ones); admins approve.
