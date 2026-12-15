# Changelog

Tester builds of the WPA Bible Engagement app, newest first. Each entry lists
what changed in the app and the backend changes it relies on (wpa-be-firebase,
wpa-be-admin). See [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) for how to build
and release.

## Unreleased

### New

- **Choose when the daily engagement reminder comes.** Profile →
  Notification Settings → **Remind me at** picks any half hour. Default
  10:00 AM, as before.
- **It follows your time zone.** Times are in your phone's time zone, and
  the app updates it when you travel (for example, 8:00 AM stays 8:00 AM in
  Halifax).
- **No reminder once you've engaged.** The reminder is skipped on days you've
  already done that day's engagement. Catching up on an earlier day doesn't
  count.
- **Save and finish later.** Engagements with questions have a **Save and
  finish later** button under **Mark as complete**: it keeps your answers as
  a draft and closes the engagement.

### Fixed

- **Swipe back works on engagements.** On iPhone and iPad, swiping from the
  left edge now goes back from an engagement and from featured content (it
  did nothing before). It's only blocked while verses are selected (back
  clears them first) or a photo is uploading.
- **Leaving an engagement says it saved your answers.** Going back still
  saves your answers as a draft, and now shows "Draft saved". Leaving
  without changing anything no longer re-saves the draft.
- **Groups load without jumping.** The group screen shows placeholders until
  the series and everyone's progress are in, instead of showing "Progress
  unavailable" and reshuffling the ranking as each member's progress
  arrives. My groups on the Community page shows placeholder cards instead
  of a spinner, and the invites no longer push the groups down after they
  appear.

### Changed

