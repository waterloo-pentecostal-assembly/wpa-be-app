## Collection: `featured_content`

Content featured on the home screen for a period, written by admins. Each document has a `type`; the app reads **`verse`** (featured verses) and **`pastors_encouragement`** (pastor's encouragements). Documents of other types are ignored.

Several items can be featured at once. The home screen shows them in the "A moment to pause" section: one card, or a carousel when there are several (most recently started first). Tapping a card opens the featured content screen (`/engage/featured/<id>`), which shows the passage in the Bible reader with the full note or message.

### Fields of every type

| Field | Description |
|---|---|
| `type` *(string)* | `verse` or `pastors_encouragement`. Required |
| `passage_id` *(string)* | Bible API passage id, e.g. `MAT.11.28` or `COL.1.3-COL.1.8`. Required (a document without it is skipped) |
| `reference` *(string)* | Human readable reference, e.g. `Matthew 11:28`. Required |
| `start_date` *(timestamp)* | First moment it is featured. Required |
| `end_date` *(timestamp)* | Last moment it is featured (e.g. `23:59:59` of the last day). **Required**: content without it is never featured |
| `created_at`, `created_by`, `updated_at`, `updated_by` | Admin bookkeeping; not read by the app |

The passage text is **not stored**: the app reads it from the Bible API proxy, in the user's `preferred_bible_id`, else in the `scripture_bible_id` of the series running now, else in the New International Version (`78a9f6124f344018-01`, `kFallbackBibleId`). Until December 2026 the fallback was the King James Version, which the Bible proxy no longer serves.

### Featured verse (`type: 'verse'`)

A Bible passage with a note about it. Home card: the verse text, a two-line snippet of the note, the reference and Save. Screen: the passage in the reader, then the full note (under `Note`).

| Field | Description |
|---|---|
| `note` *(string)* | A note about the passage. Optional (missing or blank: no note) |

```json
{
  "type": "verse",
  "passage_id": "COL.1.3-COL.1.8",
  "reference": "Colossians 1:3-8",
  "note": "Colossians 1:3–8 forms the traditional thanksgiving section of …",
  "start_date": "<23 November 2026 00:00:00 UTC-5>",
  "end_date": "<30 November 2026 23:59:59 UTC-5>"
}
```

### Pastor's encouragement (`type: 'pastors_encouragement'`)

A message from a pastor about a Bible passage. Home card: the pastor's photo and name, the title, a three-line snippet of the message, the reference and Save. Screen: the pastor, the full message, then the passage in the reader.

| Field | Description |
|---|---|
| `title` *(string)* | e.g. `Rest`. Required (non-blank) |
| `body` *(string)* | The message. Required (non-blank) |
| `author_uid` *(string)* | `users/{uid}` of the pastor. Optional. The app reads that user's `first_name`, `last_name` and `thumbnail` for the byline; when there is no `author_uid`, or the user document is missing, malformed or not readable, the byline is left out (the item still shows) |

```json
{
  "type": "pastors_encouragement",
  "passage_id": "MAT.11.28",
  "reference": "Matthew 11:28",
  "title": "Rest",
  "body": "You do not have to carry every weight on your own today. Eve…",
  "author_uid": "Yf5knOfwuUW3db4S9v2y9iG1xUj1",
  "start_date": "<23 November 2026 00:00:00 UTC-5>",
  "end_date": "<1 December 2026 23:59:59 UTC-5>"
}
```

### How the app reads it (`FeaturedContentRepository`)

- **Everything featured now** (home screen, on every load and pull to refresh):

  ```
  featured_content
    .where('type', whereIn: ['verse', 'pastors_encouragement'])
    .where('start_date', isLessThanOrEqualTo: now)
    .where('end_date', isGreaterThanOrEqualTo: now)
    .orderBy('start_date', descending: true)
    .limit(10)
  ```

  Malformed documents are skipped. With none, the home section is hidden.
- **One item by id** (the featured content screen, also for items no longer featured, e.g. opened from a saved verse): a document get. A missing document or an unknown `type` shows `This is no longer available`.
- **The pastor** of an encouragement: a get of `users/{author_uid}`, once per app session (a failed read is tried again next time).

Saving verses of a featured item writes a saved verse with `featured_content_id` (see [`saved_verses.md`](saved_verses.md)).

### Backend changes needed (wpa-be-firebase)

- **Composite index** on `featured_content`: `type` ascending, `start_date` descending, `end_date` ascending. Unchanged from when only verses were read (the `whereIn` on `type` uses the same index). Without it the home section stays hidden and the device logs show a missing-index error with a link that creates it.
- **Security rules:**
  - signed-in users can read `featured_content/{id}` (`get` and `list`); only admins write.
  - signed-in users can `get` the `users/{uid}` document of an encouragement's author (people search already lists verified users, so this holds if pastors are verified).
