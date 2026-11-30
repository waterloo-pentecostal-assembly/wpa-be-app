# Redesign notes (November 2026)

The UI was rebuilt from the Figma file **Modernize Bible Engagement App**. Its code export is `references/Modernize Bible Engagement App (2).zip`, a Next.js prototype; the screens are in `src/app/(frontend)/App.tsx` and the styles in `styles.css`. This was a **UI overhaul only**. Routes, cubits, repositories, deep links, analytics and copy contracts are unchanged; see [`UI_REBUILD_GUIDE.md`](UI_REBUILD_GUIDE.md) for those rules.

## What was adopted from the Figma

- **Palette ("sage & paper").** `AppPalette.light` (`palette.dart`; originally `AppColors`) holds the Figma CSS variables: ink `#1c2b27`, ink-soft `#68716d`, paper `#f7f5ef`, sage `#3e6b60`, sage-dark `#1b3b33`, sage-soft `#dce9e3`, sage-pale `#eef4f0`, amber `#b87936`, amber-pale `#f5eadb`, line `#dedfd8`. It also has the two shadows (`shadowSoft` / `shadowRaised`). `AppPalette.dark` is the dark-mode counterpart (added after the redesign).
- **Typography.** DM Sans is used for UI text and Newsreader for display, headings and scripture (19/500, line height 1.62). Both are bundled in `assets/fonts/` under SIL OFL 1.1 (licence files alongside). Montserrat was removed. The Figma's very small CSS sizes (7–10 px) were raised to legible mobile sizes (11–14 px).
- **Components.** Each Figma component has a Flutter counterpart in `lib/presentation/design_system/components/`:

  | Figma | Flutter component |
  |---|---|
  | eyebrow labels | `Eyebrow` |
  | page / section titles | `PageHeading` / `SectionHeader` |
  | round-button sub-page header | `AppHeader` |
  | `.primary` CTA with icon tile | `PrimaryButton` |
  | pray / save / nudge buttons | `SoftButton` |
  | white hairline cards | `AppCard`, optional left `accent` stripe |
  | dark sage gradient heroes | `HeroCard` |
  | icon tiles | `IconTile` |
  | avatar stacks | `FacePile` |
  | initials avatars | `AppAvatar(name:)` |
  | segmented community tabs and auth picker | `PillTabBar` / `SegmentedTabs` |
  | menu lists | `RowGroup` + `SettingsRow` |
  | progress bars | `AppProgressBar`, optional target marker |

- **Shell.** The phone gets the Figma bottom bar (sage-soft pill behind the selected icon). Tablets get the Figma desktop rail with the WPA book mark: a labelled rail at medium width, extended with `WPA / BIBLE ENGAGEMENT` from 840 px, where a `«` icon at its foot collapses it to the medium rail and `»` extends it again (not in Figma). The labels are now `Home`, `Community`, `Profile`, `Admin`. Give has no Figma counterpart; it was later moved from the shell to a small Give card on Engage home. Nav labels clamp their text scale at 1.3× so they never wrap.

## Phone and tablet layouts

Each screen was designed for both form factors. Pages choose their layout from the *available* width (the rail takes some), using `TwoColumn` (two columns from 680 px of content), `AdaptiveWrapGrid` (masonry card columns: no gap under a short card beside a long one) and `PageScrollView` (gutters 20 / 32 / 40, max width 1080). Reading content (scripture, threads, forms) is centred at 720 px.

| Screen | Phone | Tablet |
|---|---|---|
| Engage home (Figma "Today") | greeting, journey card for the current series, "Life together · Pray & celebrate" (the newest three prayer requests, then testimonies, as cards with Pray / Amen, each with + and View all), "From your church family · Community devotionals" (the newest three, with View all), featured content, Give card | in landscape, the journey card on the left and Life together on the right, the card stretched to the same height; then the rest at full width, each row of cards up to three across (the next card peeking in when not all fit). In portrait, the phone's single column at full width. Past series become a grid when no series is active |
| All Bible series | one column of cards | two columns |
| Bible series detail (Figma series screen) | hero image, date-card strip, engagement cards, completion note, all in one scroll that ends at the last card; back and Discussion stay pinned at the top | hero as left column; date strip and a 2-column engagement grid on the right |
| Content detail (Figma engagement page / Bible reader) | reading column; verse action panel as the bottom bar; "When you're ready" completion section | same, centred at 720 |
| Prayer requests / Testimonies | pill tabs, share card, post cards | posts two per row |
| Forum / Thread detail | thread cards; comment bubbles and a pinned reply composer | forum in two columns; thread centred at 720 |
| Community (Figma groups hub, devotionals mock) | section switcher two by two (Groups, Prayer, Testimonies, Devotionals); groups: hero with Create group / Join with code, invites, my groups, find a group; prayer / testimonies: share prompt, All / Mine / Answered, cards; devotionals: hero and writer cards | switcher in one row; cards two per row |
| Challenge group | hero, members leaderboard, invited, code | from about 1100 px: hero and code on the left, leaderboard and invited on the right |
| Invite people | search, chips, results | centred at 720 |
| Profile | sage account card, then grouped rows | card left, rows right |
| Notification settings | two switch groups stacked | side by side from 760 px |
| Notes & saved verses | chips, saved-verse cards | two columns |
| Admin home / queues (Figma review center) | intro card, queue tiles, review cards with a kind stripe | tiles three across, review cards two per row |
| Auth | paper card | card beside a sage "Read. Reflect. Respond." panel from 900 px |

