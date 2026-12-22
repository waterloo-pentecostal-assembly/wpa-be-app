# WPA Bible Engagement — Feature Inventory

> **Status:** reflects the head of branch `refactor/ui-readiness` (Phase 7 docs commit), after the refactor described in `docs/specs/refactor-and-ui-readiness.md`. The Phase-0 draft captured the pre-refactor code at `dba1d54`.
> It describes **current** behaviour. Spec defects B1–B15 are fixed (see the appendix) and are no longer described as behaviour. Limitations that were deliberately kept unchanged are marked **[KEPT]**. Issues noticed while writing this are marked **[NOTE]**.
> The Firestore schema did not change: the DTOs write the same documents as before.

Companion documents: [`SCREENS.md`](SCREENS.md) (per-screen UI contract), [`../ARCHITECTURE.md`](../ARCHITECTURE.md) (layers, routing, state conventions), `docs/firestore/*.md` (schema).

---

## 0. Rule constants

Business-rule constants now live in their domain feature, in `lib/domain/<feature>/rules.dart`. `lib/app/constants.dart` re-exports them and adds `kWpaGiveUrl`. Look-and-feel constants (sizes, asset paths) are in `lib/presentation/design_system/tokens.dart` (`AppSizes`, `AppAssets`, …); colours are in `palette.dart` (`AppPalette.light` / `.dark`, read with `context.colors`).

