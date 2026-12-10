## User snippets (`user_snippet`)

Lists show who wrote each item (a name and an avatar) without reading `users/{uid}` once per row. To make that possible, the documents a user owns carry a copy of their display fields, in one standard shape:

```json
"user_snippet": {
  "first_name": "Ada",
  "last_name": "Lovelace",
  "thumbnail": "gs://<bucket>/users/<uid>/profile_photo/thumbs/image_200x200.jpg"
}
```

| Field | Value |
|---|---|
| `first_name`, `last_name` *(string)* | Copied from `users/{uid}` |
| `thumbnail` *(string or null)* | `users/{uid}.thumbnail`: the `gs://` location of the avatar thumbnail. Readers turn it into a download URL (`FirebaseStorageService.tryGetDownloadUrl`, cached per location). `null` when the user has no photo. The full-size photo (`users/{uid}.profile_photo`) isn't copied: the photo viewer derives it from this path (`profilePhotoLocationForThumbnail`) |

Nothing else goes in the map, and the security rules check it: for every create, the three values must equal the writer's own profile (`isMySnippet` in `firestore.rules`). App code builds the map with `userSnippetDocument(user)` / `snippetDocument(snippet)` and reads it with `parseUserSnippet` (`lib/infrastructure/common/user_snippet.dart`). The domain type is `UserSnippet` (`lib/domain/user_profile/entities.dart`).

### Where it is stored

| Collection | Owner id | Notes |
|---|---|---|
| `prayer_requests` | `user_id` | Anonymous posts store the placeholder (below) |
| `testimonies` | `user_id` | Same as prayer requests |
| `forums/{forumId}/threads` | `author_id` | Also the legacy flat `author_name` / `author_image_url` (below) |
| `forums/{forumId}/threads/{threadId}/comments` | `author_id` | Same as threads |
| `bug_reports` | `user_id` | Admins read the reporter's email from `users/{uid}` |
| `challenge_groups` | the map key | Inside each entry: `members.<uid>.user_snippet`, `invites.<uid>.user_snippet`, and the inviter's `invites.<uid>.invited_by_snippet` ([challenge_groups.md](challenge_groups.md)) |

Content written by admins (`devotionals`, `featured_content`) stores only `author_uid`. The app reads the author's `users/{uid}` once per session (`UserSnippetLookup`), because a handful of authors appear on many documents.

### Keeping copies up to date (wpa-be-firebase functions)

- **`syncUserSnippets`** runs on `users/{uid}` updates that change `first_name`, `last_name` or `thumbnail`. It re-reads the user, then pages through the user's documents in every collection in the table except challenge groups. Prayer requests, testimonies and bug reports are found by `user_id`. Threads and comments are found by `author_id` with collection-group queries, which need the single-field collection-group indexes in `firestore.indexes.json`. Documents that are already current are skipped. Writes go through a `BulkWriter`, so there's no 500-document limit.
- **`syncChallengeGroupSnippets`** updates the entries inside challenge groups, in a transaction for each group.
- **`anonymizePrayerRequest` / `anonymizeTestimony`** run on create (see anonymous posts below).

These replace the old `updatePrayerRequestUserSnippet` function, which updated only prayer requests, put the full-size photo in `thumbnail`, and failed for users with more than 500 posts. Delete it when deploying.

### Anonymous posts

An anonymous prayer request or testimony stores this placeholder instead of the author's details:

```json
"user_snippet": {"first_name": "Anonymous", "last_name": "", "thumbnail": null}
```

`user_id` is still stored, because the author's own lists and the moderation queue need it, and rules limit who can query by it. The app never shows a snippet on an anonymous post: it uses `UserSnippet.anonymous` whatever is stored.

The field isn't simply left out because the **released 3.0.1 app** reads every post in a list with a required `user_snippet` (and required `first_name` / `last_name` inside it). A single post without one makes the whole prayer-request or testimony list fail. 3.0.1 shows "Anonymous" for these posts anyway.

3.0.1 still writes the real name on anonymous posts. The rules allow that for compatibility, and `anonymize*` replaces it with the placeholder as soon as the post is created. New posts are unapproved, so only the author and admins can read them in that window. Once 3.0.1 is retired, both the placeholder and the trigger can go: stop writing `user_snippet` on anonymous posts and make it optional when reading.

### Legacy forum fields (until 3.0.1 is retired)

The released 3.0.1 app reads and writes only the flat fields on threads and comments:

| Field | Value |
|---|---|
| `author_name` | `first_name + ' ' + last_name` (the rules compare it with the profile) |
| `author_image_url` | A download URL for the avatar. The current app writes the thumbnail's URL; 3.0.1 wrote the full photo's |

The current app writes `user_snippet` **and** the flat fields. When reading, it prefers `user_snippet` and falls back to the flat fields for documents written by 3.0.1. `syncUserSnippets` updates all three. It adds `user_snippet` to older documents and builds `author_image_url` from the thumbnail's Storage download token. The rules accept documents with or without `user_snippet`.

To retire the flat fields: once 3.0.1 is gone and the backfill has run (below), stop writing them, remove them from the rules' allowed keys, and drop them from `SNIPPET_TARGETS`.

### Backfill (wpa-be-admin)

`npm run backfill:user-snippets` in the admin console brings existing data to this standard. It is idempotent, and `--dry-run` reports changes without writing. It:
- adds `user_snippet` to forum threads and comments;
- refreshes stale snippets on posts and threads;
- puts the placeholder on anonymous posts;
- fixes snippets whose `thumbnail` held the full-size photo;
- converts bug reports from `user_name` / `user_email`;
- converts challenge group entries from the flat `first_name` / `last_name` / `thumbnail` and `invited_by_name`.

### Adding a collection that shows its author

1. Store the owner id and `user_snippet` (`userSnippetDocument(user)`). Don't add other copies of the user's fields.
2. In the rules, require `isMySnippet(incoming().user_snippet)` on create.
3. Add the collection to `SNIPPET_TARGETS` (functions-v2 `src/userSnippets/snippet.js`). Add a collection-group index if it's queried as a group.
4. Add a row to the table above, and to the backfill if documents already exist.