To review visually, run `flutter test test/presentation/screens_test.dart --dart-define=SCREENSHOTS=true`. It writes PNGs to `build/screenshots/` at 390×1400, 834×1194 and 1194×834. Shadows render as hard bands in the test renderer; check them on a device.

## Deliberate behaviour and copy deltas

All contract copy in [`SCREENS.md`](SCREENS.md) is kept. New text is decorative (eyebrows, subtitles, hints). The visible differences are:

- **Admin queue, empty:** shows "All caught up." / "There are no pending items in this queue." (it used to show no copy). `PendingPostTile` shows `<author or Anonymous> · <date>` above the body.
- **Auth:** field names (Email Address, Password, First Name, Last Name) are labels above the fields rather than hints. Sign up and password reset have a back button (pop).
- **Bible series detail:** the failure state now has a back button. This resolves open issue 4 in `SCREENS.md`.
- **Content detail:**
  - The header shows the content type title-cased (`Reflect`) and an eyebrow built from loaded data.
  - Question numbers read `01`.
  - The completion control is a "Mark as complete" button (still `Icons.check_circle`, same semantics). When complete it becomes a "Completed" card that undoes on tap.
- **Profile:** the account card also shows the user's email. `Logout` is a button on the card rather than red text.
- **Prayer requests / Testimonies:** a "share" card at the top of the All and My tabs opens the same new-post form as the header `+`.
- **Thread detail:** comment likes use a heart icon. The tooltips are still `Like` / `Unlike`.
- **Confirmations:** delete, remove and leave confirmations use a red confirm button (`showConfirmDialog(destructive: true)`). Titles, messages and Yes/No labels are unchanged.
- **Toasts and snackbars:** toasts sit 96 px above the bottom, clear of the nav bar. Snackbars float.

Per-screen colour and size details in `SCREENS.md` that predate the redesign (for example "`wpaBlue`" or "grey pill") are superseded by the [styles appendix](SCREENS.md#appendix--styles-theme-roles-and-tokens). Behaviour, states and copy in `SCREENS.md` remain authoritative.

## Future work: Figma features not built

These appear in the Figma but have no backing data or feature in the app. Per the brief they were **left out** of the UI overhaul. Each needs domain, application and backend work before it can be shown.

**Home ("Today")**
- Daily streak and weekly goal panel ("12 day streak", "Weekly goal · 3 of 7 days"). Needs streak and engagement-history data.
- ~~"Verse for the week" card with Save.~~ Built as the featured verse ("A moment to pause"), from `featured_content` (see `FEATURES.md` §6), now one of several featured items (with pastor's encouragements) in a carousel.
- "You're not walking alone" community preview ("27 people engaged with today's reading"). Needs an aggregate of today's engagement.
- Live prayer and testimony previews on home with "I'll pray" / "Celebrate" and counts. Home currently shows shortcuts only; the old unused fetch was removed in B8.
- "Week 1 · Day 4" meta on the journey card and per-day passage titles. These are not in the series model.

**Series and reading**
- Per-engagement check-off ("Check off read", "N of 4 engagements checked"). Completion is per content item today.
- Journal prompts carousel (swipe, dots, three prompts) with private reflections. Question bodies exist, but the extra prompts and private journal storage do not.
- Worship "Song for today" with Play song, and the separate prayer feature card. Audio bodies exist, but there is no song or prayer metadata.
- An inline "Compare / Read in KJV" block inside the selection panel. Compare exists as a sheet.

**Community**
- Discussions in the Community tab (it now has Groups, Prayer, Testimonies and Devotionals; prayer requests and testimonies moved there, and their old `/engage/...` paths redirect). Discussions need a forum that isn't tied to one series, or a "current series forum" lookup.
- **Community devotionals:** reading them is built (list and devotional screen). Submitting one for review (the mock's "Share a devotional" form: title, optional Scripture reference, reflection, "Reviewed before publishing") and an admin devotional queue are not, pending a decision with the pastors.
- A unified prayer and testimony feed with All / Prayer / Testimony filter chips and an inline composer. Comment counts and comments on posts; reaction counts beside PRAY on the All tab.
- Discussions: likes on threads, a body field when creating a thread, inline nested reply composers and deeper nesting, and a thread summary card.

**Challenge groups**
- Group score (total group days, % complete), weekly standings as 7-day segments, and the "Friendly mode" label.
- "Recent activity" feed ("Sarah completed Worship").
- Preview of the nudge message.
- People search inside the create-group form. Inviting is a separate step after creating.

**Profile**
- Stats row (day streak, days engaged, prayers).
- "Past series" and "Gentle reminders" menu items. Both could link to the existing All Bible series and Notification settings screens; that was not done, to avoid duplicating entry points.

**Admin**
- A unified review center with pending counts per queue, a filter and "Show all". There is no count API; each queue loads its own data.
- The devotional review queue (see Community devotionals).

**Auth**
- Google and Apple sign-in, username login, and a single modal with a Sign in / Create account toggle.
- Password visibility toggle.

**Platform**
- The Figma's ≥1200 px desktop side notes. The rail brand covers part of this.
