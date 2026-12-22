## Field: `users/{uid}.preferred_bible_id`

*(string, optional)* Bible API id of the version the user chose in the scripture reader or from a saved verse on the profile screen (e.g. `d6e14a625393b4da-01`). All scripture, including saved verses and featured content, is shown in this version. When it is missing, each series is read in its own `scripture_bible_id` (saved verses in the `scripture_bible_id` of the series they were saved from), and featured content (and verses saved from it) in the `scripture_bible_id` of the series running now, else the New International Version (`78a9f6124f344018-01`). A stored version the Bible proxy no longer allows (not in `GET /v1/bibles`) is ignored, as if missing, but left in place, so it applies again if the version is allowed again. Written with `update()`; choosing "Series version" deletes the field (`FieldValue.delete()`).

## Sub-collection: `users/{uid}/saved_verses`

The user's saved verses: **one document per save, with an optional note**. Adding, editing or deleting a note only changes `note` on that document; only removing the saved verse deletes it.

A saved verse **belongs to where it was saved from**: a series day (`series_id` + `content_id`) or [featured content](featured_content.md) (`featured_content_id`: a featured verse or pastor's encouragement). The note is written in that context, the reader only shows it there, and "Open reading" goes back there. The same verse saved on another day, or from a featured verse, is a separate saved verse. A saved verse is **not tied to a Bible version**: `verse_ids` are version-independent Bible API verse ids, so it is highlighted (with its note) in whatever version the user reads in, and its text is shown in the user's `preferred_bible_id`.

The verses' **text is not stored** (Bible API content may not be copied into our database). It is read from the Bible API when shown: in the reader from the loaded passages, and on the profile screen from `verse_ids` in the user's version when a saved verse is opened.

|Field | Description|
|----|----|
|`verse_ids` *(array of strings)* | The verses, in reading order, e.g. `["JHN.3.16", "JHN.3.17"]`. Required (a document without verses is skipped) |
|`note` *(string or null)* | The user's note; `null` when there is none. Always written. A blank string reads as no note |
|`reference` *(string)* | Human readable reference when saved, e.g. `John 3:16-17` |
|`featured_content_id` *(string)* | The `featured_content` item (verse or pastor's encouragement) the verses were saved from. Set only on saved verses of featured content, which have no `series_id`, `content_id`, `series_title` or `day` |
|`series_id` *(string)* | The `bible_series` the verses were saved from. Required unless `featured_content_id` is set |
|`content_id` *(string)* | The `series_content` (series day) the verses were saved from. Required unless `featured_content_id` is set; content ids are unique across series |
|`series_title` *(string)* | Title of the series when saved, e.g. `Hope in Hard Times` (`''` if the series couldn't be loaded). Shown on the profile screen |
|`day` *(number, optional)* | 1-based day of the series: the position in `series_content_snippet` of the day that has `content_id`. Left out if unknown. Shown as `Day 3` |
|`created_at` *(timestamp)* | Server timestamp |
|`updated_at` *(timestamp)* | Server timestamp; updated when the note changes |

Older documents may also have `bible_id` and `version_abbreviation` (the version they were saved in); the app no longer writes or reads them.

Example:

```json
{
  "verse_ids": ["PSA.23.1"],
  "note": null,
  "reference": "Psalms 23:1",
  "series_id": "abc123",
  "content_id": "day3-read",
  "series_title": "Hope in Hard Times",
  "day": 3,
  "created_at": "<timestamp>",
  "updated_at": "<timestamp>"
}
```

### How the app uses it

- **Reader:** one query per content screen, `where('content_id', isEqualTo: contentId)`, started with the passages. That day's saved verses are highlighted in whatever version is being read; those with a note show a note icon. Featured content (each home card and the featured content screen) queries `where('featured_content_id', isEqualTo: id)` instead and works the same way; a home card's **Save** saves its whole passage (or, when it is all saved, deletes the saved verses that overlap it, confirming first when one has a note).
  - *Save* creates a document with `note: null`. *Unsave* deletes the documents that include any selected verse (after confirming when one has a note).
  - *Note* on a selection sets `note` on the smallest saved verse **of this day** that contains every selected verse; if there is none, it creates a document for the selection with the note.
  - Deleting a note sets `note` to `null`.
- **Profile → My Notes & Saved Verses:** `orderBy('created_at', descending: true)`, paged.
- **Open reading** on the profile screen goes to `/engage/series/<series_id>/content/<content_id>`, or `/engage/featured/<featured_content_id>` for featured content. Saved verses of featured content are labelled `Featured on home` instead of `<series title> · Day N`.
- All these queries use Firestore's automatic single-field indexes (no composite index needed).

### Security rules (wpa-be-firebase)

The signed-in user must be able to read and write their own `users/{uid}/saved_verses/**`, and update `preferred_bible_id` on their own `users/{uid}` document.