| Constant | Value | Defined in | Enforced by | Notes |
|---|---|---|---|---|
| `kMaxPrayerRequestBody` | `500` | `domain/prayer_requests/rules.dart` | `validatePrayerBody` → `PrayerRequestBody` value object (input trimmed), used by `NewPrayerRequestCubit` | At most 500 (`length <= 500`). The new post field stops at 500 (`maxLength`, via `PostCopy.maxBodyLength`) and shows `n/500` from 400. Message (only reachable with many emoji near the limit, since the field counts characters as shown): `500 character limit exceeded`. |
| `kMaxTestimonyBody` | `500` | `domain/testimonies/rules.dart` | `validateTestimonyBody` → `TestimonyBody`, used by `NewTestimonyCubit` | Same rule, field limit and message. |
| `kMaxResponseBody` | `4000` | `domain/completions/rules.dart` | `validateResponseBody` → `ResponseBody` | **[KEPT] Not enforced.** Nothing constructs `ResponseBody`, so question answers have no length limit. The message `Response should be less than 4000 characters` is unused. |
| `kPrayerRequestPerUserLimit` | `10` | `domain/prayer_requests/rules.dart` | `PrayerRequestsRepository.canAddPrayerRequest()` (counts the user's **approved** requests) | **[KEPT] Not enforced.** No cubit calls `canAddPrayerRequest()`. |
| `kTestimoniesPerUserLimit` | `10` | `domain/testimonies/rules.dart` | `TestimoniesRepository.canAddTestimony()` | **[KEPT] Not enforced.** Never called. |
| `kPrayerRequestsReportsLimit` / `kTestimoniesReportsLimit` | `2` | `domain/*/rules.dart` | — | Unused. A single report already sets `is_approved=false`. |
| `kEmailRegex` | `local@domain.tld` (see `domain/authentication/rules.dart`; the domain may have subdomains and hyphens, the TLD 2+ letters) | `domain/authentication/rules.dart` | `validateEmailAddress` → `EmailAddress` (input trimmed) | Message: `Enter a valid email address.` |
| `kSignInCodeLength` | `6` | `domain/authentication/rules.dart` | `validateSignInCode` → `SignInCode` (spaces removed) | Message: `Enter the 6-digit code.` The server enforces the rest (10-minute expiry, 5 tries, 5 codes an hour). |
| `kResendCodeDelay` | `Duration(seconds: 60)` | `domain/authentication/rules.dart` | `EmailSignInCubit.resendCode`, `ChangeEmailCubit.resendCode`, `ResendCodeButton` | "Resend code in <n>s" until then. |
| `kForumEditWindow` | `Duration(minutes: 15)` | `domain/forum/policies.dart` | `canEditThread`, `canEditComment` | Strict: `now - created_at` must be under 15 whole minutes. |
| `kWpaGiveUrl` | `https://www.canadahelps.org/en/dne/15479` | `app/constants.dart` | `GiveCard` on Engage home (passed as `EngageHomePage.fallbackGiveUrl` by `ScreenRegistry.engageHome`) | Fallback giving page, used only when the `links` doc has no usable `give_link`. |
| `kHelpEmailSubject` | `WPA_BE_APP_Help_Request` | `presentation/features/profile/profile_page.dart` | Profile → Help (mailto subject) | Moved out of `constants.dart`. |
| `kMaxBugReportDescription` | `2000` | `domain/bug_reports/rules.dart` | `validateBugReportDescription` (trimmed), the Report a Problem field | Message: `2000 character limit exceeded`. (`kReportEmailSubject` was removed: Report a Problem is now an in-app form, §15.) |
| `kMaxChallengeGroupMembers` | `20` | `domain/challenge_groups/rules.dart` | `ChallengeGroupsRepository` (invite, accept, join) | Counts members **and** pending invites. |
| `kMaxChallengeGroupNameLength` | `40` | same | `validateGroupName` (trimmed) | Messages: `Enter a group name`, `Use at most 40 characters`. |
| `kMaxChallengeGroupDescriptionLength` | `200` | same | `validateGroupDescription` (trimmed) | Optional. Message: `Use at most 200 characters`. |
| `kPublicGroupsLimit` | `30` | same | `ChallengeGroupsRepository.findPublicGroups` | Public groups listed / search results. |
| `kMinSearchTokenLength` / `kMaxSearchTokenLength` | `2` / `15` | `domain/common/search.dart` | `searchTokens`, `searchQueryTokens` | Every search matches word prefixes of this length; one-letter query words are ignored. |
| `kSearchFetchLimit` | `50` | same | `tokenSearch` | Documents fetched per search before the other words are checked. |
| `kPeopleSearchLimit` | `20` | `domain/challenge_groups/rules.dart` | `UserDirectoryRepository.search` | People search results. |
| `kChallengeGroupCodeLength` / `kChallengeGroupCodeAlphabet` | `6` / `ABCDEFGHJKLMNPQRSTUVWXYZ23456789` | same | `generateGroupCode`, `isValidGroupCode` | The code is the group's document id. |

Removed from `constants.dart`:
- `kMaxActivePrayerRequests` and `kDailyEngagementReminderTopic`: unused. Topic subscription is done by Cloud Functions.
- `kWpaLogoLoc` and `kProfilePhotoPlaceholder`: now `AppAssets.logo` and `AppAssets.profilePlaceholder` in `tokens.dart`.

Other rules and limits:

| Rule | Value | Location |
|---|---|---|
| Forum reply depth | One level: only top-level, non-deleted comments can be replied to | `canReplyTo` in `domain/forum/policies.dart` |
| Engage home series fetch | Active series exists → `getBibleSeries(limit: 15, isActive: true)`. Otherwise → `limit: 3` (past series carousel) | `EngageHomeCubit.activeSeriesLimit` / `pastSeriesLimit` |
| All Bible series list size | `20` (no pagination) | `AllBibleSeriesCubit.limit` |
| Prayer request / testimony "All" page size | `15` (fixed; replaces the old screen-height calculation) | `AllPostsCubit.defaultPageSize` |
| Infinite-scroll trigger | within `200` px of the end | `PostsSection` / `DevotionalsSection` (`_scrollThreshold`) |
| Home previews (prayer requests, testimonies, community devotionals) | newest `3` of each | `kHomePreviewCount` (`features/engage/widgets/life_together_section.dart`) |
| Lines of a prayer request / testimony on its home card | `4` | `kHomePostMaxLines` (same file) |
| Devotionals page size | `10` | `DevotionalsCubit.defaultPageSize` |
| Thread title | must be non-empty after trim; at most `120` characters (typing stops there, with a counter) | `kMaxThreadTitleLength` (`domain/forum/policies.dart`); `ThreadForm._isValid` (`presentation/features/forum/thread_form.dart`). This is a UI rule. |
| Comment / reply (and a new thread's first comment) | at most `2000` characters (typing stops there; a counter shows from 1800, red when over) | `kMaxCommentLength` (`domain/forum/policies.dart`); `commentLengthCounter`, `fitsInComment` (`presentation/features/forum/comment_length.dart`). This is a UI rule. |
| Profile photo thumbnail path | `…/profile_photo/thumbs/image_200x200.<ext>` | `profileThumbnailLocation` in `domain/user_profile/policies.dart` |
| Response image thumbnail path | `<prefix><uid>/thumbs/<name>_200x200<ext>` | `responseThumbnailLocation` in `domain/completions/policies.dart` |
| Version label | `Version <AppInfo.version>`, from `--dart-define=APP_VERSION`, default `4.0.0` | `app/app_info.dart` → `ProfilePage(appVersion:)` |

---

## 1. Authentication

There are no passwords. People sign in, and sign up, with a 6-digit code emailed to them (wpa-be-firebase `auth/signInCode.js`). A correct code returns a Firebase custom token, and the app signs in to Firebase Auth with it as usual, so the rules, functions and Bible proxy are unchanged. New accounts wait for a pastor's approval (`users/{uid}.is_verified`).

**User stories**
- As anyone I enter my email, get a code, and enter it. If I'm new, I give my name and see that a pastor will approve my account, usually within a day or two.
- While I wait, I can see where things stand, change my email, or sign out. Once approved I get a notification ("You're in!") and the app opens by itself.
- As a member I can change the email I sign in with (Profile → Change Email), confirmed with a code sent to the new address.
- As a signed-in member the app remembers my session. On launch, Splash resolves it and the router takes me to the main shell (or to a pending deep link).
- I can sign out (Profile → Logout) and request account deletion (Profile → Delete my Account).

**Business rules**
- **Validation:** email (trimmed, `kEmailRegex`, `Enter a valid email address.`, shown after leaving the field), code (`SignInCode`, six digits), first/last name (trimmed, not empty, `Enter your name.`). Buttons are disabled until valid and show a spinner while submitting.
- **Codes (server):** `sendSignInCode` always emails a code (an account is created on the first correct code), at most 5 per email per hour. Codes expire in 10 minutes, allow 5 tries and work once. They are stored HMAC-hashed in `sign_in_codes` (server-only, TTL policy). Prod requires App Check. App Store review accounts (`app_config/review_accounts`) sign in with a fixed code and get no email.
- **Errors** (`FirebaseAuthenticationFacade._mapFunctionError`, with the server's message):

  | Functions code | `AuthenticationExceptionCode` | Message |
  |---|---|---|
  | `invalid-argument` (with `attemptsLeft`) | `codeIncorrect` | `That code isn't right.` + `<n> tries left.` (the field clears) |
  | `not-found` | `codeExpired` | `This code has expired. Request a new one.` |
  | `resource-exhausted` | `tooManyCodes` | `Too many codes requested. Try again later.` |
  | `unavailable` | `emailNotSent` | `We couldn't send the email. Please try again in a few minutes.` |
  | `permission-denied` | `userDisabled` | `This account is disabled. Please contact the church office.` |
  | `already-exists` | `emailInUse` | `Another account uses this email.` |
  | `failed-precondition` | `sameEmail` / `updateRequired` | `That's already your email.` / `Please update the app and try again.` |

  These are expected outcomes, so they aren't reported as errors (`authErrorMessage`).
- **Account status** (`loadAccount`, on launch and after each step): no Firebase user → `SignedOut`; no `users/{uid}` → `ProfileMissing` (**What's your name?**); `is_verified == false` → `AwaitingApproval` (**Almost there**); otherwise `Approved`, published to the `ISession`. Only approved users get into the app; the others are kept on `/pending`.
- **New account** (`completeProfile`): writes `users/{uid}` = `{first_name, last_name, email, reports: 0, is_verified: false, is_admin: false}` and a `notification_settings` doc with every flag on (`defaultNotificationSettings()`). Admins get "New sign-up: <name> signed up. Tap to review."
- **Waiting:** `AuthenticationCubit` watches `users/{uid}`. Approval → the app opens (the remembered location or `/engage`); the profile deleted (an admin rejected the sign-up) → **Your sign-up wasn't approved** with a link to the office's help email.
- **On sign-in** (any account, approved or not): the device token is saved to `users/{uid}/devices/{fcmToken}` = `{token, created_at, platform}` if missing (best-effort). Its notification topics are held back until approval (`newDeviceEngagementSub`); approval subscribes the user's devices and pushes "You're in!" (`userApproved`, notification type `accountApproved` → `/engage`).
- **Change email** (`sendEmailChangeCode`, `confirmEmailChange`): the code goes to the new address; the function refuses an address another account uses, then updates the Firebase account (confirmed) and `users/{uid}.email`. The app reloads the account and its ID token.
- **Older builds** (3.0.1) still sign in with passwords. A correct code marks the account's email confirmed, so people stuck on "Email not verified" there can sign in too. Accounts created with codes have no password and can't use 3.0.1.
- **Sign-out** (`AuthenticationCubit.signOut`): best-effort delete of `users/{uid}/devices/{token}`, then the session is cleared, Firebase signs out, and the router redirects to Sign in.
  - `RedirectPolicy` forgets the current location on sign-out, so the next sign-in starts on Engage (as before the refactor).
- **Account deletion** (`AuthenticationCubit.initiateDelete`): writes `account_deletion_requests/{auto}` = `{account_disabled: false, user_data_deleted: false, user_id, request_date: Timestamp.now()}` and clears the session, so the app shows Sign in.
  - **[KEPT]** Firebase Auth is *not* signed out, so the next cold start signs the user back in until the backend disables the account.
  - On failure the state carries `errorMessage: 'Unable to initiate account deletion'`, shown as an error toast on Profile.
- **Last active** (`LastActiveRecorder`, created in `lib/app/app.dart`): sets `users/{uid}.last_active` to the server time (`FieldValue.serverTimestamp()`) whenever the user opens the app:
  - when a session starts: launch with a remembered user, or sign-in. Republishing the same user (e.g. after a photo change) does not count;
  - each time the app returns from the background (`AppLifecycleListener.onShow`). Briefly covering the app, e.g. with the notification shade or control centre, does not count.
  - Best-effort: failures go to `reportError`, and the user sees nothing. Nothing in the app reads the field.

**Implemented by**
- Domain: `domain/authentication/`
  - `entities.dart`: `LocalUser`, `PendingAccount`, `AccountStatus` (`SignedOut`, `ProfileMissing`, `AwaitingApproval`, `Approved`)
  - `value_objects.dart`: `EmailAddress`, `SignInCode`, `Name`
  - `validators.dart`, `rules.dart`
  - `exceptions.dart`: `AuthenticationException`, `AuthenticationExceptionCode`
  - `interfaces.dart`: `IAuthenticationFacade`
  - `session.dart`: `ISession`, `requireUser()`
- Application: `AuthenticationCubit` (app-scope; `AuthStatus {unknown, unauthenticated, needsProfile, awaitingApproval, notApproved, authenticated}`), `EmailSignInCubit`, `FinishSignUpCubit`, `ChangeEmailCubit`, `form_messages.dart` (`validationError`, `authErrorMessage`), `FormStatus`
- Infrastructure: `FirebaseAuthenticationFacade` (callables `sendSignInCode`, `verifySignInCode`, `sendEmailChangeCode`, `confirmEmailChange` via the injected `callFunction`), `user_document.dart` (`parseUser`, `newUserDocument`, `defaultNotificationSettings`), `AppSession`
- Presentation: `SignInPage`, `PendingPage`, `ChangeEmailPage`, `auth_layout.dart` (`AuthLayout`, `AuthTextField`, `AuthCodeField`), `resend_code_button.dart`
- Routing: `RedirectPolicy` (`app/router/redirect_policy.dart`): `/pending` and `/change-email` for accounts not in the app yet
- Backend (wpa-be-firebase): `auth/signInCode.js`, `auth/userApproved.js`, `mail/mailer.js` (`MAIL_TRANSPORT`: `log` in dev, `gmail-api` as noreply@wpa.church in prod)

---

## 2. Bible series (engagement)

**User stories**
- I see the current Bible series on the home screen with my progress and the target, and can continue reading.
- When no series is active, I see a carousel of recent past series.
- I can browse all series (most recent 20).
- In a series I see one tab per day (month, day number, a dot for today, completion colour), and for each day the list of content items (e.g. `DEVOTIONAL`, `PRAYER`).
- I open a content item and read/watch/listen to its typed body blocks: title, text, scripture, question, image upload, audio, video/YouTube, link, divider.
- I mark an item complete. If it has questions I answer them first. Partly answered work is saved as a draft, and I can tap **Save and finish later** to keep my answers and come back.
- I can read scripture in the Bible version I choose, from the reader or from a saved verse in My Notes & Saved Verses. My choice is remembered for every series and my saved verses; "Series version" goes back to each series' own version.
- I can make the reader's text larger or smaller and change its line spacing (**Aa** in the reader toolbar), with a sample verse showing the result. The passage behind the sheet changes as I tap. My choice applies to every Bible passage on this device and is remembered.
  - Sizes: 85%, Default (serif 19), 115%, 130%, 150%, 175% (`kReadingTextScales`, `domain/appearance/rules.dart`), on top of the device's own text size. A− / A+ stop at the ends. Verse numbers, section headings, the passage reference and note icons scale with the text.
  - Line spacing: Compact (1.4), Default (1.62), Relaxed (1.9) (`ReadingLineSpacing`). **Reset** (shown when either is changed) goes back to both defaults.
  - Stored on the device with the theme (`IAppearanceSettings`, shared preferences keys `reading_text_scale`, `reading_line_spacing`), held by the app-scope `AppearanceCubit`. A failed save keeps the choice for the session.
- I can tap one or more verses and then save them, write a note on them, compare them with another version, or copy them. A note belongs to a saved verse: writing one on unsaved verses saves them, writing one on saved verses adds it to that saved verse, and deleting it leaves the verses saved. A saved verse belongs to the series day (or [featured content](#6-featured-content)) I saved it on: it is highlighted (with a note icon if it has a note) when I come back there, in whichever version I'm reading, and "Open reading" from my profile takes me back there. The same verse on another day starts unsaved.
- I can open the series' discussion forum (**Discussion**).

**Business rules**
- **Visibility:** non-admins only see series with `is_visible == true`; admins see all (`BibleSeriesRepository.getBibleSeries`). Series are ordered by `start_date` desc. Malformed series documents are skipped.
- **Has-active:** `hasActiveBibleSeries()` is true when any *visible* series has `is_active == true` (equality query, no composite index). It used to read only the newest visible series' flag, so a newer upcoming series with `is_active: false` hid the running one. `EngageHomeCubit` treats errors as `false`.
- **Current series card:** `EngageHomeState.currentSeries`. It is the first of the `isActive: true` series and is shown only when `hasActiveSeries` (fix B7: one cubit, one fetch).
- **Expected progress ("Target")** = % of `series_content_snippet` days whose date is not after now (`expectedProgress` in `domain/bible_series/progress.dart`), rounded **up** with the backend's own formula (`seriesPercent`: `ceil(100 × (started / total))`, the same as `series_progress` in updateProgress.js), so a caught-up member sees the same number for progress and target (2 of 27 days: 8% and 8%; it used to show a 7% target). `EngageHomeCubit` computes it when the series loads and exposes it as `EngageHomeState.expectedSeriesProgress`.
- **User progress** = `achievements/{uid}.series_progress`, a server-computed int streamed by `AchievementsRepository.watchAchievements()` into `EngageHomeState.seriesProgress`.
- **Initial day tab:** the day whose local date equals today, otherwise index 0 (`initialDayIndex`) → `BibleSeriesDetailState.initialDayIndex`.
- **Day status** (`dayStatusFor` → `DayStatus`, exposed by `BibleSeriesDetailCubit.dayStatus`):

  | Day | `DayStatus` | UI colour (`tokens.dart`) |
  |---|---|---|
  | completed | `completed` | `context.colors.dayCompleted`, green @25% |
  | draft, today, or future | `neutral` | `dayNeutral`, grey.shade100 |
  | past and not completed | `late` | `dayLate`, amber @25% |

  Per-content status icon: completed → `Icons.done`, draft → `Icons.edit`.
- **Day completion aggregation** (`applyCompletions` / `applyContentCompletion` in `domain/bible_series/progress.dart`):
  - *completed*: at least one item is completed (non-draft)
  - *on time*: at least one completed item was on time
  - *draft*: no item is completed and at least one is a draft
- **On time** (`isOnTime` in `domain/completions/policies.dart`): the content date is today (UTC date compare) or in the future.
- **Response possible** = the content has at least one `question` body (`SeriesContent.isResponsePossible`). Image-input bodies don't count.
- **Completing** (`ContentDetailCubit.complete`):
  - With questions and no responses at all → dialog **No responses found** (`ContentDetailEffect.noResponses`).
  - With questions and some unanswered (`isResponsesFilled` is false) → dialog **Response(s) Saved as Draft**, and a draft is saved: `completions/{auto}` with `is_draft: true`, plus the responses doc.
  - Otherwise:
    1. create `completions/{auto}` (or update the existing doc) with `{is_draft:false, is_on_time, completion_date: Timestamp(now), series_id, content_id, user_id}`
    2. log `engagement_completed`
    3. write the responses doc `completions/{id}/responses/{id}` = `{user_id, responses}`. As before the refactor, this is written on every completion.
  - Tapping the green check (`undoComplete`) deletes the completion, and the user's responses if any.
- Editing any answer of a completed item marks it incomplete first (`questionChanged` → `_markIncomplete`).
- **Save and finish later** (`saveForLater`, question content that isn't complete, once something is entered): saves the draft, waits for it, shows `Saved. You can finish it later.` and closes. On failure the error toast shows and the page stays.
- **Leaving content detail** (`requestExit`): the on-screen back arrow, system back and the iOS edge swipe behave the same.
  - An image upload is in progress → dialog **Uploading Image in Progress**, and the user stays on the page (the swipe is off meanwhile).
  - Otherwise, for question content: responses changed since the draft was last saved or loaded → save draft and toast `Draft saved`. Unchanged → nothing written. Empty responses with an existing completion → mark incomplete.
- **Image input:**
  - Pick from the gallery (`ImageData` bytes) → upload with `putData` to Storage `/responses/{uid}/{DateTime.now()}{ext}` with `contentType` `image/*`. Upload progress is shown as a %.
  - The response is stored as `{type:'image', response:'gs://...'}`. One image per image-input body.
  - Images loaded from the server show via the `_200x200` thumbnail; tapping opens the shared full-screen zoomable viewer (`showImagePreview`).
  - Delete (✕) removes the image and its thumbnail (best-effort).
  - Upload or delete marks a completed item incomplete.
- **Audio:**
  - Play, pause, drag-to-scrub (seeks on release), back 10 s / forward 30 s, playback speed (1x, 1.25x, 1.5x, 2x, 0.75x). Rules: `domain/audio/rules.dart`.
  - Playback continues when leaving the page, when the app is in the background, and when it is closed (swiped away) **while playing**; swiping the app away while paused ends the session.
  - Lock screen, notification, headset and Bluetooth controls: play/pause, back/forward, seek bar, stop; shows the title, `content · series` subtitle and the series image.
  - Pauses for calls and when headphones are unplugged; other apps' audio pauses while ours plays (spoken-word audio session).
  - A mini player in the main shell shows the current track on every tab; tapping it opens the content, ✕ stops playback.
  - At the end the track rewinds to the start, paused. Load/playback failures show `This audio couldn't be played. Check your connection and try again.` with Retry (recorded via `reportError`).
  - The playing item shows a play icon in the series detail list.
  - Implemented by: `domain/audio/` (`AudioTrack`, `AudioPlayback`, `IAudioPlayer`), `WpaAudioHandler` (`services/audio/`, just_audio + audio_service), `initAudioPlayer()` (started in `bootstrap`), app-scope `AudioPlayerCubit`, `ContentDetailCubit.audioTrackFor`, `features/audio/` widgets.
- Every change to a completion emits `CompletionChanged`, and `BibleSeriesDetailCubit` re-reads that content's completion. This replaces the old refresh-after-pop.
- Analytics:
  - `bible_series_viewed`: `BibleSeriesDetailCubit.load`, including deep links
  - `engagement_viewed`: `ContentDetailCubit.load`
  - `engagement_completed`: `ContentDetailCubit._markComplete`

**Implemented by**
- Domain:
  - `domain/bible_series/`:
    - `entities.dart`: `BibleSeries`, `SeriesContentSnippet`, `AvailableContentType`, `SeriesContent`, sealed `SeriesContentBody` + `*Body`, `SeriesContentBodyType`
    - `progress.dart`: `DayStatus`, `dayStatusFor`, `initialDayIndex`, `expectedProgress`, `applyCompletions`
    - `interfaces.dart`: `IBibleSeriesRepository`
    - `exceptions.dart`
  - `domain/completions/`:
    - `entities.dart`: `CompletionDetails`, `Responses`, `ResponseDetails`, `ResponseType`
    - `policies.dart`: `isOnTime`, `isResponsesFilled`, `isResponseEmpty`, `responseThumbnailLocation`
    - `interfaces.dart`: `ICompletionsRepository`
    - `rules.dart`, `validators.dart`, `value_objects.dart`
  - `domain/achievements/`
- Application: `EngageHomeCubit`, `AllBibleSeriesCubit`, `BibleSeriesDetailCubit`, `ContentDetailCubit` (`ContentDetailEffect`), `AudioPlayerCubit`
- Infrastructure: `BibleSeriesRepository` (`bible_series_documents.dart`), `CompletionsRepository` (`completion_documents.dart`), `AchievementsRepository`. Services: `FirebaseStorageService` (shared download-URL cache, best-effort `tryGetDownloadUrl`, `startUpload`), `JustAudioPlayer`.

---

## 3. Prayer requests

Prayer requests are a section of the Community tab (`/community?section=prayer`; the old `/engage/prayer-requests` redirects there). The home screen's "Life together · Pray & celebrate" shows the newest three as cards (cut to four lines) with **PRAY**, plus **+** and **View all** (no "my requests" link on home), or says there are none and offers to share one.

**User stories**
- I can browse all approved, open prayer requests (infinite scroll, pull to refresh) and tap **PRAY**.
- I can see **Mine** (my open requests) with a "Prayed by N others" count, or **Pending** while awaiting approval.
- I can see **Answered** (my answered prayers).
- Each tab says so when it is empty.
- I can post a new request, optionally anonymously. It needs admin approval before others see it.
- On my own requests I can **DELETE**, or mark **PRAYER ANSWERED** if the request is still open. On others' requests I can **REPORT AS INAPPROPRIATE**.

**Business rules**
- **All:** `prayer_requests where is_approved==true && is_answered==false orderBy date desc`. It is paged with an opaque cursor that `AllPrayerRequestsCubit` holds; the repository is stateless (fix B5). Page size is 15.
- **Mine:** `user_id==me && is_answered==false orderBy date desc` (includes unapproved and rejected). Own cards show **Pending** while awaiting review and **Not approved** (muted mist pill) once an admin rejects the post (`is_rejected: true`); a rejected post can be deleted but not marked answered. **Answered:** `user_id==me && is_answered==true orderBy date desc`.
- **New request** (`FirestorePostStore.create`) writes `{request, user_id, date: Timestamp.now(), is_anonymous, is_approved:false, is_answered:false, user_snippet:{first_name,last_name,thumbnail}}`.
  - The body is validated by `PrayerRequestBody` (trimmed, at most `kMaxPrayerRequestBody`; the field stops at it and shows a counter from 400). POST is enabled only when the body is non-empty and valid.
  - On success the toast **Prayer request submitted for review** shows, and the post appears at the top of *My Open Requests* via `PostCreated`.
  - On failure: `Unable to add prayer request.`
- **Pray:** a transaction appends my uid to `prayed_by`. While in flight the button shows `...`. Then `hasReacted` → **PRAYED!**. Failure → `Unable to complete request.`
- **Report:** a transaction appends to `reported_by` and sets `is_approved=false`. The post leaves the All list and the toast `Prayer Request has been reported` shows.
  - Reporting twice → `You already reported this prayer request`.
  - Other failures → `Unable to report prayer request`.
- **Close as answered:** `update({is_answered: true})`. The post moves from *Open* to *Answered*. Failure → `Unable to close prayer request`.
- **Delete:** hard delete; the post is removed from every list. Failure → `Unable to delete prayer request`.
- `isMine` = `user_id == me`, `hasReacted` = my uid ∈ `prayed_by`; both are computed in the DTO. Anonymous posts display **Anonymous** with the placeholder avatar.
- Each tab has its own cubit. The cubits share a `PrayerRequestActions`, and their state stays consistent through `AppEventBus` events (see `ARCHITECTURE.md` §5). The old shared-bloc wiring defect is gone.
- Analytics: `prayer_request_created`, `prayer_request_prayed`, `prayer_request_reported`, `prayer_request_deleted`, `prayer_request_answered`. They are logged by `PostActions` after a successful repository call.

**Implemented by**
- Domain: `domain/prayer_requests/` (`PrayerRequest` implements `CommunityPost`, `IPrayerRequestsRepository`, `PrayerRequestBody`, `PrayerRequestsException`)
- Application: `PrayerRequestActions` (a `PostActions<PrayerRequest>`), `AllPrayerRequestsCubit` / `MyPrayerRequestsCubit` / `MyAnsweredPrayerRequestsCubit` (the `AllPostsCubit` / `MyPostsCubit` / `MyClosedPostsCubit` bases in `application/community_posts/post_list_cubit.dart`), `NewPrayerRequestCubit` (a `NewPostCubit`)
- Infrastructure: `PrayerRequestsRepository` (config `prayerRequestCollection` over `FirestorePostStore`), `user_snippet.dart`, `FirestorePageCursor`

---

## 4. Testimonies

Testimonies mirror prayer requests and share the same generic cubits, `PostActions` and widgets. The differences:

| Prayer requests | Testimonies |
|---|---|
| collection `prayer_requests`, closed flag `is_answered` | collection `testimonies`, closed flag `is_archived` |
| `prayed_by`, button **PRAY** / **PRAYED!**, "Prayed by N other(s)" | `praised_by`, button **AMEN** / **PRAISED!**, "Praised by N other(s)" |
| menu **PRAYER ANSWERED** | menu **ARCHIVE** |
| tabs All / Mine / Answered (`/community?section=prayer`) | tabs All / Mine / Archived (`/community?section=testimonies`) |
| hint `Prayer Request`, toast `Prayer request submitted for review` | hint `Testimony`, toast `Testimony submitted for review` |
| report toast `Prayer Request has been reported` | `Testimony has been reported` |
| events `prayer_request_*` | `testimony_created`, `amen_testimony`, `testimony_reported`, `testimony_deleted`, `testimony_answered` |

- Validation uses `TestimonyBody` (`kMaxTestimonyBody`, `500 character limit exceeded`).
- Errors: `Unable to add testimony.`, `Unable to delete testimony`, `Unable to report testimony`, `You already reported this testimony`, `Unable to close testimony`, `Unable to complete request.`

**Implemented by**: `domain/testimonies/*`; `TestimonyActions`, `AllTestimoniesCubit`, `MyTestimoniesCubit`, `MyArchivedTestimoniesCubit`, `NewTestimonyCubit` (`application/testimonies/testimonies_cubits.dart`); `TestimoniesRepository` (config `testimonyCollection` over `FirestorePostStore`).

---

## 5. Forum (series discussion)

**User stories**
- From a Bible series I open **Discussion**: a forum whose id equals the Bible series id.
- I see threads, newest first, with author, date, comment count, a bell if I follow the thread, and an eye-off icon if it is hidden.
- I start a thread with a title (at most 120 characters) and, if I like, a first comment, and I automatically follow it.
- In a thread I can:
  - read comments in two levels, with replies woven under their parents
  - collapse and expand replies
  - like and unlike
  - reply to top-level comments
  - edit my comment within 15 minutes
  - delete my comment (soft delete → `[deleted]`)
  - report any comment
- I follow and unfollow a thread.
- Admins can freeze/unfreeze a thread (read-only) and hide/unhide it.

**Business rules** (permission decisions live in `domain/forum/policies.dart` and are exposed by `ThreadCubit`)
- **Threads:** `forums/{forumId}/threads orderBy created_at desc`, as a live stream (`watchThreads`).
  - **[KEPT]** Hidden threads are not filtered out for non-admins; everyone sees the eye-off icon. The `isAdmin` argument to `watchThreads` is ignored.
- **Create thread** (`ForumCubit.createThread` → `ForumRepository.createThread`):
  1. The id is generated by the repository (`threads.doc()`).
  2. It writes `{title, author_id, author_name, author_image_url, created_at: serverTimestamp, updated_at: serverTimestamp, comment_count:0, is_frozen:false, is_hidden:false}` (`newThreadDocument`).
  3. When the form's first comment is not blank (trimmed), it is added like any comment (`addComment`, the transaction that also bumps `comment_count` to 1). It is a separate write because the security rules require `comment_count == 0` on create and read the thread to allow a comment. If it fails, the thread stays and the snackbar says `Your thread was posted, but its first comment wasn't. Open the thread to add it.`
  4. It then follows the thread: `arrayUnion` on `users/{uid}/notification_settings/*.threads_followed`, and emits `ThreadFollowChanged`.
- **Thread menu** (each item appears only if allowed; the menu is hidden when empty):
  - **EDIT THREAD**: `canEditThread`, meaning the author within `kForumEditWindow` → update `{title, updated_at: serverTimestamp}`
  - **FREEZE THREAD / UNFREEZE THREAD**: `canModerateThreads(user)`, admins only → `is_frozen`
  - **HIDE THREAD / UNHIDE THREAD**: admins only → `is_hidden`, then the screen closes (`closeRequested`)
  - **FOLLOW THREAD / UNFOLLOW THREAD**: once notification settings have loaded (`isFollowing != null`). The update is optimistic, with snackbar `Thread followed` / `Thread unfollowed`. On failure it reverts with `Unable to follow thread` / `Unable to unfollow thread`.
- **Comments:** `.../threads/{id}/comments orderBy created_at asc`, live. `threadedComments` orders parents followed by their non-collapsed replies.
  - Adding a comment is a transaction that sets `{thread_id, body, author_id, author_name, author_image_url, created_at/updated_at: serverTimestamp, parent_id, is_hidden:false, is_deleted:false, liked_by:[], report_count:0}` and increments the thread's `comment_count`. If the thread was deleted meanwhile, nothing is written and `This thread no longer exists` is shown (`ForumException.threadNotFound`).
- **Comment menu** (`ThreadCubit.permissionsFor` → `CommentPermissions`):
  - **REPORT**: everyone, including on own and deleted comments → `report_count += 1`. The snackbar `Reported` is shown before the write.
  - **DELETE**: `canDeleteComment`, meaning the author on a non-deleted comment → `is_deleted: true`
  - **EDIT**: `canEditComment`, meaning delete rights plus within `kForumEditWindow` → update `{body, updated_at: serverTimestamp}`
  - **Reply**: `canReplyTo`, meaning a top-level, non-deleted comment, and the thread is not frozen
  - There is no admin moderation of comments, only thread-level admin actions.
- **Like:** `arrayUnion/arrayRemove(liked_by, uid)`. Not signed in → `You need to sign in to like comments`.
- **Frozen thread** (`canComment` is false): the input is replaced by `This thread is read-only.`
- Empty sends are ignored. There is no length limit.
- A deep link with `focusCommentId` (`?comment=`) scrolls to that comment once.
- Write errors are shown as a snackbar with the mapped message (`ThreadCubit._guard`). Before the refactor they were swallowed.

**Implemented by**: `domain/forum/` (`Forum`, `ForumThread`, `Comment`, `NewThread`, `NewComment`, `IForumRepository`, `policies.dart`); `ForumCubit`, `ThreadCubit` (`ThreadState`, `CommentPermissions`); `ForumRepository`, `forum_dto.dart`. Follow state: `INotificationSettingsService.followThread` / `unfollowThread`.

---

## 6. Featured content

(This section used to describe the home media carousel, which was removed together with `domain/media`, `MediaRepository` and the media fields of `EngageHomeCubit`; the app no longer reads the `media` collection.)

**User stories**
- On the home screen ("A moment to pause") I see what is featured now: featured verses (the text in my Bible version, the start of a note about it, its reference) and pastor's encouragements (the pastor, a title, the start of their message, the reference). When several are featured I swipe through them in a carousel. I can save each one's passage with one tap, and unsave it.
- Tapping one opens it: a verse shows the passage in the Bible reader and then its full note; an encouragement shows the pastor, the full message and then the passage in the reader. In the reader I can pick a version and select verses to save, note, compare or copy, as on a series day.
- Verses I save from featured content appear in My Notes & Saved Verses as `Featured on home`, and "Open reading" takes me back to it.

**Business rules**
- Data: `featured_content` documents with `type: 'verse'` or `'pastors_encouragement'` (schema, query and the index it needs: `docs/firestore/featured_content.md`). Featured now means `start_date <= now <= end_date`; the most recently started comes first. With none, the home section is hidden (also while loading and on errors).
- An encouragement's pastor is read from `users/{author_uid}`; without one (or when it can't be read) the encouragement shows without the byline.
- The passage text comes from the Bible API, in the user's `preferred_bible_id`, else the `scripture_bible_id` of the series running now, else the New International Version (`kFallbackBibleId`, `domain/bible/rules.dart`).
- Saved verses of a featured item belong to it (`featured_content_id`, see `docs/firestore/saved_verses.md`): they are highlighted only on that item, never on a series day, and vice versa.
- A home card's Save saves every verse of the passage as one saved verse, or, when they are all saved, removes the item's saved verses that overlap them (confirming first when one has a note).
- **Implemented by**: `domain/featured_content/*` (`FeaturedContent`: `FeaturedVerse`, `PastorsEncouragement`), `FeaturedContentRepository`, `FeaturedContentCubit` (home: the items, and a `ScriptureCubit` per item), `FeaturedContentDetailCubit` (screen: one item and its `ScriptureCubit`), `ScriptureCubit` with `FeaturedContentScripture`, `FeaturedContentSection` (carousel) / `FeaturedVerseCard` / `PastorsEncouragementCard` (home) and `FeaturedContentPage` (`/engage/featured/:featuredId`).

## 7. Give

- Giving is a small **Give card** at the bottom of Engage home (`GiveCard`, `presentation/features/engage/widgets/give_card.dart`). There is no Give destination in the shell.
- Tapping it opens `give_link` from the single doc in the `links` collection (app-scope `LinksCubit`) outside the app. If that is missing or unparsable, it opens `kWpaGiveUrl`, which `ScreenRegistry.engageHome()` passes in as `EngageHomePage.fallbackGiveUrl`.
- If the URL can't be launched → toast `Error opening page`.

## 8. Profile

- Shows the profile photo (thumbnail URL or placeholder) with an **EDIT** overlay to pick a new photo from the gallery, and the full name.
- **User photos everywhere** (post and thread authors, comments, devotional and pastor bylines, group members and invitees, invite search, the admin queue, the profile photo) open full screen when tapped: pinch or double-tap to zoom, the person's name at the top, close with ✕ or back. The profile page and admin queue open the full-size `profile_photo` they already have. Elsewhere documents only carry the `_200x200` thumbnail (`user_snippet`), so the viewer opens on the thumbnail and swaps in the full-size photo once it's found: `profilePhotoLocationForThumbnail` (`domain/user_profile/policies.dart`) undoes `profileThumbnailLocation` (`…/profile_photo/thumbs/image_200x200.jpg` → `…/profile_photo/image.jpg`, the file `users/{uid}.profile_photo` points at), and `IUserProfileRepository.fullSizePhotoUrl` resolves its download URL (cached). If it can't be resolved (not a profile thumbnail, deleted, or not readable), the thumbnail stays. Initials, the placeholder, anonymous posts and the overlapping member faces on group cards aren't tappable.
  - The upload goes to `/users/{uid}/profile_photo/image{ext}` with % progress (`ProfileState.uploadPercent`).
  - Then `users/{uid}` is updated with `{thumbnail, profile_photo}` as `gs://` paths, and the user is reloaded into the session (`refreshCurrentUser`).
  - On failure the toast `Error uploading photo` shows.
- **Logout**, Bible → **My Notes & Saved Verses** (every saved verse with its note, newest first, filterable to those with notes; open one to read it in full, add, edit or delete its note, remove it, or jump back to the reading it came from), and Settings → **Notification Settings** and **Appearance** (System / Light / Dark; System follows the device. Stored on the device, not the account, so it also applies to the sign-in screens).
- **Other** section, driven by the `links` doc:
  - **Privacy Policy** (`privacy_policy_link`, external)
  - **Terms of Use** (`terms_of_use_link`, external)
  - **Help** (mailto `help_email`, subject `kHelpEmailSubject`)
  - **Report a Problem** (an in-app form, §15; the `links` doc's `report_email` is no longer used)
  - **Delete my Account** (confirmation dialog, see §1)
  - `Version <AppInfo.version>`
- The unreachable lorem-ipsum `TermsOfUsePage` was deleted in `ce5befa`. Terms of Use opens only the external link. The in-app terms text is still a content gap.
- **Implemented by**: `ProfileCubit`, `IUserProfileRepository` / `UserProfileRepository`, `AuthenticationCubit`, `LinksCubit` / `LinksRepository`.

## 9. Notification settings

- Switches with optimistic updates; on failure they revert and show a toast (`NotificationSettingsCubit.toggle`):
  - General: Daily Engagement Reminder, Prayers, New Prayer Requests, Testimonies, New Testimonies
  - Challenge Groups: Nudges, Group Updates, Group Reminders
  - Discussion Forum: New Threads, Replies, Thread Comments, Comment Likes
- **Daily reminder time.** While Daily Engagement Reminder is on, **Remind me at** shows the time and opens a picker of half-hour times (`NotificationSettingsCubit.setDailyReminderTime`, optimistic, reverts with `Unable to change the reminder time`). Times are in the device's time zone. Default 10:00 AM, the old fixed time.
  - **Time zone.** The device's IANA zone (`America/Halifax`, from `flutter_timezone` via `IDeviceTimeZone`) is saved as `time_zone`: with the time when it's saved, and by `TimeZoneRecorder` when a session starts and when the app returns to the foreground, if it changed (`syncTimeZone`: reads the settings doc and writes only a different zone; never creates the doc). So the reminder follows a user who travels. Without a saved zone (older builds) the backend uses America/Toronto.
  - Stored as `daily_engagement_reminder_time`, `"HH:mm"` 24-hour (`"07:30"`). Missing or invalid reads as 10:00, on the server too, so older builds and older documents get the 10:00 reminder (`ReminderTime`, `kDailyReminderTimeField`).
  - The backend (wpa-be-firebase `dailyEngagementReminder`) runs every half hour and sends to the users whose chosen time it is in their zone, on days the active series has an engagement on their "today" (worked out in their zone, the way the app picks today's day), **unless they've already done that day's engagement**: a finished (non-draft) completion for any of today's contents. Catching up on an earlier day doesn't count. It sends to the user's devices directly, not through an FCM topic.
- Stored in the first doc of `users/{uid}/notification_settings`. When the user has none (an account made outside the app's sign-up, or a sign-up that stopped after the user document), the first read or write creates `users/{uid}/notification_settings/default` with the sign-up defaults (all twelve flags `true`, reminder time `10:00`), in a transaction so it is created once.
  - Fields: `daily_engagement_reminder, prayers, new_prayer_request, testimonies, new_testimony, new_forum_thread, forum_comment_replies, forum_thread_comments, forum_comment_likes, challenge_group_nudges, challenge_group_updates, challenge_group_reminders, threads_followed[]` (`kNotificationSettingFields`), plus `daily_engagement_reminder_time` and `time_zone`.
  - A missing flag reads as off, as on the server. Documents written before the challenge group flags existed show them off until the user turns them on.
  - Writes are single-field `update()`s (no transaction; they queue offline).
  - FCM topic subscription is done by Cloud Functions, not the app.
- Errors: `Error loading notification settings`, `Unable to subscribe`, `Unable to unsubscribe`, `Unable to change the reminder time`. The follow errors are in §5.
- Until settings load, every switch is disabled and off (`isEnabled == false`).
- **Implemented by**: `domain/notification_settings/*` (`NotificationSetting`, `NotificationSettingsEntity`, `ReminderTime`, `IDeviceTimeZone`), `NotificationSettingsCubit`, `TimeZoneRecorder` (started in `App`), `DeviceTimeZone`, `NotificationSettingsService`.

## 10. Admin (admins only, `LocalUser.isAdmin`)

- The **Admin** destination appears only for admins. The shell rebuilds when `AuthenticationState.isAdmin` changes. `RedirectPolicy` sends non-admins away from every `/admin/**` route to `/engage`.
- **User Verification:** `users where is_verified==false`.
  - ✓ → update `is_verified: true`.
  - ✕ → hard delete of the `users/{uid}` doc. The Auth account remains.
- **Prayer Request Approval:** `prayer_requests where is_approved==false`, minus posts with `is_rejected: true` (filtered in the app, since older documents have no `is_rejected` field).
  - The author is notified either way (wpa-be-firebase `prayerRequestModerated` / `testimonyModerated`: "Your prayer request was approved" / "…was not approved", to all their devices whatever their notification settings; opens their *Mine* tab). Re-approving a reported post isn't announced again.
  - ✓ → `is_approved: true`. ✕ → `{is_approved: false, is_rejected: true}`: the post is kept, leaves the queue, and shows as **Not approved** in its author's *Mine* list. Older app versions hard-deleted it.
  - The queue includes reported requests, because reporting sets `is_approved=false`.
- **Testimony Approval:** the same, for `testimonies`.
- Each queue has its own cubit, which loads when the route opens, so deep links show data immediately. Pull-to-refresh reloads the queue's own list (fix B6).
- Items are removed from the list immediately on ✓/✕. On failure an error toast shows (`AdminQueueState.errorMessage`) and the item stays removed.
- **Implemented by**: `domain/admin/interfaces.dart` (`IAdminService`), `AdminQueueCubit<T>` with `UserVerificationCubit`, `PrayerRequestApprovalCubit` and `TestimonyApprovalCubit` (`application/admin/admin_queue_cubit.dart`), `AdminService`.

## 11. Push notifications

- Permission (alert, badge, sound) is requested at startup in `bootstrap` (`FirebaseMessagingService.initialize`). iOS foreground presentation is disabled, so the app shows its own banner. The FCM token is no longer logged (fix B14).
- **Foreground:** `onMessage` → `NotificationsCubit` → `AppShell` shows a top in-app banner (`InAppNotificationBanner`).
  - The banner has the title, the body, ✕ and **VIEW**, and can be swiped up to dismiss.
  - **VIEW** calls `AppNavigator.openNotification(data)`.
  - **[NOTE]** Title and body come from `message.notification` with `''` fallbacks (`lib/app/app.dart:27-31`). The pre-refactor fallbacks (`Notification` / `data.title` / `New notification received`) were lost.
- **Background tap** (`onMessageOpenedApp`) and **cold start** (`getInitialMessage`) both go through `NotificationOpener.open` (`lib/app/router/deep_links.dart`). On cold start, the destination is remembered by `RedirectPolicy` until authentication resolves.
- Deep-link contract (`locationForNotification`):

| `notificationType` | Destination (branch → location) | Required data | Analytics (`analyticsEventForNotification`) |
|---|---|---|---|
| `dailyEngagementReminder` | Engage → `/engage/series/{bibleSeriesId}` (no id → `/engage`) | `bibleSeriesId` | `daily_engagement_notification_clicked` (+ `bible_series_viewed` from the cubit) |
| `prayerRequestPrayed` | Community → `/community?section=prayer&tab=mine` | — | — |
| `testimonyPraised` | Community → `/community?section=testimonies&tab=mine` | — | — |
| `userSignUp` | Admin → `/admin/user-verification` | — | — |
| `newPrayerRequestForApproval` | Admin → `/admin/prayer-request-approval` | — | — |
| `newTestimonyForApproval` | Admin → `/admin/testimony-approval` | — | — |
| `newPrayerRequest` | Community → `/community?section=prayer` (All tab) | — | — |
| `newTestimony` | Community → `/community?section=testimonies` (All tab) | — | — |
| `challengeGroupInvite`, `challengeGroupJoinPrompt` | Community → `/community` (an invite's `groupId` is ignored: the invitee isn't a member yet) | — | — |
| `challengeGroupNudge`, `challengeGroupOwnerAdded`, `challengeGroupSeriesStarted` | Community → `/community/groups/{groupId}` (no id → `/community`; series reminders include one only when the member is in exactly one group) | `groupId` | — |
| `newForumThread`, `newForumComment`, `forumCommentReply`, `forumCommentLike` | Engage → `/engage/forums/{forumId}/threads/{threadId}?comment={commentId}` (missing ids → `/engage`) | `forumId`, `threadId`, optional `commentId` | `<notificationType>_notification_clicked` |
| `link` | external `launchUrl(link)` | `link` | — |
| anything else | ignored | — | — |

- Navigation uses `router.go(location)`. Admin destinations for non-admins are redirected to `/engage` by `RedirectPolicy`.

## 12. Notifications tab (planned, not implemented)

There is no notifications tab or inbox. The unwired placeholder `presentation/notifications/notifications_page.dart` was deleted in `ce5befa` (spec §9.6). Record as **planned, not implemented**: it has no route, no cubit and no data source.

---

## 13. Community: challenge groups

The **Community** tab (branch `/community`) brings together challenge groups, prayer requests (§3), testimonies (§4) and devotionals (§14), one section at a time, picked with a switcher (`?section=`). This section covers challenge groups (the Groups section). Schema and the backend changes this feature needs: `docs/firestore/challenge_groups.md`.

**User stories**
- I can create a challenge group, give it a name and an optional description, make it public or private, and share its 6-character code.
- I can find public groups by searching their name or description, and join one with a tap.
- As an owner, I can edit the group's name, description and visibility, make other members owners, remove members, and delete the group for everyone.
- If I'm the last owner and leave, I choose who owns the group next.
- I can invite people by searching their name; they see the invite on their Community tab and can accept or decline it.
- I can join a group by entering its code.
- I can see each member's progress in the current Bible series against today's target, and who is falling behind.
- I can nudge another member (a push notification encouraging them).
- I can leave a group.

**Business rules**
- A group has at most **20 people, members and pending invites together**. Inviting more than the open seats fails with `This group is full`; accepting an invite fails if the group already has 20 members; joining with a code fails if members plus other people's invites reach 20.
- **Create:** the name is trimmed, 1–40 characters; the description is optional, trimmed, up to 200 characters; groups are **private by default**. The creator is the only member. The group id is a random code (unambiguous letters and digits); creation retries up to 5 times if the code is taken, then fails with `Unable to create the group. Please try again.`. On success the app opens the group and shows `Group created`.
- **Invite:** any member can invite. People already in the group or invited are shown checked and disabled and are skipped by the write. An invite stores who sent it (`<name> invited you`).
- **Accept / decline:** only the invitee can. Accepting makes them a member (`You joined <name>`); declining (after confirmation) removes the invite (`Invite declined`). An invite to a deleted group → `This invite is no longer available`.
- **Join with code:** the code is upper-cased with spaces and dashes removed; malformed codes are rejected without a request. Unknown code → `No group has that code. Check it and try again.`. Joining clears your pending invite to that group; joining a group you are in does nothing. Then the group opens.
- **Public groups:** listed on the **Find a group** page (Community tab → the *Find a group* card under *Public groups*; `/community/find-group`), newest first, 30 at most, loaded each time the page opens, with pull to refresh and Retry on failure. They are joinable by anyone, through the same checks as joining with a code (20 seats; already a member does nothing). Each card shows the name, description, member count and **Join** (**Open** if you're a member, **Full** when no seat is left). Joining opens the group and shows `You joined <name>`. The switch explains that a public group's members' names and photos are visible to everyone.
- **Search** (people and groups work the same way, see `docs/firestore/challenge_groups.md` → Search tokens): each query word of 2+ letters must start a word of the group's name or description, any case, any order; e.g. `read lat` finds "Late-night readers". Results are sorted by name. Private groups never appear. The tokens are written by the backend, so a new or renamed public group shows up in search once the backend has processed it (browse shows it immediately).
- **Roles:** **owners** and **members**. The creator is the first owner; a group can have several. Owners show an `Owner` badge. Everyone can invite, nudge and leave; only owners can:
  - **edit** the name, description and visibility (`Only group owners can do this` otherwise) → `Group updated`;
  - **make a member an owner** (after confirming) → `<first name> is now an owner`;
  - **delete the group** (after confirming; any owner) → `Deleted <name>` and the screen closes. Members, pending invites and the join code go with it; other members' group screens show the group as not found and it leaves their lists;
  - **remove a member** who isn't an owner (after confirming) → `<first name> was removed`. Owners can't remove each other (`Owners can't be removed`). A removed member's group screen shows `You are not a member of this group` and the group leaves their list.
- **Owners leaving:** an owner with co-owners just leaves. **The last owner, with others still in the group, must choose the next owner** from the other members (`Choose the next owner` sheet) — that member becomes an owner in the same write. Leaving without one fails with `Choose who will own the group before you leave`. The last member leaving still deletes the group.
- Groups created before owners existed are owned by their creator.
- **Moderation:** admins can open any public group from Find a group (**View**), even when they aren't in it. The group page then shows `You're viewing this public group as an admin…` and its ⋯ menu offers only **Copy group code** and **Delete group** (no leave, invite, edit or nudge). Deleting (after confirming) removes the group for all its members, logs `challenge_group_deleted_by_admin`, and the group leaves Find a group (`ChallengeGroupDeleted` event). Private groups stay closed to admins who aren't members. Only owners delete otherwise; there is no delete on the cards.
- **Leave:** after confirmation. The last member leaving **deletes the group** and its pending invites. The screen closes with `You left <name>`.
- **Progress:** each member's `achievements/{uid}.series_progress` (server-computed, 0–100) is streamed live. The **target** is the active series' started days (`SeriesTarget`: days whose date is not after now, rounded up like `series_progress`, as in the home card's target). **Pace** (`paceFor`): completed days are recovered from the percentage (`completedDaysFor`, inverse of the server's `ceil(100 × days / total)`); a member is **behind** when they have missed a day before today (`daysBehind = started − completed − 1`, today's reading doesn't count against them), otherwise **on track**. Members are ordered by progress (unknown last), then name. Unreadable progress shows `Progress unavailable`. **When no series is active, no progress is shown at all** (no bars or percentages; members are listed by name) and members' achievements are not read; the screen says so. If the active series can't be loaded, progress shows without a target or pace (`ActiveSeries.unknown`).
- **Nudge:** any member can nudge any other member, once per visit of the group screen (the button turns into a check). It calls the callable Cloud Function `nudgeChallengeGroupMember({groupId, memberId})`. `resource-exhausted` → `You nudged them recently. Try again later.`; other failures → `Unable to send nudge`. Success → `Nudge sent to <first name>`.
- **People search** (over `users`): by the `search_tokens` a backend trigger keeps on each `users/{uid}` document from the first and last name (the app never writes them). Each query word of 2+ letters must start a word of the name, any case, any order (`jones mar` finds "Mary Ann Smith-Jones"). Only verified users other than yourself are returned, at most 20, sorted by name. Users without tokens (before the backfill) can't be found; they can still join with the code.
- Analytics: `challenge_group_created` (`is_public`), `challenge_group_edited` (`is_public`), `challenge_group_member_removed`, `challenge_group_owner_added`, `challenge_group_joined_public`, `challenge_group_deleted_by_admin`, `challenge_group_joined_with_code`, `challenge_group_invite_accepted`, `challenge_group_invite_declined`, `challenge_group_invites_sent` (`count`), `challenge_group_member_nudged`, `challenge_group_left`, `challenge_group_deleted_by_owner`, logged by the cubits after a successful repository call.

**Implemented by**
- Domain: `domain/challenge_groups/` (`ChallengeGroup`, `GroupMember`, `GroupInvite`, `DirectoryUser`; `IChallengeGroupsRepository`, `IUserDirectoryRepository` (people search); `rules.dart`; `policies.dart`: `validateGroupName`, `normalizeGroupCode`, `isValidGroupCode`, `generateGroupCode`, `SeriesTarget`, `completedDaysFor`, `daysBehind`, `paceFor`; `ChallengeGroupException`). `IAchievementsRepository.watchUserAchievements(uid)`.
- Application: `CommunityCubit`, `FindGroupsCubit` (public groups: search, join, admin delete), `ChallengeGroupCubit` (`GroupMemberRow`), `InviteMembersCubit` (`application/challenge_groups/`).
- Infrastructure: `ChallengeGroupsRepository` (Firestore transactions + the nudge callable through an injected `CallableFunction`), `UserDirectoryRepository` (people search over `users`), `challenge_group_documents.dart`.
- Presentation: `features/community/` (`CommunityPage`, `FindGroupsPage`, `ChallengeGroupPage`, `InviteMembersPage`, `group_forms.dart`, `group_widgets.dart`).

---

## 14. Devotionals

Reflections written by people in the church and approved for everyone. Reading only for now: submitting one for review needs a decision with the pastors (see `REDESIGN_NOTES.md`).

**Gated** by the `devotionals` feature flag (§16): users who don't get it see no devotionals anywhere (stories below apply only to users who do).

**User stories**
- In the Community tab's **Devotionals** section I see the latest devotionals, newest first (more load as I scroll, pull to refresh): who wrote it, its title and Scripture reference, and **Read devotional**.
- On the home screen, under "From your church family · Community devotionals", I see the newest three as cards (writer, title, reference, the opening lines, **Read & reflect**), with **View all**. When there are none (or they can't be loaded) the section is left out.
- Tapping one opens it: the title, the writer and date, the reference, and the whole reflection, which I can select and copy.

**Business rules**
- Data: `devotionals` documents (schema, query, index and rules: `docs/firestore/devotionals.md`). Only `is_approved == true` devotionals whose `published_at` has passed are listed, 10 at a time; documents without a title, body or `published_at` are skipped.
- The writer is read from `users/{author_uid}`; without one (or when it can't be read) the card says just "Community devotional".
- A devotional that is missing, not approved or malformed opens as "This devotional is no longer available".
- Without the `devotionals` feature: no home carousel, the Community switcher offers Groups, Prayer and Testimonies only (`?section=devotionals` shows the groups), and the devotional screen says "Devotionals are not available yet." Nothing is read from `devotionals`.
- **Implemented by**: `domain/devotionals/*` (`Devotional`, `IDevotionalsRepository`, `DevotionalsException`), `DevotionalsRepository` (with `UserSnippetLookup`), `DevotionalsCubit`, `DevotionalDetailCubit`, `DevotionalsSection` / `DevotionalCard` (Community tab), `DevotionalsPreviewCard` (home) and `DevotionalPage` (`/community/devotionals/:devotionalId`).

## 15. Bug reports

**User stories**
- From Profile → **Report a Problem** I pick what kind of problem it is, describe what happened and send it, without leaving the app.
- I can see exactly what else is sent with my report before I send it.
- If I'm offline, I'm told it will be sent when I'm back online.

**Business rules**
- Categories: `not_working` (default), `looks_wrong`, `crash`, `other`. The description is required, trimmed, at most `kMaxBugReportDescription` (2000) characters.
- Each report is one `bug_reports/{auto}` document: who sent it, the category and description, a one-line `summary`, `status: new`, `created_at` (server time), and the diagnostics as map fields. Schema and the security rule it needs: `docs/firestore/bug_reports.md`.
- **Diagnostics** are collected when the form opens (`DiagnosticsCollector`) and shown on it:
  - `app`: version (`AppInfo.version`), build number, package name and version, install source (`installer_store`) and install / update times, environment (`dev` / `localDev` / `prod`), build mode, Flutter and Dart versions, Firebase project
  - `device`: platform, OS and version, make and model (iOS marketing name and model identifier), emulator or not, RAM, free / total disk, CPU cores, the app's memory use (current and peak); Android also API level, security patch, build and ABIs
  - `display`: logical size, pixel ratio, orientation, refresh rate, light / dark
  - `accessibility`: text scale, screen reader, bold text, high contrast, reduced motion, inverted colours, on/off switch labels
  - `locale`: language and preferred languages, time zone and UTC offset, 24-hour clock, the device's local time
  - `notifications`: push permission (iOS: alert, badge, sound, lock screen, notification centre) and the push token
  - `account`: user id, name, email, admin, verified, email verified, account creation and last sign-in times, sign-in providers
  - `session`: when the app started, minutes since, the last 20 screens visited and the last 10 unexpected errors (type, message, top 12 stack frames), newest first
- Not collected: the device's name, vendor / advertising identifiers, location, contacts or files.
- A detail that can't be read is left out and noted in its section (`<name>_error`); collecting never stops a report being sent. If collecting fails outright, the report is sent without diagnostics.
- Recent screens and errors come from `DiagnosticsLog` (`infrastructure/bug_reports/diagnostics_log.dart`), created in `bootstrap`: `installErrorHandling` adds every recorded error and the root widget adds every location the router shows. It is in memory only, so it covers the current run of the app.
- Sending waits up to 15 s for the server. After that the report counts as sent (Firestore keeps the write and sends it once online); a later refusal is recorded with `reportError`.
- **Implemented by**: `domain/bug_reports/*` (`BugReport`, `BugReportCategory`, `Diagnostics`, `IBugReportRepository`, `IDiagnosticsCollector`, `validateBugReportDescription`), `BugReportRepository`, `DiagnosticsCollector` (`device_info_plus`, `package_info_plus`, `FirebaseMessaging`, `FirebaseAuth`, `PlatformDispatcher`), `DiagnosticsLog`, `BugReportCubit` and `ReportProblemPage` (`/profile/report-problem`).

## 16. Feature flags

Admins release features to everyone or to some users (admins, named users, a percentage of users), and turn them off again, from the admin portal, without an app release.

**User stories**
- As an admin, I turn a new feature on for the admins and a few testers first, then for 10%, 50% and finally everyone, and can switch it off for everyone at once if something goes wrong.
- As a user, a feature I've been given appears within seconds while the app is open (no restart); one I don't have is simply not there (no "coming soon" teasers).

**Business rules**
- One `feature_flags/{key}` document per gated feature (schema, rules and the evaluation order: `docs/firestore/feature_flags.md`). The app knows its gated features in code (`Feature` enum); a flag document without a matching `Feature` does nothing.
- A user gets a feature when its flag is `enabled` **and** they are an admin (with `admins`), listed in `user_ids`, or in the first `rollout_percentage` percent of users (stable per user and flag). Signed-out users get nothing.
- Without a usable flag document (missing, malformed, not yet read, or unreadable), a feature has its default: off for unreleased features (`devotionals`).
- Gated features: `devotionals` (§14).
- **Implemented by**: `domain/feature_flags/*` (`FeatureFlag`, `Feature`, `isFeatureEnabled`, `rolloutBucket`, `IFeatureFlagsRepository`), `FeatureFlagsRepository`, the app-scope `FeatureFlagsCubit`, and `FeatureGate` / `context.isFeatureEnabled` (`presentation/foundation/feature_flags/feature_gate.dart`).

---

## Appendix A — Analytics events

All names are constants in `AnalyticsEvents` (`domain/common/analytics.dart`), logged through `IAnalytics`.

| Event | Fired from | Trigger |
|---|---|---|
| `bible_series_viewed` | `BibleSeriesDetailCubit.load` | Bible series detail opened (including from a deep link) |
| `engagement_viewed` | `ContentDetailCubit.load` | Content detail opened |
| `engagement_completed` | `ContentDetailCubit._markComplete` | A content item is marked complete |
| `daily_engagement_notification_clicked` | `NotificationOpener.open` | `dailyEngagementReminder` notification opened |
| `newForumThread_notification_clicked`, `newForumComment_notification_clicked`, `forumCommentReply_notification_clicked`, `forumCommentLike_notification_clicked` | same | forum notification opened |
| `prayer_request_created` / `_prayed` / `_reported` / `_deleted` / `_answered` | `PostActions` (`PrayerRequestActions`) | after a successful repository call |
| `testimony_created` / `amen_testimony` / `testimony_reported` / `testimony_deleted` / `testimony_answered` | `PostActions` (`TestimonyActions`) | after a successful repository call |
| `challenge_group_created` (param `is_public`) / `challenge_group_joined_with_code` / `challenge_group_joined_public` / `challenge_group_invite_accepted` / `challenge_group_invite_declined` / `challenge_group_deleted_by_admin` | `CommunityCubit` | after a successful repository call |
| `challenge_group_edited` (param `is_public`) | `ChallengeGroupCubit.updateGroup` | same |
| `challenge_group_member_removed` / `challenge_group_owner_added` / `challenge_group_deleted_by_owner` | `ChallengeGroupCubit.removeMember` / `makeOwner` / `delete` | same |
| `challenge_group_invites_sent` (param `count`) | `InviteMembersCubit.submit` | same |
| `challenge_group_member_nudged` / `challenge_group_left` | `ChallengeGroupCubit` | same |

## Appendix B — Firestore and Storage touched by the app

| Path | Read by | Written by |
|---|---|---|
| `users/{uid}` | `FirebaseAuthenticationFacade.getSignedInUser`, `AdminService.getUnverifiedUsers`, `UserDirectoryRepository.search` (verified users) | sign-up (create), `UserProfileRepository.setProfilePhoto` (`thumbnail`, `profile_photo`), `UserProfileRepository.updateLastActive` (`last_active`), `AdminService` (`is_verified`, delete) |
| `users/{uid}/devices/{token}` | `deviceTokenExists` | `addDeviceToken` (sign-in), delete on sign-out |
| `users/{uid}/notification_settings/{auto}` | `NotificationSettingsService` | sign-up (create; `default` when created later for a user without one), toggles, `threads_followed` |
| `account_deletion_requests/{auto}` | — | `initiateDelete` |
| `bug_reports/{auto}` | — | `BugReportRepository.submit` (Report a Problem) |
| `bible_series/{id}` (+ `series_content/{id}`) | `BibleSeriesRepository` | — |
| `completions/{id}` (+ `responses/{id}`) | `CompletionsRepository` | `CompletionsRepository` (see `docs/firestore/completions.md`) |
| `achievements/{uid}` | `AchievementsRepository` (own stream; group members' streams on the challenge group screen) | — (server) |
| `challenge_groups/{code}` | `ChallengeGroupsRepository` (my groups, my invites, one group) | `ChallengeGroupsRepository` (create, invite, accept, decline, join, leave/delete) |
| Callable `nudgeChallengeGroupMember` | — | `ChallengeGroupsRepository.nudgeMember` |
| `prayer_requests/{id}` / `testimonies/{id}` | repositories, `AdminService` | create, react, report, close, delete, approve |
| `forums/{forumId}` (+ `threads/{id}` + `comments/{id}`) | `ForumRepository` (streams) | `ForumRepository` |
| `links/*` (single doc) | `LinksRepository` | — |
| `feature_flags/{key}` | `FeatureFlagsRepository` (the whole collection, live, while signed in) | — (admin portal) |
| `featured_content/{id}` (`type: 'verse'`, `'pastors_encouragement'`) | `FeaturedContentRepository` (everything featured now; one by id; the pastor's `users/{uid}`) | — (admins) |
| `devotionals/{id}` | `DevotionalsRepository` (approved and published, paged; one by id; the writer's `users/{uid}`) | — (admins) |
| `users/{uid}/saved_verses/{id}` | `BibleReaderRepository` (by `content_id`, by `featured_content_id`, paged list) | `BibleReaderRepository` (add, note, delete) |
| Storage `/responses/{uid}/…`, `/users/{uid}/profile_photo/image{ext}` (+ server `thumbs/*_200x200`) | `FirebaseStorageService.getDownloadUrl` | `startUpload` (`putData`), `deleteFile` |

## Appendix C — Spec defects resolved (no longer current behaviour)

| # | Resolution |
|---|---|
| B1 | App Check uses Play Integrity / App Attest (DeviceCheck fallback) in prod and debug providers otherwise (`lib/app/bootstrap.dart`). The prod providers must be registered in the Firebase console before enforcement. |
| B2, B3 | Every flavour calls `bootstrap(AppConfig)`, which initializes once before `runApp`. |
| B4 | Firestore errors are no longer discarded: they propagate to the cubit, which records them and shows a translated message (`userMessageFor` + `translateFirebaseError`). |
| B5 | Repositories are stateless. Paging uses `PageResult` / `PageCursor`, and the cursor is held by `AllPostsCubit`. |
| B6 | Admin pull-to-refresh calls the queue's own `load()`. |
| B7 | One `EngageHomeCubit` per Engage home. |
| B8 | The unused "recent prayer requests/testimonies" fetch was removed. |
| B9–B12 | Controllers are created and disposed in lifecycle methods. No events are dispatched from `build()`. `@override` signatures were fixed. |
| B13 | The version comes from `APP_VERSION` (`AppInfo.version`). |
| B14 | The FCM token is no longer printed, and there is no `print` in `lib/`. |
| B15 | `LayoutFactory` / `TextFactory` were removed. Layout uses `WindowSize` from `MediaQuery.sizeOf` on every build. |

Other pre-refactor defects that are gone:
- Prayer request/testimony card actions dispatched to the wrong bloc instance.
- `NavigationBarBloc` lifecycle problems, and an out-of-range tab index for non-admin admin links.
- Forum write errors were swallowed.
- System back and the back arrow behaved differently on content detail.
- Profile upload errors and admin errors were never rendered.

Removed packages: `fluttertoast` and `rflutter_alert` (in `ce5befa`; feedback now goes through `presentation/foundation/feedback`), and `mockito` (in `02991fe`, replaced by `mocktail`).

Added packages: `device_info_plus` and `package_info_plus` (device and build details for bug reports, §15).