- New dependency `flutter_timezone` (the device's time zone name).
- A missing profile photo or thumbnail is no longer logged as an error (it
  was showing up several times in every bug report).

### Backend changes this relies on

**wpa-be-firebase**

| Change | Dev | Prod |
|---|---|---|
| `dailyEngagementReminder` runs every half hour, sends to each user at their time in their time zone and skips users who've done today's engagement (direct to devices, no longer the `daily_engagement_reminder` topic) | Deployed (Dec 14) | Not deployed |
| Index for it: the collection-group field index on `notification_settings.daily_engagement_reminder` | Deployed (Dec 14) | Not deployed |

Deploy the index first and wait for it to finish building, then the
function. Older app builds keep working: their users get the 10:00 reminder
in Toronto time, now also skipped once they've engaged. Prod must have both
before this build is released, or the reminder time picker does nothing.

**wpa-be-admin**

- CLI "Reset every user's notification settings to all on" now merges: it
  keeps followed threads, the reminder time and the time zone (it used to
  erase them), and also turns on the challenge group notifications. No
  deploy needed (CLI).

## 4.0.0 (7) - December 10, 2026

Dev build for testers (Android: Firebase App Distribution, iOS: TestFlight
"WPA Bible Engagement Dev"). Follows 4.0.0 (6).

### New

- **Text size and line spacing in the Bible reader.** Tap **Aa** in the
  reader to pick one of six text sizes and compact, standard or relaxed line
  spacing, with a live preview. The choice is remembered on the device.
- **Find a group page.** "Find a group" on the Community tab now opens its
  own page listing every public group, with search and Join.
- **Full-size profile photos.** Tapping a profile photo opens the full
  resolution image instead of the small thumbnail, so it is no longer
  pixelated.
- **Approval notifications for prayer requests and testimonies.** Authors
  get a notification when an admin approves their post ("Your prayer request
  was approved") or doesn't ("Your prayer request was not approved").
  Tapping it opens their own posts.
- **Group notifications open the right screen.** Nudges, "you're now an
  owner" and series-started notifications open the group; invites and join
  prompts open the Community tab.

### Changed

- **Rejected posts are kept and marked "Not approved".** Rejecting a prayer
  request or testimony no longer deletes it. It stays in the author's *Mine*
  list with a muted "Not approved" label, leaves the admin queue, and stays
  hidden from everyone else. The author can still delete it.
- **"Submitted for review".** After posting, the message now reads "Prayer
  request submitted for review" / "Testimony submitted for review".
- **Delete group moved to the group's ⋯ menu.** Group cards no longer have a
  delete button. Owners delete a group from the ⋯ menu on its page.
- **Admins can moderate public groups.** Admins can open any public group
  (View on Find a group), see a moderator note, and delete it from the ⋯
  menu. They can't invite, nudge or leave a group they aren't in.

### Fixed

- **Making someone else an owner said "no permission".** Owners can now make
  members owners, remove members, edit the group (co-owners too), leave the
  group (handing it to another member if they are the last owner) and delete
  it. *Backend: Firestore rules.*
- **Target percentage was 1% below progress when caught up** (for example 8%
  done, 7% target). The target now rounds the same way as progress, on the
  home card and the group page.
- **The Public switch flipped off while creating a group.** It now stays on
  while the group saves.
- **Testimonies → Mine showed an error.** A missing database index was added.
- **Admins weren't getting notifications** (new sign-ups, prayer requests and
  testimonies to approve, delete requests) and users weren't getting topic
  notifications (daily reminder, new prayer requests, testimonies, forum
  threads). *Backend: IAM permission plus resubscribing devices; see below.*
- **"Someone praised your testimony" showed "Testimony: Testimony"** instead
  of the testimony's text.

### Known issues

- Older builds (6 and earlier) still delete a post when an admin rejects it,
  and show rejected posts as "Pending" again in their admin queue. Admins
  should update to this build first.
- Posts rejected before this build were deleted and can't be recovered.
- Devotionals are still turned off.

### Backend changes this build relies on

**wpa-be-firebase**

| Change | Dev | Prod |
|---|---|---|
| Firestore rules: group owners (make owner, remove member, co-owner edit, owner leave with handover, owner delete); admins may set `is_rejected` on prayer requests and testimonies | Deployed (Dec 10) | Not deployed (prod rules are from Jan 9) |
| Index `testimonies (is_archived, user_id, date desc)`, now in `firestore.indexes.json` | Live | Live |
| Functions `prayerRequestModerated`, `testimonyModerated` (approval notifications) | Deployed (Dec 10) | Not deployed |
| `testimonyPraised` shows the testimony text | Deployed (Dec 10) | Not deployed |
| Topic subscriptions fall back to the legacy API when FCM v1 permission is missing (`newDeviceEngagementSub`, `adminUserSub`, `engagementSub`, `logOutUnsubscribeToTopic`) | Deployed (Dec 10) | Not deployed |

To deploy the same functions to prod (use `--project wpa-be-app-dev` for dev):

```
cd wpa-be-firebase
firebase deploy --only functions:prayerRequestModerated,functions:testimonyModerated,functions:testimonyPraised,functions:newDeviceEngagementSub,functions:adminUserSub,functions:engagementSub,functions:logOutUnsubscribeToTopic --project wpa-be-app
```

**Google Cloud (ops)**

- The firebase-adminsdk service account was given **Firebase Cloud Messaging
  API Admin** (`roles/firebasecloudmessaging.admin`). Since firebase-admin 14
  (deployed Nov 13), topic subscriptions need it, and without it no device
  joined any topic. Granted in dev. Check prod before release.
- Devices that registered while it was missing need resubscribing:
  `npm run resubscribe:topics -- --env dev` (then `--env prod`) in
  wpa-be-admin.

**wpa-be-admin**

- Deleting a published series from the Bible series content manager removes
  the published series, its draft and its user data (completions, forum,
  saved verses). Active series and running publishes are blocked.
- Upgraded to firebase-admin 14 (modular API), matching the functions.
- New `npm run resubscribe:topics` script (and CLI menu entry) that
  subscribes every device to its user's topics and admins to the admin
  topics.
- Admin topic toggles fall back to the legacy API if the FCM permission is
  missing.
