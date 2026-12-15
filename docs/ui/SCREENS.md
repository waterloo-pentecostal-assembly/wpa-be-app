# WPA Bible Engagement — Screens (UI Contract)

> **Status:** this describes the refactored code at the head of branch `refactor/ui-readiness` (Phase 7 docs commit). Every route, state field, method and copy string here was checked against `lib/`.
> **Purpose:** this is the blueprint for rebuilding `lib/presentation/features/**` without touching business logic. Route paths and params (`lib/app/router/routes.dart`), cubits and states (`lib/application/**`), the deep-link mapping and analytics names are fixed. A rebuild replaces the widget classes that `lib/app/router/screen_registry.dart` creates. It keeps the cubit creation in that file.
> **Copy strings** are quoted **exactly**, typos included (e.g. `uplaod`). If a string comes from the application, domain or infrastructure layer, the doc says so. A rebuilt UI must show those strings as given and must not write its own.
> **Redesign (November 2026):** the visual design changed (see [`REDESIGN_NOTES.md`](REDESIGN_NOTES.md)). Behaviour, states and copy below remain authoritative; colour/size details that predate it (e.g. "`wpaBlue`", "grey pill") are superseded by the [styles appendix](#appendix--styles-theme-roles-and-tokens), and the few deliberate behaviour/copy deltas are listed in the redesign notes.
> **Defects:** B1…B15 are the items in `docs/specs/refactor-and-ui-readiness.md` §5. **[DEFECT]** marks a problem that is still open in the current code. "Fixed (Bn)" or "Fixed:" appears only where the fix changes what the UI must do.

Business rules referenced here are described in [`FEATURES.md`](FEATURES.md).

## Contents
- [How screens are wired](#how-screens-are-wired-read-first)
- Root: [Splash](#splash) · [Sign in](#sign-in) · [Sign up](#sign-up) · [Password reset](#password-reset) · [Main shell](#main-shell-tabs)
- Engage branch: [Engage home](#engage-home) · [All Bible series](#all-bible-series) · [Bible series detail](#bible-series-detail) · [Series content detail](#series-content-detail) · [Featured content](#featured-content) · [New prayer request / New testimony form](#new-prayer-request--new-testimony-form-overlay) · [Forum](#forum-thread-list) · [Thread form](#thread-form-overlay) · [Thread detail](#thread-detail)
- Community branch: [Community](#community) · [Find a group](#find-a-group) · [Prayer requests](#prayer-requests) · [Testimonies](#testimonies) · [Devotionals](#devotionals) · [Devotional](#devotional) · [Create / Edit group and Join with code sheets](#create-group--join-with-code-sheets) · [Challenge group](#challenge-group) · [Invite people](#invite-people)
- Profile branch: [Profile](#profile) · [Notes & saved verses](#notes--saved-verses) · [Notification settings](#notification-settings) · [Report a problem](#report-a-problem) · [Terms of use](#terms-of-use-external-link-only) · [Notifications tab](#notifications-tab-planned-not-implemented)
- Admin branch: [Admin home](#admin-home) · [Admin queues (User verification, Prayer request approval, Testimony approval)](#admin-queues)
- Global: [Foreground push banner](#foreground-push-banner) · [Toasts](#toasts) · [Snackbars](#snackbars) · [Loader](#loader) · [Dialogs](#dialogs-catalogue) · [Photo viewer](#photo-viewer)
- [Content body catalogue](#content-body-catalogue) · [Route & overlay index](#route--overlay-index) · [Two-pane readiness](#two-pane-list--detail-readiness-spec-82) · [Deep-link → screen map](#deep-link--screen-map) · [Analytics → screen map](#analytics--screen-map) · [Open issues](#open-issues-summary) · [Styles](#appendix--styles-theme-roles-and-tokens)

---

## How screens are wired (read first)

- **Router:** `buildAppRouter()` in `lib/app/router/app_router.dart` builds a `GoRouter`. It starts at `/splash`. Its `redirect` is `RedirectPolicy.redirect()` (`redirect_policy.dart`), and it refreshes on every `AuthenticationCubit` state change.
  - **Root routes:** `/splash`, `/sign-in`, `/sign-up`, `/password-reset`.
  - **Shell:** one `StatefulShellRoute.indexedStack` with three branches: **0 Engage** (`/engage/**`), **1 Profile** (`/profile/**`), **2 Admin** (`/admin/**`).
  - `RouteScreens` lets tests replace each screen with a stub.
  - An unknown location is sent to `/engage` by the router's `onException` handler (the redirect policy still applies).
- **Screen registry:** `ScreenRegistry` (`screen_registry.dart`) is the only place that maps a route to a widget. Each builder wraps the widget in the `BlocProvider`(s) for its cubit(s), so cubits are **route-scoped**: created when the route is built and closed when it is popped. Most builders call `..load()` when they create the cubit.
- **Navigation API:** screens call `context.navigator`, an `AppNavigator` from `lib/presentation/foundation/navigation/app_navigator.dart`, implemented by `GoRouterAppNavigator` in `app_navigator_impl.dart`.
  - Forward navigation **pushes** (`router.push`), so back returns to the previous screen.
  - `goToSignIn()` **replaces** the stack (`router.go`).
  - Back is `Navigator.maybePop(context)`. `AppHeader` does this by default.
  - Tapped notifications use `router.go` through `NotificationOpener` (see [deep links](#deep-link--screen-map)).
- **App-scope state:** created in `_AppState` (`lib/app/app.dart`) and provided above the router.
  - Blocs: `AuthenticationCubit`, which calls `checkAuthentication()` at start; `AudioPlayerCubit`; `AppearanceCubit` (light / dark / system, mapped to `MaterialApp.themeMode`); `LinksCubit`, which calls `load()` at start; `NotificationsCubit`.
  - Repository providers: `AppNavigator` and `NewPostCubitFactory`.
  - Fixed (B2/B3): Firebase, App Check, DI and FCM are initialised in `bootstrap()` before `runApp`. There is no in-app loader before the splash any more.
- **State conventions:**
  - `LoadStatus {initial, loading, success, failure}` (`application/common/load_status.dart`). `isLoading` is true for both `initial` and `loading`.
  - Forms use `FormStatus {idle, submitting, success, failure}`.
  - One-shot effects (toasts, snackbars, dialogs) are fields paired with a counter (`messageId`, `errorId` or `effectId`, made by `nextEffectId()`). The UI listens with `listenWhen: (a, b) => a.<id> != b.<id>`.
- **Cross-screen refresh:** `AppEventBus` (`application/common/app_events.dart`, app singleton) carries `CompletionChanged`, `ThreadFollowChanged`, `PostCreated`, `PostDeleted`, `PostClosed`, `PostReported` and `PostReacted`. It replaces the old `.then(refresh)` after pops, so lists update even if they are not on top.
- **Feedback API** (`lib/presentation/foundation/feedback/`): `AppToast.info` / `AppToast.error`, `showSnack`, `showOverlayForm`; dialogs (`showMessageDialog`, `showConfirmDialog`) are in `design_system/components/app_dialogs.dart`. fluttertoast and rflutter_alert are gone.
- **Formatting** (`lib/presentation/foundation/formatting/`):
  - `DateFormats.shortDate` → `17 Nov 2026`; `dateRange` → `1 Nov 2026 - 30 Nov 2026`.
  - `readableDate` → `07 NOV, 2026`; `monthAbbrev` → `NOV`; `dayOfMonth` → `07`.
  - `isoDate` → `2026-11-07`; `relative` → timeago, e.g. `5 minutes ago`.
  - `countedPhrase(prefix, n, noun)` → `Prayed by 1 other` / `Prayed by 3 others`.
  - `formatMinutesSeconds` → `mm:ss`.
- **Layout primitives** (`lib/presentation/foundation/layout/`):
  - `WindowSize` (compact < 600 ≤ medium < 840 ≤ expanded < 1200 ≤ large) is read on every build. Fixed (B15).
  - `ContentConstraint`: centred, max width 720.
  - `ResponsiveGrid`: max cross-axis extent grid.
  - `AdaptiveShell`: navigation bar or rail.
- **Platform helpers** (`foundation/platform/`): `openExternal(context, uri, {inAppWebView})`, `pickImageFromGallery()` (returns `ImageData` bytes, no `dart:io`), and `PickedImageView`.
- Widgets import `package:material_ui/material_ui.dart`. `MaterialApp.router` wraps the tree in `MaterialUiCompatibilityBridge` for dependencies that still use `package:flutter/material.dart`.

---

## Root

### Splash
- **Route:** `/splash` (`Paths.splash`, `Routes.splash`). Root route, outside the shell. `ScreenRegistry.splash()` → `SplashPage`. This is the router's `initialLocation`.
- **Entry points:** app launch. While `AuthStatus.unknown`, `RedirectPolicy` sends every location here and remembers non-auth locations as *pending*.
- **Inputs:** none.
- **State holder(s):** `AuthenticationCubit` (app scope). `AuthenticationState` has:
  - `status`: `AuthStatus {unknown, authenticated, unauthenticated}`
  - `user`: `LocalUser?`
  - `errorMessage`, `errorId`
  - getter `isAdmin`
- **States → what is shown:** always `Scaffold(body: LoadingState())`.
- **User actions:** none.
- **Navigation out:** decided by the router redirect, not the widget:
  - `authenticated` → the pending location if any, otherwise `/engage`. Admin paths go to `/engage` for non-admins.
  - `unauthenticated` → `/sign-in`.
- **Side effects:** none.
- **Responsive notes:** n/a.

### Sign in
- **Route:** `/sign-in` (`Routes.signIn`). Root route. `ScreenRegistry.signIn()` → `BlocProvider(SignInCubit)` + `SignInPage`.
- **Entry points:**
  - Redirect when unauthenticated: launch, `Logout`, account deletion.
  - `goToSignIn()` from the sign-up and password-reset success dialogs.
- **Inputs:** none.
- **State holder(s):** `SignInCubit` (route scope). `SignInState` has:
  - `emailAddress`, `emailAddressError`, `password`, `passwordError`
  - `status` (`FormStatus`)
  - `errorMessage` (`''` = none)
  - getters `isSubmitting`, `isValid` (no field errors and both fields non-empty)
- **States → what is shown:**
  - `isSubmitting` → `Scaffold(LoadingState)`. The whole form is replaced.
  - otherwise `AuthLayout`: a white scrollable page, content centred with max width 520:
    - logo (`AppAssets.logo`, height 200, 60 px vertical padding)
    - `errorMessage` in `context.colors.error` (an empty string leaves a blank line)
    - a fields card with `Email Address` (email keyboard) and `Password` (obscured). Each field shows its cubit error as `errorText`.
    - right-aligned `Forgot Password?` (muted style)
    - full-width gradient button `LOGIN`: `wpaBlue` → `wpaBlue@70%`, `grey.shade400` when disabled
    - footer `Don't have an account?` + link `Sign Up`
- **User actions → methods:**
  - typing → `emailChanged(v)` / `passwordChanged(v)`. Each change is validated, so errors appear as soon as the user types.
  - `LOGIN` (enabled iff `isValid`) → `submit()`
  - `Forgot Password?` → `openPasswordReset()`, which pushes `/password-reset`
  - `Sign Up` → `openSignUp()`, which pushes `/sign-up`
- **Permissions/visibility:** —
- **Validation & messages:**
  - Field errors come from the domain validators: `Invalid email address.` (`kEmailRegex`, on the trimmed value) and `Password must be at least 8 characters.` (`kMinPasswordLength`).
  - Server errors (shown as `errorMessage`, from `userMessageFor`):
    - `Invalid Email or Password`
    - `User disabled`
    - `User not found`
    - `User not verified`
    - `Email not verified. See verification email sent to <email>`
    - `User details not found`
    - `You do not have permission to execute this operation`
    - `An unknown error occurred`
  - After a failure the cubit also signs out.
- **Navigation out:** on success the facade updates the `ISession`. `AuthenticationCubit` then emits `authenticated` and the router redirects to the pending location or `/engage`. The widget makes no navigation call. See the [Open issues](#open-issues-summary) note on pending locations after logout.
- **Side effects:** saves this device's push token if it isn't stored yet (`deviceTokenExists` / `addDeviceToken`).
- **Responsive notes:** single column with max width 520 (`ContentConstraintBox`) and 30 px side padding.

### Sign up
- **Route:** `/sign-up` (`Routes.signUp`). Root route, pushed over sign-in. `ScreenRegistry.signUp()` → `BlocProvider(SignUpCubit)` + `SignUpPage`.
- **Entry points:** Sign in → `Sign Up`.
- **Inputs:** none.
- **State holder(s):** `SignUpCubit` (route scope). `SignUpState` has:
  - `firstName`, `lastName`, `emailAddress`, `password`, each with a `*Error`
  - `status`, `errorMessage`
  - getters `isSubmitting`, `isValid` (no errors and all four fields non-empty)
- **States → what is shown:**
  - `isSubmitting` → `LoadingState`.
  - otherwise `AuthLayout`: logo height 100, red `errorMessage`, fields `First Name`, `Last Name`, `Email Address`, `Password` (obscured), and the gradient button `SIGN UP`.
  - There is no back button or "already have an account" link; the system back gesture pops to sign-in.
- **User actions → methods:**
  - typing → `firstNameChanged`, `lastNameChanged`, `emailChanged`, `passwordChanged`
  - `SIGN UP` (enabled iff `isValid`) → `submit()`
- **Validation & messages:**
  - `Name must be at least one letter.` (first and last name, not trimmed)
  - `Invalid email address.`
  - `Password must be at least 8 characters.`
  - Server errors: `A user with this email already exists. Please try signing in`, `You do not have permission to execute this operation`, `An unknown error occurred`.
- **Navigation out / side effects:** on `FormStatus.success` → dialog **Registration Successful!** / `Once your account is validated, a confirmation email will be sent to <email>` / `OK` → `goToSignIn()`, which replaces the stack. Fixed: it used to push `/sign_in` on top of the dialog and the stack. The new user is not signed in; an admin must verify them.
- **Responsive notes:** as Sign in.

### Password reset
- **Route:** `/password-reset` (`Routes.passwordReset`). Root route, pushed over sign-in. `ScreenRegistry.passwordReset()` → `BlocProvider(PasswordResetCubit)` + `PasswordResetPage`.
- **Entry points:** Sign in → `Forgot Password?`.
- **Inputs:** none.
- **State holder(s):** `PasswordResetCubit` (route scope). `PasswordResetState` has `emailAddress`, `emailAddressError`, `status`, `errorMessage`, and getters `isSubmitting`, `isValid`.
- **States → what is shown:**
  - `isSubmitting` → `LoadingState`.
  - otherwise `AuthLayout`: logo height 100, red error text, the `Email Address` field, and the gradient button `RESET PASSWORD`.
- **User actions → methods:** typing → `emailChanged`; the button (enabled iff `isValid`) → `submit()`.
- **Validation & messages:**
  - `Invalid email address.`
  - Server errors: `User not found, please verify email and try again`, `An unknown error occurred`.
  - Other Firebase auth errors are treated as success, as before the refactor.
- **Navigation out / side effects:** on success → Material dialog **Password Reset Successful!** / `Please follow instructions in email to reset password.` / `OK` → `goToSignIn()`. This used to be an rflutter_alert `Alert` that pushed `/sign_in`.
- **Responsive notes:** as Sign in.

### Main shell (tabs)
- **Route:** the `StatefulShellRoute.indexedStack` in `app_router.dart`, built by `RouteScreens._defaultShell` → `AppShell`. The shell is wrapped in a `BlocBuilder<AuthenticationCubit>` that rebuilds only when `isAdmin` changes. Every Engage, Community, Profile and Admin route renders inside it, so the navigation stays visible on sub-pages.
- **Entry points:** any authenticated location.
- **Inputs:** set by the router, not by the user.
  - `child`: the branch navigator
  - `currentBranch`: 0 Engage, 1 Community, 2 Profile, 3 Admin
  - `onSelectBranch(branch, reselected)` → `shell.goBranch(branch, initialLocation: reselected)`
  - `isAdmin`
- **State holder(s):** all app scope.
  - `AuthenticationCubit`: `isAdmin`.
  - `NotificationsCubit`: `NotificationsState{latest: PushNotification?, id}`.
- **States → what is shown:** `AdaptiveShell` with these destinations (outlined icon, filled when selected):
  - `Home` (`Icons.home_outlined` / `home_rounded`)
  - `Community` (`Icons.people_outline_rounded` / `people_rounded`)
  - `Profile` (`Icons.person_outline_rounded` / `person_rounded`)
  - `Admin` (`Icons.shield_outlined` / `shield_rounded`), only when `isAdmin`

  Below the branch content, the **mini player** (`features/audio/mini_player.dart`) while a track is loaded (hidden while the keyboard is open): 2 px progress bar, 40 px artwork (or a headphones icon), title and subtitle (one line each), play/pause (spinner while loading) and `Stop` (✕ → `AudioPlayerCubit.stop()`, removes it and the notification). Tapping it → `openContent(origin)`.

  The layout depends on width:
  - compact (< 600) → bottom `NavigationBar` with a hairline above it
  - medium (600–839) → `NavigationRail` with labels, headed by the WPA mark (sage book tile)
  - expanded+ (≥ 840) → extended rail, headed by the mark plus `WPA` / `BIBLE ENGAGEMENT`. A `«` icon button (tooltip `Collapse menu`) at its foot collapses it to the medium rail (the mark alone, labels under the icons), animating its width; `»` (tooltip `Expand menu`) at the foot of the collapsed rail extends it again. Both sit in line with the destination icons, with no label. The choice is kept while the window resizes (e.g. rotating the tablet) but not across app launches. Medium rails have no such control.

  Styling comes from the theme: paper background; selected destination sage (12/600 label) on a `sageSoft` rounded indicator; unselected `inkFaint`.

  Destination indices are the branch indices: 0 Home, 1 Community, 2 Profile, 3 Admin. If the Admin branch is current but the user isn't an admin, Home is selected. There is no Give destination: giving is the [Give card](#give-card) on Engage home.
- **User actions → methods:**
  - Home / Community / Profile / Admin → `onSelectBranch`. Each branch keeps its own stack.
  - Re-tapping the current destination returns to that branch's root (`initialLocation: true`).
  - Android back: `PopScope(canPop: false)` wraps the shell. Routes inside the branch pop; at a branch root nothing happens, so the app never exits with back.
- **Permissions/visibility rules:**
  - The Admin destination appears iff `AuthenticationState.isAdmin`.
  - Every `/admin` path is redirected to `/engage` for non-admins (`RedirectPolicy._authorised`).
- **Navigation out:** branch switches; deep links (see [map](#deep-link--screen-map)).
- **Side effects:** a `BlocListener<NotificationsCubit>` (`listenWhen: b.latest != null && a.id != b.id`) shows the [Foreground push banner](#foreground-push-banner). It only works while the shell is mounted.
- **Responsive notes:** bar → rail → extended rail (collapsible) via `AdaptiveShell`. No drawer.

---

## Engage branch

All routes below are children of `/engage` in branch 0. Each builds its own cubit(s) from its path and query params. No Engage-wide providers remain: the old `EngagePage` blocs are gone, and Fixed (B7) means there is now one Bible-series state holder per route scope.

### Engage home
- **Route:** `/engage` (`Paths.engage`, `Routes.engage`). Root of branch 0. `ScreenRegistry.engageHome()` → `MultiBlocProvider(EngageHomeCubit(...)..load(), FeaturedContentCubit(...)..load(), AllPrayerRequestsCubit(pageSize: 3) as AllPostsCubit<PrayerRequest>, AllTestimoniesCubit(pageSize: 3) as AllPostsCubit<Testimony>, DevotionalsCubit(pageSize: 3))` (every one `..load()`; 3 = `kHomePreviewCount`) + `EngageHomePage(fallbackGiveUrl: kWpaGiveUrl)`.
- **Entry points:**
  - the Home destination, re-tapping Home, and the landing page after sign-in
  - the fallback for admin deep links opened by non-admins
  - the fallback for incomplete notification payloads
  - back from screens that were opened by a deep link
- **Inputs:** `fallbackGiveUrl` = `kWpaGiveUrl` (`https://www.canadahelps.org/en/dne/15479`), for the Give card.
- **State holder(s):** `EngageHomeCubit` (route scope). It is the **only** series state on the home screen (Fixed B7: replaces the app-scope, Engage-scope and home-scope `BibleSeriesBloc`s). `EngageHomeState` has:
  - `status`: decides the layout. It stays loading until `hasActiveBibleSeries()` resolves; an error there counts as "no active series".
  - `firstName`: from `ISession`
  - `dayPart`: `DayPart.morning` before 12:00, `evening` from 12:00 (`dayPartOf`, from the cubit's clock). Set on every load and refresh, so it doesn't change while the screen stays open.
  - `hasActiveSeries`
  - `seriesStatus`, `series`, `seriesError`. When a series is active this is up to 15 active series (`activeSeriesLimit`); otherwise up to 3 past series (`pastSeriesLimit`).
  - `seriesProgress`: int 0–100, from the achievements stream
  - getter `currentSeries` (the first series when one is active)
  - `FeaturedContentCubit` (route scope: everything featured now). `FeaturedContentState{status, items: List<FeaturedContent>, errorMessage}` (items are kept when a refresh fails); `scriptureFor(item)` is the `ScriptureCubit` (source `FeaturedContentScripture`) that reads that item's passage, created when it loads.
  - App scope: `LinksCubit` (`LinksState{status, links: AppLinks{giveLink, …}, errorMessage}`), read by the Give card when tapped.
  - Life together and Community devotionals: the newest three approved prayer requests and testimonies (`PostListState`, incl. `reactingIds` for Pray / Amen; the cubits drop a post that is deleted, reported or closed elsewhere, from `AppEventBus`) and the newest three devotionals (`DevotionalsState`).
- **States → what is shown:**
  - `status.isLoading` → `LoadingState`
  - otherwise a pull-to-refresh `ListView` with these sections in order:
    1. `PageHeading` `Good morning, <firstName>!` before noon, `Good evening, <firstName>!` from noon (local time, `EngageHomeState.dayPart`). With an empty first name: `Good morning!` / `Good evening!`. (`headlineLarge`)
    2. if `hasActiveSeries`: the [Current series card](#current-series-card) and [Life together](#life-together) in a `TwoColumn(startFlex: 23, endFlex: 17, equalHeights: true)`: side by side when there is room (series card on the left, stretched to the height of Life together), otherwise stacked with a 32 px gap; then [Community devotionals](#community-devotionals) (when there are some) and [Featured](#featured-section). Otherwise Life together, Community devotionals, Featured, then the [Past Bible Series carousel](#past-bible-series-carousel)
    3. <a id="life-together"></a>**Life together** (`LifeTogetherSection`, `widgets/life_together_section.dart`): eyebrow `Life together`, title `Pray & celebrate`, then two subsections, **Prayer Requests** then **Testimonies** (`PostsPreview<PrayerRequest>` / `PostsPreview<Testimony>`). Each:
       - a heading: the kind's icon tile (40; praying hands on sage pale / praise hands on amber pale; left out when the heading is under 340 px wide, as beside the series card on a 1024 px tablet or on small phones), `Prayer Requests` / `Testimonies` (`titleLarge`), a `+` (`AddCircleButton`, tooltip `Share a request` / `Share a testimony`) and `View all →` (`LinkButton`; semantics `View all prayer requests` / `View all testimonies`). There is no "my requests" link on home.
       - the newest three approved posts as a `CardCarousel` (`minCardWidth` 260, up to three across; with more than fit, the next card peeks in by 28 px; snapping, dots when not all fit; every card as tall as the tallest). Each card (`PostPreviewCard`): avatar 32, name (or `Anonymous`) over the date, the text in the quote style cut to 4 lines (`kHomePostMaxLines`, ellipsis), then `PRAY` / `AMEN` at the foot (`ReactButton`: `...` while in flight, `PRAYED!` / `PRAISED!` after)
       - loading → three placeholder cards; failure → the load error (`Unable to load prayer requests.` / `Unable to load Testimonies.`) + `Retry`; none → a card with `No prayer requests right now. Share what is on your heart and your church family will pray with you.` + `Share a request` (testimonies: `No testimonies yet. Share where you have seen God at work and celebrate it together.` + `Share a testimony`)
       - a failed Pray / Amen → error toast (from the cubit's message)
    4. <a id="community-devotionals"></a>**Community devotionals** (`CommunityDevotionalsSection`, `widgets/community_devotionals_section.dart`): eyebrow `From your church family`, title `Community devotionals`, `View all →` (semantics `View all devotionals`), then the newest three as a `CardCarousel` (`minCardWidth` 280, up to three across). Each card (`DevotionalPreviewCard`, `devotionals/devotional_card.dart`): `COMMUNITY DEVOTIONAL` (10 px eyebrow) with the writer's name on the right (none without a writer), the title (`headlineSmall`, 2 lines), the reference (sage eyebrow), the opening of the reflection on 2 lines (whitespace collapsed, quote style in `inkSoft`), then a divider and `Read & reflect ›` at the foot. Semantics: `Read devotional: <title>, by <writer>, <reference>`. While loading: three placeholder cards. The whole section is **left out** when there are none or they can't be loaded, and for users without the `devotionals` feature (`FeatureGate`; its `DevotionalsCubit` is then never created, so nothing is read).
    5. the **Give card** (`GiveCard`, `widgets/give_card.dart`): a small white card with an amber `Icons.volunteer_activism_outlined` tile, `Give` (`titleLarge`), `Support the ministry with a gift.` (`bodySmall`) and an `Icons.open_in_new_rounded` hint. Full width on every layout.
  - There is no media section (removed with the `media` feature).
  - **Not present** (checked against spec §4.2):
    - There is no forum entry on home. The forum is only reachable from Bible series detail → `Discussion`.
- **User actions → methods / navigation:**
  - pull to refresh → `refresh()` (same as `load()`): re-reads first name, active flag and series, and restarts the achievements watch; and `FeaturedContentCubit.load()` (an item's reader is kept while its passage is unchanged)
  - pull to refresh also reloads the prayer requests, testimonies and devotionals
  - Life together: `View all` or a prayer request / testimony card → `openPrayerRequests()` / `openTestimonies()` (the Community tab's section, where the whole text is shown; `go`); `PRAY` / `AMEN` → `AllPostsCubit.react(id)`; `+` / `Share a request` → `showNewPostForm(context, PostCopy.prayerRequests)` ([form](#new-prayer-request--new-testimony-form-overlay)), and the same for testimonies
  - Community devotionals: `View all` → `openDevotionals()`; a devotional → `openDevotional(id)` (pushed; back returns to home)
  - <a id="give-card"></a>**Give card** → `openExternal(links.giveLink, or fallbackGiveUrl if it is missing or unparsable)`, outside the app. If the link can't be opened → toast `Error opening page`. (This replaces the old Give shell destination.)
- **Permissions/visibility:** —
- **Side effects:** none besides loading.
- **Responsive notes:** phones and tablets in portrait: one column of full-width sections. Tablets in landscape (680 px of content or more) with an active series: the series card on the left (23/40 of the width) and Life together on the right, the card as tall as Life together (or Life together laid out as tall as the card's own minimum, when it is shorter); the rest full width below. Prayer requests, testimonies, community devotionals, Featured and Past series are horizontal carousels: one card with the next peeking in on phones and beside the series card, two (prayer requests and testimonies with the third peeking in) on tablets in portrait, three across on wide tablets. On tablets the cards stay inside their column (cut off at its edges) rather than sliding over the series card or into the gutter. Their heights follow the text scale factor.

#### Featured section
- Widgets: `FeaturedContentSection` (`engage/widgets/featured_content_section.dart`) → a `FeaturedContentCard` per item (`engage/widgets/featured_content_cards.dart`), each with its item's `ScriptureCubit` provided below it.
- Hidden entirely (no header, no space) while loading, when nothing is featured now, or when it fails to load.
- Otherwise `SectionHeader(eyebrow: 'A moment to pause')`, titled `Featured verse` or `Pastor's encouragement` for a single item, else `Featured`; then:
  - one item: its card, full width;
  - several: a horizontal **carousel** that snaps card by card. Phones show one card with the next peeking in (28 px); from 640 px of width two cards sit side by side. Every card is as tall as the tallest, with the reference and Save at its foot. Below, a dot per position (the current one a longer sage pill); no dots when every card fits.
- **Featured verse card** (`FeaturedVerseCard`): a `sagePale` card with a `sageLine` border (no shadow):
  - a large pale `“` in the top-right corner (decorative)
  - the passage's verses as one text without verse numbers (serif 22, at most 4 lines, ellipsis), in the version the reader resolves (preferred, else the running series', else KJV); two placeholder bars while it loads; nothing if it fails
  - the note (`bodyMedium`, `inkSoft`, at most 2 lines), if any
- **Pastor's encouragement card** (`PastorsEncouragementCard`): an `amberPale` card with an `amberLine` border (no shadow):
  - `PastorByline`: the pastor's avatar (photo or initials, `amberLine` ring) beside `PASTOR'S ENCOURAGEMENT` (amber eyebrow) over their name; just the eyebrow when the pastor is unknown
  - the title (`headlineSmall`, at most 2 lines), then the message (`bodyMedium`, `inkSoft`, at most 3 lines)
- Both cards end with the reference as an eyebrow (sage) and the **Save** button: white `+ Save`, or sage `✓ Saved` when every verse of the passage is saved for this item; hidden until the passage loads.
- Tap a card → `openFeaturedContent(item.id)` → `/engage/featured/<id>`.
- **Save** → `ScriptureCubit.toggleSaveAll()`: saves the whole passage as one saved verse (toast `Saved <reference>`), or removes every saved verse of this item that overlaps it (toast `Removed from saved`). If one of those has a note → `showConfirmDialog('Remove saved verses', 'Your note on <references> will be deleted too.', destructive)` first. Errors: `Unable to save verses` / `Unable to remove saved verses`.

#### Current series card
- Shown when `hasActiveSeries`. Widgets: `CurrentSeriesSection` → `CurrentSeriesCard`.
- Min height 400 (520 in a tablet column under 600 px), or the min height its layout gives it if more: beside Life together on tablets it stretches to that column's height, the artwork filling it and the text staying at the foot.
- `currentSeries == null` (series loading, failed or empty) → grey placeholder, height 300, radius 16. Series errors are **not** displayed.
- Loaded → a card with the series image darkened by black@50%, radius 16, shadow, padding 24:
  - `Continue your journey with` (`bodyMedium`, white70)
  - series title (`headlineLarge`, white, max 2 lines, ellipsis)
  - progress bar (height 8): track white@30%, expected white@50%, user `wpaBlue`
  - labels `<n>% Complete` (`bodySmall`, white) and `Target: <m>%` (white70). *n* = `seriesProgress`. *m* = `EngageHomeState.expectedSeriesProgress`, computed by the cubit on load with `expectedProgress(series, now)` from `domain/bible_series/progress.dart`: the percentage of series days whose date is ≤ now, rounded up like the server's `series_progress` (`seriesPercent`).
  - white pill button `Continue Reading` → `openBibleSeries(series.id)`
  - underlined `View Past Bible Series` (white70) → `openAllBibleSeries()`

#### Past Bible Series carousel
- Shown when no series is active. Widgets: `PastSeriesSection` → `PastSeriesTile`.
- Header: `Past Bible Series` + `Show all` (`labelLarge`) → `openAllBibleSeries()`.
- `seriesStatus == success` → tiles 250 wide: image 130 high (`AppNetworkImage` with a grey placeholder, radius 15), title (`labelLarge`), date range `d MMM yyyy - d MMM yyyy` (`bodyMedium`). Tap → `openBibleSeries(id)`.
- Any other status, including failure → 3 grey placeholders (250×130).

### All Bible series
- **Route:** `/engage/series` (`Paths.allSeries`, `Routes.allSeries`). Branch 0. `ScreenRegistry.allBibleSeries()` → `BlocProvider(AllBibleSeriesCubit(..)..load())` + `AllBibleSeriesPage`.
- **Entry points:** Current series card `View Past Bible Series`; carousel `Show all`.
- **Inputs:** none.
- **State holder(s):** `AllBibleSeriesCubit` (route scope). `AllBibleSeriesState{status, series, errorMessage}`, limit 20, ordered by `start_date` descending (active and past series).
- **States → what is shown:**
  - `AppHeader`: back arrow + `Bible Series` (`headlineSmall`)
  - failure → centred `errorMessage`, e.g. `An unknown error occurred`
  - loading → `LoadingState`
  - success → a single-column list, each card centred with `ContentConstraint` (max 720). Each item is a `BibleSeriesListCard`: white, radius 16, shadow, at least `AppSizes.seriesListCardHeight` (100, scaled by the text scale) tall and growing with its text — do **not** give these cards a fixed height or aspect ratio (that overflowed on phones). Contents:
    - the image filling the left third at the card's height
    - title (`titleSmall`)
    - optional subtitle (`bodyMedium`, max 2 lines)
    - date range (`labelSmall`)
  - an empty list shows a blank area with no copy
- **User actions → methods:** back → `Navigator.maybePop`; card → `openBibleSeries(series.id)`.
- **Permissions/visibility:** admins also see invisible series. `BibleSeriesRepository.getBibleSeries` skips the `is_visible == true` filter when `ISession.currentUser.isAdmin`.
- **Navigation out:** Bible series detail.
- **Responsive notes:** the list pane of the series list/detail pair ([two-pane](#two-pane-list--detail-readiness-spec-82)).

### Bible series detail
- **Route:** `/engage/series/:seriesId` (`Paths.seriesDetail`, helper `BibleSeriesRoute(seriesId:)`). Branch 0. `ScreenRegistry.bibleSeriesDetail(route)` → `BlocProvider(BibleSeriesDetailCubit(bibleSeriesId: route.seriesId, ...)..load())` + `BibleSeriesDetailPage`.
- **Entry points:** `Continue Reading`, a past-series tile, an All Bible series card, deep link `dailyEngagementReminder`.
- **Inputs:** `seriesId: String` (path, required).
- **State holder(s):**
  - `BibleSeriesDetailCubit` (route scope; one instance per route, B7). `BibleSeriesDetailState` has:
    - `status`
    - `series` (`BibleSeries` with completion flags applied by `applyCompletions`)
    - `initialDayIndex`: today's day, or 0 if today isn't in the series
    - `errorMessage`
  - Cubit helpers: `dayStatus(day)` → `DayStatus {completed, late, neutral}`, and `isToday(day)`.
  - The cubit listens for `CompletionChanged` events for this series and calls `refreshContent(contentId)`. This replaces `.then(UpdateCompletionDetail…)`.
  - `AudioPlayerCubit` (app scope) drives the "playing" indicator.
- **States → what is shown:**
  - failure → `Error: <message>` as unstyled text, top-left inside a `SafeArea`. There is no back button; system back works. This was the same before the refactor.
  - loading → placeholder: a grey hero (35% of screen height, radius 30) with a white back `IconButton`, then 6 grey day-tab placeholders (70×108, radius 10).
  - success → a `DefaultTabController` (length = number of days, `initialIndex = initialDayIndex`). Fixed (B9): the tab controller lifecycle is now owned by `DefaultTabController`. It contains:
    - **Hero**:
      - image at 35% of screen height, bottom radius 30, shadow, with a top-down gradient from black@80% to transparent (stops 0–0.4)
      - white back `IconButton` (tooltip `Back`)
      - right-aligned white pill `Discussion` (`labelLarge`)
    - **Day tabs** (`DayTab`): a scrollable `TabBar` with no indicator and one tab per `seriesContentSnippet`.
      - Each tab is a box, 70 wide × 108 high (height scaled by text scale), radius 10, coloured by `DayStatus`: completed → `context.colors.dayCompleted` (green@25%), late → `dayLate` (amber@25%), neutral → `dayNeutral` (`grey.shade100`).
      - Inside the box, in order:
        - `•` if today
        - month `JAN…DEC` (`labelLarge`)
        - day `dd` (`headlineLarge`)
        - the status icon: `Icons.done` if completed, `Icons.edit` if draft, otherwise blank
    - **Day contents** (`_DayBody`: day intro, `ContentRow`s, `DayCompletionNote`). Tablets: a `TabBarView` with one scrolling page per day. Phones: only the selected day, inside the page's single scroll (see Scrolling below). Each `ContentRow`:
      - box: `grey.shade100`, radius 8, min height 60 (scaled)
      - content type label (`titleLarge`, e.g. `READ`)
      - `Icons.play_arrow_outlined` when `AudioPlayerCubit.state.isPlayingContent(contentId)`
      - status icon (size 18)
    - **Scrolling (phones):** one `CustomScrollView` holds the hero, the day tabs and the selected day, so the page scrolls as one and stops once the last card is on screen (it doesn't scroll at all when the day fits). Back and `Discussion` are pinned above it (`_PinnedActions`):
      - while the hero is under them, they sit in the hero's top corner on a see-through bar, and touches on the bar's empty space reach the scroll;
      - once the hero's bottom edge passes under the bar, the bar turns `paper` with a `line` hairline and blocks touches, the back button becomes `outlined`, `Discussion` gets a border, and both move to the page gutter.
    - **Scrolling (tablets):** the hero, with back and `Discussion`, stays fixed in the left column; the day tabs stay fixed and only the day's cards scroll.
- **User actions → methods / navigation:**
  - back → `Navigator.maybePop`
  - `Discussion` → `openForum(series.id)`. The series id is the forum id.
  - tap a day, or swipe sideways on the day's content (phones: a fling over 300 px/s; tablets: the `TabBarView`) → switch day
  - content row → `openContent(seriesId, contentId, contentType: seriesContentType)` → `/engage/series/<id>/content/<cid>?type=READ`. When the user returns, the row's status has already been updated through `CompletionChanged`.
- **Permissions/visibility:** day colour rules live in `dayStatusFor()` (`domain/bible_series/progress.dart`):
  - completed if any content of the day is completed
  - otherwise neutral if the day has a draft or is today
  - otherwise late if the day is in the past
  - otherwise neutral
- **Validation & messages:** —
- **Navigation out:** Forum, Series content detail.
- **Side effects:** `bible_series_viewed` is logged at the start of `load()`, when the route's cubit is created. It is logged even if loading fails.
- **Responsive notes:** the hero height is a fraction of the *screen* height. This page is the detail of All Bible series and the list for Content detail. On wide screens they are split: hero on the left, day strip and cards on the right.

### Series content detail
- **Route:** `/engage/series/:seriesId/content/:contentId`, with optional query `type` (`Paths.content`, helper `ContentRoute(seriesId:, contentId:, contentType:)`). Branch 0. `ScreenRegistry.contentDetail(route)` → `MultiBlocProvider(ContentDetailCubit(bibleSeriesId:, contentId:, ...)..load(), ScriptureCubit(source: SeriesDayScripture(seriesId:, contentId:), ...))` + `ContentDetailPage(contentType: route.contentType ?? '')`. The page calls `ScriptureCubit.load(content.scripturePassageIds)` when the content has loaded.
- **Entry points:** a content row on Bible series detail.
- **Inputs:**
  - `seriesId`, `contentId` (path, required)
  - `type` (query, optional): the header text while loading
- **State holder(s):**
  - `ContentDetailCubit` (route scope). `ContentDetailState` has:
    - `status`
    - `content` (`SeriesContent{id, contentType (upper-cased), date, title, subTitle, body}`)
    - `errorMessage`
    - `completionId` (`''` = none)
    - `isComplete`: `bool?`. `null` until loaded; `false` for drafts.
    - `responses`: `Responses`, body index → question index → `ResponseDetails{type, response}`
    - `imageUrls`, `thumbnailUrls`, `localImages`: maps keyed by body index
    - `uploads`: body index → `UploadHandle` (has a `progress` stream)
    - `actionError`
    - `effect`: `ContentDetailEffect {noResponses, savedAsDraft, uploadInProgress, actionError}`
    - `effectId`
    - `isSavingDraft`: **Save and finish later** is saving
    - getters `isUploading`, `canSaveForLater` (question content, not complete, something entered)
  - Fixed (B11): existing responses and image URLs are loaded inside `load()`, not from `build()`.
  - `ScriptureCubit` (route scope) holds the [scripture reader](#scripture-reader) state of the scripture bodies.
  - Audio bodies use the app-scope `AudioPlayerCubit`.
- **States → what is shown:**
  - Always: `AppHeader(small)` (`titleLarge`) with a back arrow and a title. The title is `content.contentType` once loaded (e.g. `REFLECT`), otherwise the `type` query.
  - loading → the header only. There is no spinner.
  - failure → `Error: <message>` below the header.
  - success → a `ListView` (horizontal padding 25, each item in a `ContentConstraint`) with the [body widgets](#content-body-catalogue) in order, then the `CompletionButton`. While verses are selected, the `VerseActionBar` is the scaffold's bottom bar (see [scripture reader](#scripture-reader)):
    - `isComplete == null` → nothing
    - `false` → grey `check_circle` (60, black87@50%, `lightGreenAccent` splash), semantics `Mark as complete`
    - `true` → green `check_circle` (`context.colors.success@80%`), semantics `Mark as incomplete`
    - below **Mark as complete**, on question content only: **Save and finish later** (light `PrimaryButton`, `bookmark_border_rounded`, key `save-for-later`), disabled until something is entered, spinner while saving
- **User actions → methods:**
  - grey check → `complete()`:
    - for content with at least one question body (`SeriesContent.isResponsePossible`):
      - no responses → effect `noResponses`
      - not every question answered (`isResponsesFilled`) → effect `savedAsDraft`, then the draft is saved
      - otherwise → marked complete and responses stored
    - for content without questions → marked complete
  - green check → `undoComplete()`
  - typing an answer → `questionChanged(bodyIndex, questionIndex, value)`. A completed item becomes incomplete.
  - image body: pick → `uploadImage(bodyIndex, ImageData)`; ✕ → `deleteImage(bodyIndex)`
  - **Save and finish later** → `saveForLater()`: saves the draft and waits for it, then the toast `Saved. You can finish it later.` and pop. If saving fails, the error toast shows and the page stays open.
  - back arrow (`Navigator.maybePop`), system back and the iOS edge swipe all go through `PopScope`. It only blocks pops (which also turns off the iOS swipe) while verses are selected or an image uploads:
    - verses selected → back only clears the selection (`ScriptureCubit.clearSelection`)
    - uploading → `requestExit()` shows effect `uploadInProgress`, and the page stays open
    - otherwise the page closes and `requestExit()` runs on the way out. For question content: responses changed since the draft was last saved (or loaded) → save a draft without waiting, and the toast `Draft saved`; unchanged → nothing is written; empty responses with an existing completion → mark incomplete.
    - Changed (Dec 2026): pops used to be always blocked (`canPop: false`), which disabled the iOS swipe; leaving saved the draft every time and said nothing.
- **Permissions/visibility:** `isOnTime(contentDate, now)` (`domain/completions/policies.dart`): a completion is on time if made on the content's UTC day or earlier.
- **Validation & messages** (effects → `showMessageDialog`):
  - **No responses found** / `Please fill out responses before completing` / `OK`
  - **Response(s) Saved as Draft** / `You can now exit this page and work on it later` / `OK`
  - **Uploading Image in Progress** / `Must wait for image to uplaod before exiting this page` / `OK` (typo preserved)
  - `actionError` → error toast with the message from `userMessageFor`, e.g. `Unable to upload image`, `Unable to start upload`, `You do not have permission to execute this operation`, `An unknown error occurred`. Storage deletes in `deleteImage` swallow their own errors.
  - Answers have no length limit (`kMaxResponseBody` is not enforced).
- **Navigation out:** pop → Bible series detail.
- **Side effects:**
  - analytics: `engagement_viewed` at the start of `load()`; `engagement_completed` after the completion document is written (before responses are written)
  - every completion, draft, incomplete, upload or delete change emits `CompletionChanged` so Bible series detail refreshes that row
  - Firestore completion/response writes; Storage uploads and deletes
- **Note:** content with an image body but no question body is not "response possible". Completing it doesn't check for an image, and leaving it doesn't save a draft. This was the same before the refactor.
- **Responsive notes:** a reading column with max width 720. It is the detail of Bible series detail.

### Featured content
- **Route:** `/engage/featured/:featuredId` (`Paths.featuredContent`, helper `FeaturedContentRoute(featuredId:)`). Branch 0. `ScreenRegistry.featuredContent(route)` → `BlocProvider(FeaturedContentDetailCubit(featuredId: route.featuredId, ...)..load())` + `FeaturedContentPage`.
- **Entry points:** a card of the home [Featured section](#featured-section); **Open reading** on a verse saved from featured content (My Notes). Works for items no longer featured.
- **Inputs:** `featuredId` (path).
- **State holder(s):** `FeaturedContentDetailCubit` (`FeaturedContentDetailState{status, content: FeaturedContent?, errorMessage}`), and its `ScriptureCubit` (source `FeaturedContentScripture(featuredContentId:)`), provided to the page once the item loads. The reader works exactly as on a series day, except:
  - the version without a preference is the running series' `scripture_bible_id`, else KJV (`kFallbackBibleId`); the version picker's "Series version" row appears only when a series is running;
  - saved verses are this item's (`featured_content_id`), and new ones are saved to it.
- **States → what is shown:**
  - loading → `AppHeader('Featured')` + `LoadingState`
  - failure → `AppHeader` + `ErrorState(errorMessage)` with Retry (`This is no longer available` for a missing item)
  - loaded, one reading column (max 720):
    - a **featured verse**: `AppHeader(eyebrow: 'A moment to pause', title: 'Featured verse', small)`; the passage in the Bible reader (`ScriptureBodyView`: BIBLE READER toolbar with the version pill, the tap hint, the passage with verse numbers, highlights and note icons, copyright); then the note, if any, in a `sagePale` card under the eyebrow `Note` (selectable text)
    - a **pastor's encouragement**: `AppHeader(eyebrow: "Pastor's encouragement", title: <title>, small)`; the pastor's avatar (44) and name, if known; the full message (serif 19, selectable); then the passage in the Bible reader
    - `VerseActionBar` at the bottom while verses are selected (Note, Save/Unsave, Compare, Copy)
- **User actions:** as in the reader of [Series content detail](#series-content-detail): tap verses to select, version pill → picker, Note / Save / Compare / Copy, tap a note icon to open the note. Back (header, system or the iOS edge swipe) first clears a selection, then pops; the `PopScope` only blocks pops while verses are selected.
- **Side effects:** reader toasts (`Saved <reference>`, `Note saved`, …). Saves here and on the home card update each other (`SavedVerseChanged` / `SavedVerseDeleted`).
- **Responsive notes:** the same centred reading column on every width.

### New prayer request / New testimony form (overlay)
- **Presentation:** still an **overlay**, not a route.
  - `showNewPostForm(context, copy)` (`features/community_posts/new_post_form.dart`) calls `showOverlayForm` (`foundation/feedback/overlay_form.dart`). That inserts an `OverlayEntry` into the nearest `Overlay`, which is the current branch navigator's, so the navigation bar stays visible.
  - The form's cubit owns all validation and submission. A rebuild may therefore present it as a route, bottom sheet or dialog (spec §7).
  - This is one of the two remaining `overlay.insert` sites (see the [index](#route--overlay-index)).
- **Entry points:** the `+` and `Share a request` / `Share a testimony` of the home Life together subsections; `Share` in the Community tab's Prayer / Testimonies sections.
- **Inputs:** `PostCopy` (decides the kind).
- **State holder(s):**
  - `NewPostCubit<T>`: `NewPrayerRequestCubit` or `NewTestimonyCubit`. A new one is created each time the form opens by the app-scope `NewPostCubitFactory` (a `RepositoryProvider` in `App`). It is provided by a `BlocProvider` inside the overlay entry, so it is closed when the entry is removed.
  - `NewPostState` has `body` (trimmed by the validator), `bodyError` (`''` = valid), `isAnonymous`, `status` (`FormStatus`), `errorMessage`, and getter `isValid` (no error and `body` non-empty).
- **States → what is shown:** an `OverlayFormCard`:
  - fades in over 700 ms (`fastOutSlowIn`) above a transparent backdrop that dismisses on tap
  - white card: margin 16, padding 16, radius 16, shadow `grey.shade400` blur 18, top-aligned, max width 720
  - contents:
    - an autofocused multiline `TextField`: hint `Prayer Request` / `Testimony`, input style, hint colour `grey.shade300`. It stops at 500 characters (`maxLength` = `PostCopy.maxBodyLength`; pasted text is cut there) and shows `n/500` under it from 400 (`nearLimitCounter(within: 100)`, `design_system/components/input_counter.dart`)
    - `bodyError` in 12 pt `context.colors.error@80%`
    - `RoundCheckbox` (18 px; `wpaBlue@65%` with a white check when on) + `Anonymous`
    - `CANCEL` (secondary grey pill) and `POST` (primary pill, `wpaBlue@75%`; @25% when disabled)
- **User actions → methods:**
  - typing → `bodyChanged(v)`
  - checkbox → `anonymousChanged(bool)`
  - `POST` (enabled iff `isValid`) → closes the overlay **first**, then awaits `submit()`. The result toast is shown on the context that opened the form, if it is still mounted:
    - success → info `Prayer request submitted for review` / `Testimony submitted for review`
    - failure → error `Unable to add prayer request.` / `Unable to add testimony.`
  - `CANCEL` or tapping the backdrop → close. The text is discarded with no confirmation.
- **Validation & messages:**
  - `500 character limit exceeded` when the trimmed body is over 500 characters (`kMaxPrayerRequestBody` / `kMaxTestimonyBody`; at most 500). The field's limit counts characters as shown; the validator counts UTF-16 code units, so only text with many emoji near the limit can still get this message
  - `Unknown Error.` for an unexpected validator error
  - an empty body shows no message; `POST` is just disabled
  - `kPrayerRequestPerUserLimit` / `kTestimoniesPerUserLimit` are not enforced
- **Navigation out:** none.
- **Side effects:**
  - analytics `prayer_request_created` / `testimony_created`
  - `PostCreated` inserts the new post at the top of **Mine** (prayer requests / testimonies) once the Community tab's cubit exists
  - new posts are unapproved: they show `Pending` and don't appear in All
- Fixed (B12): there are no lifecycle hooks with broken signatures any more, and focus comes from `autofocus`, not `requestFocus` in `build()`.
- **Responsive notes:** card max width 720. A centred dialog (~560) is a candidate on wide screens.

### Forum (thread list)
- **Route:** `/engage/forums/:forumId` (`Paths.forum`, helper `ForumRoute(forumId:)`). Branch 0. `ScreenRegistry.forum(route)` → `BlocProvider(ForumCubit(forumId:, ...)..load())` + `ForumPage`.
- **Entry points:** Bible series detail → `Discussion` (`forumId` = series id).
- **Inputs:** `forumId: String` (path, required). The old untyped `title` argument no longer exists.
- **State holder(s):** `ForumCubit` (route scope). `ForumState` has:
  - `status`
  - `forum` (`Forum{id, title, isFrozen, isReadOnly}`, loaded but **not displayed**)
  - `threads`: live stream, newest first
  - `followedThreadIds`: from notification settings; optional
  - `isAdmin`
  - `errorMessage`
  - `message`, `messageId` (snackbar)

  The cubit listens for `ThreadFollowChanged`, which replaces the old `.then(NotificationSettingsRequested)` bell refresh.
- **States → what is shown:**
  - `AppHeader`: back + `Forum` (always this text) + `AddCircleButton` (semantics `New thread`)
  - failure → centred `Error: <message>`
  - not yet success → `CircularProgressIndicator`
  - success, empty → `EmptyState` `No discussions yet. Start one!`
  - success → `ThreadCard`s (`AppCard`, radius 8, each in a `ContentConstraint`), each showing:
    - avatar 30, `authorName` (`titleSmall`) and date `yyyy-MM-dd` (local, `labelSmall`)
    - `Icons.visibility_off` (`grey.shade600`, semantics `Hidden`) if `thread.isHidden`
    - `Icons.notifications_active` (`wpaBlue`, semantics `Following`) if followed
    - title (`titleMedium`)
    - right-aligned `Icons.comment` + `<n> Comments` (`bodySmall`; plural even for 1)
- **User actions → methods:**
  - back → `maybePop`
  - `+` → [thread form](#thread-form-overlay); its `onSave(title, comment)` calls `cubit.createThread(title, comment: comment)`:
    - no user → snackbar `You must be signed in to create a thread.`
    - otherwise the thread is created, then the first comment is added (when the trimmed comment is not blank), then the thread is **auto-followed** (bell shown, `ThreadFollowChanged` emitted)
    - the comment fails → the thread stays; snackbar `Your thread was posted, but its first comment wasn't. Open the thread to add it.`
    - other errors → snackbar with `userMessageFor` text
  - card → `openThread(forumId:, threadId:)`
- **Permissions/visibility:** hidden threads are listed for everyone. The repository doesn't filter them (unchanged behaviour), and the hidden marker is also shown to everyone. **[DEFECT]** inconsistency: `ForumState.isAdmin` is documented as "Admins see the hidden-thread marker" but nothing uses it for that. See [Open issues](#open-issues-summary).
- **Navigation out:** Thread detail.
- **Side effects:** Firestore writes (see FEATURES.md → Forum). The written data is unchanged.
- **Responsive notes:** the list pane of the forum list/detail pair.

### Thread form (overlay)
- **Presentation:** `showThreadForm(context, {initialTitle, saveLabel = 'POST', required ThreadFormSave onSave})` (`features/forum/thread_form.dart`) → `showOverlayForm`. It is the same `OverlayFormCard` visual as the new-post form.
- **Entry points:** Forum `+` (create, `POST`); Thread detail menu `EDIT THREAD` (`SAVE`, prefilled with the current title).
- **Inputs:** `initialTitle?`, `saveLabel` (`POST` | `SAVE`), `onSave(String title, String comment)` (`ThreadFormSave`).
- **State holder(s):** none. `ThreadForm` is a `StatefulWidget` that keeps only its `TextEditingController`s, which are purely visual state. Submission goes to `ForumCubit.createThread` or `ThreadCubit.updateTitle`.
- **States → what is shown:** an autofocused multiline field (hint `Thread Title`) with a `n/120` counter under it; for a new thread only, a second field (hint `First comment (optional)`, 3 to 8 lines, sentence capitalisation, at most 2000 characters like any comment, with the counter only in the last 200); and the buttons `CANCEL` / `POST`|`SAVE`. Typing stops at 120 characters (`kMaxThreadTitleLength`). The save button is disabled while the trimmed text is empty or longer than 120 characters (an older, longer title being edited shows the field in error until shortened).
- **User actions:** save → closes the overlay, then `onSave(title, comment)` with the **raw** (untrimmed) title and comment (`''` when editing). Cancel or backdrop → close.
- **Validation & messages:** a non-blank title of at most 120 characters is required; the first comment is optional.
- Fixed (B12): the `dispose` signature is correct; no focus calls happen in `build()`.

### Thread detail
- **Route:** `/engage/forums/:forumId/threads/:threadId`, with an optional query `comment` (`Paths.thread`, helper `ThreadDetailRoute(forumId:, threadId:, focusCommentId:)`). Branch 0. `ScreenRegistry.threadDetail(route)` → `BlocProvider(ThreadCubit(forumId:, threadId:, ...)..load())` + `ThreadDetailPage(focusCommentId: route.focusCommentId)`.
- **Entry points:** a Forum thread card; deep links `newForumThread`, `newForumComment`, `forumCommentReply` and `forumCommentLike` (focus = the payload's `commentId`).
- **Inputs:** `forumId`, `threadId` (path, required); `comment` (query, optional) → `focusCommentId`.
- **State holder(s):**
  - `ThreadCubit` (route scope). `ThreadState` has:
    - `status`
    - `thread` (`ForumThread?`, live)
    - `comments` (live, server order, oldest first)
    - `collapsedIds`
    - `isFollowing`: `bool?`; `null` until notification settings load, and stays `null` if they can't be loaded
    - `replyTo`, `editing` (`Comment?`)
    - `user` (`LocalUser?` from `ISession` when the cubit is created)
    - `errorMessage`
    - `message`, `messageId` (snackbar)
    - `closeRequested`
  - `ThreadState` getters:
    - `visibleComments`: `threadedComments()`, i.e. each parent followed by its replies, replies of collapsed parents hidden, de-duplicated
    - `hasReplies(id)`
    - `title` (`Thread` until loaded)
    - `isFrozen`, `isHidden`
    - `canComment` (`!isFrozen`)
    - `canModerate` (`canModerateThreads(user)`)
  - Cubit getters: `canEditThread` and `permissionsFor(comment)` → `CommentPermissions{canEdit, canDelete, canReply, isLiked}`.
  - Widget-local visual state: the input `TextEditingController`, a `FocusNode`, an `ItemScrollController`, and a "focus done" flag.
- **States → what is shown:**
  - Header: `AppHeader(small)` with the thread title, plus `Icons.visibility_off` (grey, semantics `Hidden`) if hidden, plus the `ThreadMenu` (`…`). The menu appears only when `status` is success, `user != null`, and at least one menu item applies.
  - Comments area:
    - failure → `Error: <message>`
    - not success → spinner
    - no visible comments → `No comments yet. Be the first!`
    - otherwise a `ScrollablePositionedList` of `CommentTile`s (each in a `ContentConstraint`); replies are indented 32 px
  - Each `CommentTile` (`AppCard`; background `wpaBlue` alpha 25 while it is the reply target, otherwise `grey.shade100`) shows:
    - avatar 24
    - author name (`titleSmall`, ellipsis)
    - relative time (`labelSmall`, e.g. `5 minutes ago`)
    - `…` menu
    - the body, or `[deleted]`
    - a like `IconButton` (`thumb_up` blue if liked, `thumb_up_alt_outlined` otherwise; tooltip `Like`/`Unlike`) + like count (`bodySmall`)
    - `Reply` if `canReply && canComment`
    - `Hide Replies` / `Show Replies` if the comment has replies
  - Bottom area (success only):
    - if `canComment` → `CommentInputArea`, pinned and max 720 wide:
      - `Replying to <name>` banner (`grey.shade100`, ✕ → `cancelReply()`)
      - `Editing Comment` banner (orange@10%, border orange@30%, bold `orange[800]` text; ✕ → `cancelEdit()` + clears the field + unfocuses)
      - a rounded `TextField` (radius 20; `grey.shade300` border, black when focused) with hint `Edit your comment...` while editing, otherwise `Write a comment...`, plus a send `IconButton`. Typing stops at 2000 characters (`kMaxCommentLength`). From 1800 characters a `n/2000` counter shows under the field (in its own row, so the send button stays level with the field), red when over the limit (only possible for an older comment being edited)
    - if frozen → `This thread is read-only.` (grey)
- **User actions → methods:**
  - **Thread menu:**
    - `EDIT THREAD` (`Icons.edit`; if `canEditThread`) → thread form prefilled, `SAVE` → `updateTitle(title)`
    - `FREEZE THREAD` / `UNFREEZE THREAD` (`Icons.ac_unit`; if `canModerate`) → `setFrozen(!isFrozen)`
    - `HIDE THREAD` / `UNHIDE THREAD` (`visibility_off` / `visibility`; if `canModerate`) → `setHidden(!isHidden)`. This sets `closeRequested`, and the page then calls `maybePop()`.
    - `FOLLOW THREAD` / `UNFOLLOW THREAD` (`notifications_active` / `notifications_off`; if `isFollowing != null`) → `setFollowing(!isFollowing)`. It is optimistic and shows snackbar `Thread followed` / `Thread unfollowed`. On failure the change is reverted and the snackbar shows `Unable to follow thread` / `Unable to unfollow thread`. On success `ThreadFollowChanged` updates the forum list bell.
  - **Comment menu:**
    - `REPORT` (`Icons.error`, always) → `report(comment)`: snackbar `Reported` immediately, then `reportComment(…, 'User Report')`
    - `DELETE` (if `canDelete`) → `delete(comment)`
    - `EDIT` (if `canEdit`) → `startEdit(comment)`. A listener fills the input with the comment body and focuses it.
  - like / unlike → `toggleLike(comment)`. With no user → snackbar `You need to sign in to like comments`.
  - `Reply` → `startReply(comment)`: sets the reply target, cancels editing, and expands that parent. A listener focuses the input. The list does not scroll.
  - `Hide Replies` / `Show Replies` → `toggleReplies(commentId)`
  - send → ignored if the text is empty or over 2000 characters (`fitsInComment`; an older comment being edited must be shortened first). Otherwise the input is cleared and unfocused, then `submit(text)`: `updateComment` when editing, else `addComment` with `parentId = replyTo?.id`.
  - errors from any write → snackbar with `userMessageFor` text. Fixed: these used to be swallowed.
  - back → `maybePop`
- **Permissions/visibility rules** (`domain/forum/policies.dart`, exposed through the cubit with `now` from the cubit's clock). Fixed (§7): these used to be decided in the widget.
  - edit thread: `canEditThread`, i.e. the author and less than 15 whole minutes since creation (`kForumEditWindow`)
  - freeze/hide: `canModerateThreads(user)`, i.e. `isAdmin`
  - follow/unfollow: notification settings have loaded (`isFollowing != null`)
  - delete comment: `canDeleteComment`, i.e. the author and not deleted
  - edit comment: `canEditComment`, i.e. `canDeleteComment` and less than 15 minutes
  - reply: `canReplyTo`, i.e. a top-level comment that isn't deleted
  - report: always
  - comment at all: `canComment`, i.e. the thread isn't frozen
- **Validation & messages:** an empty send is ignored. The text is not trimmed, so whitespace-only comments are sent. There is no length limit.
- **Navigation out:** back; hiding or unhiding closes the screen.
- **Side effects:**
  - Firestore writes
  - focus jump: once `focusCommentId` appears in `visibleComments`, `jumpTo(index)` runs once (post-frame)
- **Responsive notes:** the detail pane of the forum list/detail pair. The composer is pinned at the bottom.

---

## Community branch

All routes below are children of `/community` in branch 1. The tab brings together **challenge groups** (business rules: [`FEATURES.md`](FEATURES.md) §13, schema: `docs/firestore/challenge_groups.md`), **prayer requests**, **testimonies** and **devotionals**, one section at a time.

### Community
- **Route:** `/community` with an optional `section` (`prayer`, `testimonies` or `devotionals`; missing or unknown = groups) and, for prayer requests and testimonies, `tab` (`mine` / `closed`): `CommunityRoute(section:, tab:)`. `ScreenRegistry.community(route)` → a `MultiBlocProvider` of every section's cubits (`CommunityCubit`; the [prayer request](#prayer-requests) and [testimony](#testimonies) list cubits; `DevotionalsCubit`), each created when first read with `..load()` → `CommunityPage(section: route.section, postsTab: route.tab)`. Changing the section or tab only changes the query, so the page and its cubits stay (verified in `app_router_test`).
- **Entry points:** the Community tab (it keeps the last section); home Life together; notifications `challengeGroupInvite` and `challengeGroupJoinPrompt` (groups), group notifications without a `groupId`, and the prayer request / testimony notifications.
- **Layout:** `PageHeading('Community')`, then the section switcher (`CommunitySectionSwitcher`, `community_sections.dart`): a white card of `Groups` (`Icons.groups_outlined`), `Prayer` (`PrayingHandsIcon`), `Testimonies` (`PraiseHandsIcon`), `Devotionals` (`auto_stories`; only for users with the `devotionals` feature, otherwise three options and `?section=devotionals` shows Groups), two by two below 560 wide (a short last row keeps the grid) and in one row from 560, the selected one filled sage (semantics: selected button). Tapping another → `openCommunity(section:)` (a `go`, not a push). Below it the section, all in one page scroll; each section and tab starts at the top. Sections: Groups (below), [Prayer requests](#prayer-requests), [Testimonies](#testimonies), [Devotionals](#devotionals).
- **State holder (Groups):** `CommunityCubit` (`..load()`, read by the page's listeners even on other sections). `CommunityState{userId, isAdmin, status, groups, errorMessage, invites, pendingInviteIds, message, messageKind, messageId, openGroupId, openGroupEffectId}`; `inviteFor(group)`. Public groups aren't loaded here (see [Find a group](#find-a-group)).
- **States → what is shown (Groups):** the **Challenge Groups** section:
  - title, the muted line `Go through the series together. See how your group is doing and nudge anyone who could use encouragement.`, and the buttons `Create group` (`Icons.add`) and `Join with code` (`Icons.vpn_key_outlined`).
  - **Invites** (only when `invites` is non-empty): one `InviteCard` per group: name, `<invitedByName> invited you · N member(s)`, `Decline` and `Accept` (both disabled while that invite is in `pendingInviteIds`).
  - **My groups:** loading → two `GroupCardSkeleton` placeholders (key `groups-skeleton`) until both the groups and the invites have arrived (an invites error counts as arrived), so the Invites section never pushes the groups down; failure → `ErrorState(errorMessage)`; empty → `You're not in a challenge group yet. Create one and invite others, or join with a code.`; otherwise a `GroupCard` per group (name, `N member(s)` and `· Public` for public groups, up to 4 overlapping avatars, chevron).
  - **Public groups:** a tappable card (`find-group-link`): travel_explore icon tile, `Find a group`, `Browse and join public groups anyone can join.`, arrow → `openFindGroups()` ([Find a group](#find-a-group)).
- **User actions → methods:**
  - `Create group` → [Create group sheet](#create-group--join-with-code-sheets) → `createGroup(name:, description:, isPublic:)`.
  - `Join with code` → [Join with code sheet](#create-group--join-with-code-sheets) → `joinWithCode(code)`.
  - `GroupCard` → `openChallengeGroup(group.id)`.
  - `Accept` → `acceptInvite(group)`; `Decline` → `showConfirmDialog('Decline invite', 'Decline the invite to <name>?')` → `declineInvite(group)`.
  - `Find a group` card → `openFindGroups()`.
- **Side effects:** `messageId` → `AppToast.info`/`error` by `messageKind`: `Group created`, `You joined <name>`, `Invite declined`, or the error (`Unable to accept invite` / `Unable to decline invite` fallbacks, or the repository's message such as `This group is full`, `This invite is no longer available`). `openGroupEffectId` → `openChallengeGroup(openGroupId)` (after create or join with code).
- **Responsive notes:** content max 1080 wide; group cards in two masonry columns from 320 each.

### Prayer requests
A section of the [Community](#community) tab. One generic widget, `PostsSection<T>` (`features/community_posts/posts_section.dart`), serves both prayer requests and testimonies. All copy that differs between them comes from `PostCopy` (`features/community_posts/post_copy.dart`).

- **Route:** `/community?section=prayer` with an optional `tab`: `mine` or `closed` (a missing or unknown value means `all`); `CommunityRoute(section: CommunitySection.prayer, tab:)`. The former `/engage/prayer-requests?tab=` redirects there. The cubits come from `ScreenRegistry.community(route)` (created when first read, each `..load()`; they share one `PrayerRequestActions`):
  - `AllPrayerRequestsCubit`, provided as `AllPostsCubit<PrayerRequest>`
  - `MyPrayerRequestsCubit`, provided as `MyPostsCubit<PrayerRequest>`
  - `MyAnsweredPrayerRequestsCubit`, provided as `MyClosedPostsCubit<PrayerRequest>`

  `CommunityPage` shows `PostsSection<PrayerRequest>(copy: PostCopy.prayerRequests, tab: route.tab, header: [heading, switcher], onTabSelected: openPrayerRequests(tab:))`.
- **Entry points:**
  - the Community switcher (`Prayer`); home Life together (`View all`, a request card)
  - deep links `newPrayerRequest` (all) and `prayerRequestPrayed` (mine)
- **Inputs:** `tab: PostsTab {all, mine, closed}` (query, optional). The tab is part of the location: tapping a tab calls `openPrayerRequests(tab:)`.
- **State holder(s):** the three cubits above (Community tab scope, so their lists stay while switching sections and tabs). One `PostListState<T>` per tab:
  - `status`
  - `posts`
  - `isEndOfList`, `isLoadingMore`
  - `reactingIds` (posts with a pray request in flight)
  - `errorMessage`
  - `message`, `messageKind` (`PostListMessageKind {info, error}`), `messageId`

  `AllPostsCubit` pages 15 posts at a time (`defaultPageSize`, a fixed size that replaces the old screen-height calculation) and has `loadMore()` and `react(id)`.

  Cross-screen updates arrive over `AppEventBus`. Fixed: card actions and the form no longer go through a different bloc.
  - every tab: `PostDeleted` → the post is removed
  - All: `PostReported` and `PostClosed` → removed; `PostReacted` → marked as prayed
  - My open: `PostCreated` → inserted at the top; `PostClosed` → removed
  - My answered: `PostClosed` → inserted at the top
- **States → what is shown:** one page scroll (pull to refresh → that tab's `refresh()`) with the Community heading and switcher, then:
  - on All and Mine, the share prompt: eyebrow `Your church family`, `How can we pray with you?`, `Share` (`Icons.add`)
  - `SegmentedTabs`: `All`, `Mine`, `Answered`
  - the tab's list:
    - loading → spinner. The status only becomes loading when the list is empty, so a refresh doesn't show it.
    - failure → `Unable to load prayer requests.` + `Retry` (→ `load()`)
    - empty → a card with `No prayer requests right now. Share what is on your heart and your church family will pray with you.` (All), `You don't have any open prayer requests.` (Mine) or `No answered prayers yet. When God answers one of your requests, mark it as answered and it will be kept here.` (Answered)
    - otherwise [post cards](#post-card), two columns from about 620 wide (`AdaptiveWrapGrid(maxColumns: 2)`, masonry: each card goes under the shorter column, so a short card beside a long one leaves no gap)
  - All: within 200 px of the end of the page → `loadMore()`, with a spinner under the cards while it loads.
- **User actions → methods:**
  - `Share` → `showNewPostForm(context, PostCopy.prayerRequests)`
  - a tab → `openPrayerRequests(tab:)`
  - pull to refresh → `refresh()` on that tab's cubit
  - card menu → `deletePost(id)` / `closePost(id)` / `reportPost(id)` on that tab's cubit
  - `PRAY` → `AllPostsCubit.react(id)`
- **Permissions/visibility:** `isMine`, `isClosed` (= `isAnswered`), `isApproved` and `isAnonymous` come from the entity (computed by the repository/DTO). Menu items are listed below. Anonymous posts show `Anonymous` and no photo.
- **Validation & messages:** toasts, via the `messageId` listener:
  - info: `Prayer Request has been reported` (report from the All tab)
  - error:
    - `Unable to delete prayer request`
    - `Unable to close prayer request`
    - `Unable to report prayer request`
    - `You already reported this prayer request`
    - `Unable to complete request.` (pray)
    - the load-more error message (`userMessageFor`)
- **Navigation out:** the switcher.
- **Side effects:** analytics are logged after each successful action (see the [analytics map](#analytics--screen-map)). Reporting also un-approves the post on the server.
- **Responsive notes:** content max 1080 wide; cards in two masonry columns from about 620. There is no detail screen.

#### Post card
- `PostCard`: `AppCard` (`grey.shade100`, radius 8, soft shadow) containing:
  - avatar 30 px (`AppAvatar`; a placeholder if anonymous or there's no thumbnail)
  - name: `Anonymous` or `<First> <Last>` (`labelLarge`)
  - date `07 NOV, 2026` (`labelSmall`, `DateFormats.readableDate`)
  - `…` menu (`Icons.more_horiz`)
  - body (`bodyMedium`)
  - a trailing widget at the bottom right
- The kind icon (`postKindIcon(copy)`, `post_card.dart`) is drawn praying hands for prayer requests and raised (praise) hands for testimonies (`PrayingHandsIcon` / `PraiseHandsIcon`, `design_system/components/hand_icons.dart`; Material Icons has neither). It shows on the kind badge (14 px), the `PRAY` / `AMEN` button and the reaction line, the new post form, the empty states, the Community switcher, the home headings and the admin queue tiles.
- Trailing widget:
  - **All tab:** `ReactButton`: `PRAY` (`cardGrey` pill) → `...` (black87) while the id is in `reactingIds` → `PRAYED!` (black54, not tappable) once `hasReacted`. The PRAY button also appears on your own posts.
  - **My open / My answered tabs:** `ReactionIndicator`: `Pending` (`context.colors.warning@80%`) if not approved, otherwise `Prayed by N other(s)` (`Prayed by 1 other` / `Prayed by 3 others`).
- Menu (`PopupMenuButton`):
  - mine → `DELETE` (`Icons.delete`), plus `PRAYER ANSWERED` (`Icons.check`) if not closed
  - others → `REPORT AS INAPPROPRIATE` (`Icons.error`)
  - There is **no confirmation dialog** for delete, close or report.

### Testimonies
- **Route:** `/community?section=testimonies` with an optional `tab` (`CommunityRoute(section: CommunitySection.testimonies, tab:)`); the former `/engage/testimonies?tab=` redirects there. Cubits from `ScreenRegistry.community(route)`: `AllTestimoniesCubit`, `MyTestimoniesCubit` and `MyArchivedTestimoniesCubit` (provided as `AllPostsCubit` / `MyPostsCubit` / `MyClosedPostsCubit<Testimony>`, sharing one `TestimonyActions`); `PostsSection<Testimony>(copy: PostCopy.testimonies, …, onTabSelected: openTestimonies(tab:))`.
- **Entry points:** the Community switcher (`Testimonies`); home Life together; deep links `newTestimony` (all) and `testimonyPraised` (mine).
- Identical to [Prayer requests](#prayer-requests) except:
  - share prompt `Where have you seen God at work?`; tabs `All`, `Mine`, `Archived`
  - load error `Unable to load Testimonies.`
  - empty: `No testimonies yet. Share where you have seen God at work and celebrate it together.` (All), `You haven't shared a testimony yet.` (Mine), `No archived testimonies.` (Archived)
  - action `AMEN` → `...` → `PRAISED!`; indicator `Praised by N other(s)` / `Pending`
  - menu `DELETE`, `ARCHIVE` (mine, not archived), `REPORT AS INAPPROPRIATE` (others)
  - toasts:
    - info `Testimony has been reported`
    - errors `Unable to delete testimony`, `Unable to close testimony`, `Unable to report testimony`, `You already reported this testimony`, `Unable to complete request.`
  - analytics `amen_testimony`, `testimony_reported`, `testimony_deleted`, `testimony_answered` (archive)

### Devotionals
A section of the [Community](#community) tab: reflections written by people in the church and approved for everyone (schema: [`docs/firestore/devotionals.md`](../firestore/devotionals.md)). Reading only: submitting one for review is not built yet.
- **Route:** `/community?section=devotionals` (`CommunityRoute(section: CommunitySection.devotionals)`). `DevotionalsCubit(devotionalsRepository:)` from `ScreenRegistry.community(route)` (10 per page, `..load()`).
- **Entry points:** the Community switcher (`Devotionals`); home Community devotionals `View all`.
- **State holder:** `DevotionalsCubit` (`application/devotionals/devotionals_cubit.dart`): `DevotionalsState{status, items: List<Devotional>, isEndOfList, isLoadingMore, errorMessage}`; `load()` (a failed reload keeps the items), `loadMore()` (a failure keeps what is shown).
- **States → what is shown** (`DevotionalsSection`, `features/devotionals/devotionals_section.dart`): one page scroll (pull to refresh → `load()`) with the Community heading and switcher, then:
  - a dark hero: book badge (amber), eyebrow `Written by your community`, `Devotionals for the journey`, `Reflections from your church family to read, pray through and carry with you.`
  - eyebrow `Latest devotionals`, title `Pause, read, reflect`
  - loading → spinner; failure → the error (`Unable to load devotionals` fallback) + `Retry`; none → `No devotionals yet. Reflections from your church family will appear here once they are published.`
  - otherwise a `DevotionalCard` per devotional, newest first, in two masonry columns from about 620 wide: the writer (`AppAvatar` 40, `COMMUNITY DEVOTIONAL` over their name; just a book tile and the label when unknown), the title (`headlineSmall`, 3 lines), the reference (sage eyebrow), a divider and `Read devotional ›`; a soft sage circle in the top corner. Semantics: `Read devotional: <title>, by <writer>, <reference>`.
  - within 200 px of the end → `loadMore()`, with a spinner while it loads.
- **User actions → methods:** a card → `openDevotional(id)` (pushes the [Devotional](#devotional) screen).

### Devotional
- **Route:** `/community/devotionals/:devotionalId` (`DevotionalRoute(devotionalId:)`, `Paths.devotional`), branch 1. `ScreenRegistry.devotional(route)` → `FeatureGate(Feature.devotionals)` around `DevotionalDetailCubit(devotionalId:, devotionalsRepository:)..load()` + `DevotionalPage`. Without the feature: `UnavailablePage` (header `Devotional` with back, `Devotionals are not available yet.`), and nothing is read; while the flags are first read: `LoadingPage`.
- **Entry points:** a devotional card in the Community tab or on home (pushed from either; back returns there).
- **State holder:** `DevotionalDetailCubit`: `DevotionalDetailState{status, devotional, errorMessage}`.
- **States → what is shown:** `AppHeader(small)` with back, eyebrow `Community devotional` and the title (`Devotional` until loaded); then loading → `LoadingState`; failure → `ErrorState` (`This devotional is no longer available` when it is missing or not approved; fallback `Unable to load this devotional`) + `Retry`; loaded → one reading column (max 720): the writer (avatar 44, name, `20 NOV, 2026`), the reference (sage eyebrow), then the reflection as `SelectableText` (reading style, 19 / 1.6).
- **Side effects:** none.

### Create group / Join with code sheets
- **Widgets** (modal bottom sheets, `group_forms.dart`): `GroupDetailsFormSheet` (`showCreateGroupSheet`, `showEditGroupSheet`) and `GroupTextFormSheet` (`showJoinGroupSheet`). Both validate live, show `Cancel` and a filled submit button (spinner while submitting). `onSubmit` returns an error message (shown in the sheet, which stays open) or `null` (the sheet closes).
- **Create / Edit group:** title `Create a challenge group` (intro `You can invite people next, or share the group code.`, button `Create`) or `Edit group` (prefilled, button `Save`). Fields: `Group name` (max 40; `Enter a group name` / `Use at most 40 characters`, shown only after typing; submit disabled while blank), `Description (optional)` (hint `Who is it for? When do you read?`, max 200, `Use at most 200 characters`), and a `Public group` switch (off by default) whose subtitle reads `Anyone can find and join it in "Find a group". Its members' names and photos are visible to everyone.` when on, `Only people you invite or who have the code can join.` when off.
- **Join:** title `Join a challenge group`, `Enter the 6-character code a group member shared with you.`, label `Group code`, letters/digits/space/dash only, button `Join` (enabled once `CommunityCubit.isCompleteCode`). A complete code outside the alphabet → `Group codes are 6 letters and numbers`. Server errors: `No group has that code. Check it and try again.`, `This group is full`.

### Find a group
- **Route:** `/community/find-group` (`Routes.findGroups`) → `ScreenRegistry.findGroups()` → `FindGroupsCubit(..load())` → `FindGroupsPage`. Created each time it opens, so the list is always fresh.
- **Entry points:** the `Find a group` card on the Community tab's Groups section.
- **State holder:** `FindGroupsCubit`. `FindGroupsState{userId, isAdmin, query, status, groups, errorMessage, joiningIds, message, messageIsError, messageId, openGroupId, openGroupEffectId}`; `isSearching`, `statusOf(group)` → `PublicGroupStatus{joinable, joining, joined, full}`.
- **Layout:** `AppHeader(eyebrow: 'Discover', title: 'Find a group')`; in a `PageScrollView` with pull to refresh (→ `load`): `Public groups anyone can join. Join one to go through the series together.`, a search field (`find-group-search`, `Search by name or description`, 300 ms debounce → `queryChanged`), then: failure → `ErrorState` (`Unable to load groups` or the error) with **Retry** (→ `load`); loading with nothing shown yet → spinner (the last results stay while a new search runs); none → `No public groups yet. Create one and make it public.` / `No public groups match your search.`; otherwise a `PublicGroupCard` per group (two columns from 640 wide): name, description (3 lines), small avatars, `N member(s)`, and by `statusOf`: `Join` (→ `join`), a spinner while joining, `Open` (member → `openChallengeGroup`) or a disabled `Full`. Admins also get `View` on groups they aren't in → `openChallengeGroup` (moderation happens on the group page; there is no delete on the cards).
- **Side effects:** `messageId` → `AppToast.info`/`error` by `messageIsError`: `You joined <name>`, `Unable to join group`, or the repository's message (e.g. `This group is full`). `openGroupEffectId` → `openChallengeGroup(openGroupId)` after joining (back returns here; the list reloads to show `Open`).

### Challenge group
- **Route:** `/community/groups/:groupId` (`ChallengeGroupRoute(groupId:)`) → `ScreenRegistry.challengeGroup(r)` → `ChallengeGroupPage`.
- **Entry points:** `GroupCard`; Find a group `Open` / `View` (admins, public groups they aren't in: moderator view with an amber note, ⋯ menu limited to Copy group code and Delete group); after creating or joining; notifications `challengeGroupNudge`, `challengeGroupOwnerAdded` and `challengeGroupSeriesStarted`.
- **State holder:** `ChallengeGroupCubit` (route scope). `ChallengeGroupState{userId, status, group, errorMessage, progress (uid → 0-100), progressFailedIds, progressSettled, activeSeries: ActiveSeries{loading, active, none, unknown}, target: SeriesTarget?, nudgingIds, nudgedIds, updatingIds, isLeaving, message, messageKind, messageId, leftEffectId}`; derived `isOwner`, `needsSuccessor`, `successorCandidates`, `rows: List<GroupMemberRow{member, isMe, progress?, pace?, daysBehind, canNudge, isNudging, wasNudged, isOwner, canRemove, canMakeOwner, isUpdating}>` (progress desc, unknown last, then name), `showsProgress` (`active` or `unknown`; not while loading or when no series is active) and `canInvite` (open seats, not leaving).
- **States → what is shown:** `AppHeader(group name, trailing: ⋮ menu)`:
  - loading → a skeleton of the screen (key `group-skeleton`: hero placeholders and three member rows); failure → `ErrorState`: `This group no longer exists`, `You are not a member of this group`, or the load error.
  - **About:** the description (if any), then `Public: anyone can find and join this group` (`Icons.public`) or `Private: join by invite or group code` (`Icons.lock_outline`).
  - **Code card:** `Group code`, the code (selectable, spaced), `Share it so others can join.`, copy button (`Group code copied` toast).
  - **Series:** the active series title and `Today's target: X% (day N of M)`; without an active series (`ActiveSeries.none`): `No Bible series is running right now. Progress shows here once the next series starts.`; while the series loads, placeholders for the title, the target line and the `Target` stat; `Better together.` if the series couldn't be loaded.
  - **First load** (`isProgressLoading`, Dec 2026): until the series and every member's progress have arrived (a member whose progress can't be read counts as arrived), the leaderboard shows one placeholder row per member (key `leaderboard-skeleton`) and the nudge note is hidden, so the ranking appears once instead of reshuffling. After that (`progressSettled`) changes such as a member joining update the list in place.
  - **Members (n/20)** with `Invite` (when `canInvite`), then a `MemberProgressTile` per row: avatar, name (`(You)` for me), a progress bar (amber when behind, blue otherwise) with a target marker, and `X% complete · On track` / `X% complete · N day(s) behind` (`Progress unavailable` when the member's progress can't be read). The progress bar and status line are only shown when `showsProgress`; otherwise the tile shows just the avatar and name. Owners have an `Owner` badge after their name. Every other member has a nudge button (`Icons.waving_hand_outlined`, tooltip `Nudge <first name>`); spinner while sending; a green check once nudged.
  - **Invited** (pending invites): avatar, name, `Invited by <name>`.
- **User actions → methods:**
  - nudge → `nudge(memberId)` (once per visit).
  - member ⋮ (owners, on members they can act on; tooltip `Options for <first name>`): `Make owner` → `showConfirmDialog('Make owner', '<name> will be able to edit the group, make other owners and remove members.')` → `makeOwner`; `Remove from group` (non-owners only) → `showConfirmDialog('Remove member', 'Remove <name> from <group>?')` → `removeMember`. A spinner replaces the ⋮ while it runs.
  - menu `Edit group` (only when `canEdit`, i.e. an owner) → [Edit group sheet](#create-group--join-with-code-sheets) → `updateGroup(name:, description:, isPublic:)` → toast `Group updated`.
  - `Invite` / menu `Invite people` → `openInviteMembers(groupId)`.
  - menu `Copy group code` → clipboard + toast.
  - menu `Leave group`:
    - when `needsSuccessor` (the only owner, others remain) → `ChooseNextOwnerSheet`: `Choose the next owner`, `You're the only owner of <group>. Choose who will own it after you leave.`, the other members (avatar, name, radio), `Cancel` and `Leave group` (enabled once someone is chosen) → `leave(newOwnerId:)`;
    - otherwise → `showConfirmDialog('Leave group', 'Leave <name>? You can rejoin with the group code.')` (last member: `You're the last member. Leaving deletes <name>.`) → `leave()`.
  - menu `Delete group` (owners only, `canDelete`; red, last item) → `showConfirmDialog('Delete group', 'Delete <name> for everyone? <n> other member(s) will lose access, and pending invites are cancelled. This cannot be undone.', Cancel / Delete)` (only member: `Delete <name>? This cannot be undone.`) → `delete()`. Other members with the group open see `ErrorState` (group not found). The menu is disabled while leaving or deleting (`isBusy`).
- **Side effects:** toasts from `messageId` (`Nudge sent to <first name>`, `You left <name>`, `Deleted <name>`, `Unable to delete group`, `You nudged them recently. Try again later.`, `Unable to send nudge`, `Unable to leave group`); `leftEffectId` → `Navigator.maybePop`.

### Invite people
- **Route:** `/community/groups/:groupId/invite` (`InviteMembersRoute(groupId:)`) → `ScreenRegistry.inviteMembers(r)` → `InviteMembersPage`.
- **State holder:** `InviteMembersCubit` (route scope; loads the group once). `InviteMembersState{status, group, errorMessage, query, searchStatus, results, searchError, selected, submitStatus, message, messageId}`; `isSearchable`, `openSeats`, `canSubmit`, `statusOf(user)` → `InviteCandidateStatus{available, selected, member, invited}`.
- **States → what is shown:** `AppHeader('Invite people', trailing: Invite / Invite (n))`, a search field (`Search by name`), `N spot(s) left in <group>` (or `<group> is full`), chips for the selected people (✕ removes), then:
  - fewer than 2 letters → `Type at least two letters of a first or last name.`
  - searching → spinner; error → `ErrorState`; none → `No one found. Try a first or last name.`
  - results → `CandidateTile` (checkbox list tile; members and invitees are checked and disabled with `Already in the group` / `Already invited`).
- **User actions → methods:** typing → `queryChanged` (300 ms debounce); tile/chip → `toggle(user)` (`This group is full` toast when out of seats); `Invite` → `submit()`.
- **Side effects:** success → toast `Invite sent` / `N invites sent` and `Navigator.maybePop`; failure → error toast (`Unable to send invites` fallback).

---

## Profile branch

### Profile
- **Route:** `/profile` (`Paths.profile`, `Routes.profile`). Root of branch 1. `ScreenRegistry.profile()` → `BlocProvider(ProfileCubit(repository, session))` + `ProfilePage(appVersion: AppInfo.version)`.
- **Entry points:** the Profile destination.
- **Inputs:** `appVersion` (constructor; from `AppInfo.version`).
- **State holder(s):**
  - `ProfileCubit` (route scope). `ProfileState` has:
    - `user` (from `ISession`; updates on session changes)
    - `uploadPercent` (`int?`, only while uploading)
    - `uploadedImage` (`ImageData` picked in this session)
    - `errorMessage`, `errorId`
    - getter `isUploading`
  - App scope: `AuthenticationCubit` (`signOut`, `initiateDelete`), `LinksCubit` (`links`) and `AppearanceCubit` (`mode`, `setMode`).
- **States → what is shown:** a `ListView` with `PageHeading` `Profile`, then a `ContentConstraint` column with 16 px side padding:
  - Photo (only when `user != null`):
    - a circle with diameter `min(150, shortestSide / 2)`
    - content: the placeholder asset while uploading; else the picked image after an upload this session; else `AppAvatar(user.thumbnailUrl)`, which opens the full-size `profilePhotoUrl` when tapped (the EDIT strip still opens the picker)
    - a bottom band (black@50%, height 30) showing `EDIT`, or `<n>%` while uploading (`labelMedium`, white)
  - full name (`titleSmall`)
  - `Logout` (red `bodyMedium` text button)
  - `BIBLE` + divider, then the `My Notes & Saved Verses` row (chevron)
  - `SETTINGS` + divider, then the `Notification Settings` row (chevron) and the `Appearance` row (`Light, dark, or match your device`) with a `SegmentedTabs` of `System` / `Light` / `Dark`
  - `OTHER` + divider, then rows: `Privacy Policy`, `Terms of Use`, `Help`, `Report a Problem` (chevron), `Delete my Account` (`Icons.delete` instead of a chevron)
  - `Version <AppInfo.version>` (`bodyMedium`)
  - Change: the Other section is now **always** shown. It used to wait for links to load. A links load error (`LinksState.errorMessage`, fallback copy `An unknown error occured`) is not displayed.
- **User actions → methods:**
  - `EDIT` (disabled while uploading) → gallery picker → `uploadPhoto(ImageData)`
  - `Logout` → `AuthenticationCubit.signOut()`; the router redirects to `/sign-in`
  - `My Notes & Saved Verses` → `openBibleNotes()`, which pushes `/profile/bible-notes`
  - `Notification Settings` → `openNotificationSettings()`, which pushes `/profile/notification-settings`
  - `System` / `Light` / `Dark` → `AppearanceCubit.setMode(AppearanceMode.system / light / dark)`; the whole app switches theme at once and the choice is saved on the device
  - `Privacy Policy` / `Terms of Use` → `openExternal(links.privacyPolicyLink / links.termsOfUseLink)`
  - `Help` → a `mailto:` link to `links.helpEmail` with subject `WPA_BE_APP_Help_Request`
  - `Report a Problem` → `openReportProblem()`, which pushes `/profile/report-problem` (it used to be a `mailto:` link to `links.reportEmail`; that link is no longer used)
  - any link that can't be opened (including a missing URL) → toast `Error opening page`
  - `Delete my Account` → `showConfirmDialog` **Delete my Account** / `This account will be permanently disabled and all data associated with this account will be deleted. Would you like to proceed?` / `No` (muted) / `Yes` (primary). Confirming calls `AuthenticationCubit.initiateDelete()`, which emits `unauthenticated` and the router redirects to `/sign-in`.
- **Permissions/visibility:** —
- **Validation & messages:**
  - toast `Error uploading photo` when an upload fails
  - error toast `Unable to initiate account deletion` when the deletion request fails (`AuthenticationState.errorMessage`/`errorId`; the user stays signed in). Newly shown — the old UI ignored this error.
- **Navigation out:** Notes & saved verses, Notification settings, Report a problem; sign-in after logout or deletion.
- **Side effects:** Storage upload, then a `users/{uid}` update and a session refresh; external URLs and mail.
- Fixed (B13): the version comes from `AppInfo.version` (`--dart-define=APP_VERSION=x.y.z`, default `3.0.1`).
- **Responsive notes:** a settings list with max width 720. It is the list pane of the Profile → Notification settings pair.

### Notes & saved verses
- **Route:** `/profile/bible-notes` (`Paths.bibleNotes`, `Routes.bibleNotes`). Branch 1. `ScreenRegistry.bibleNotes()` → `BlocProvider(BibleNotesCubit(bibleReaderRepository, biblePassageRepository, events)..load())` + `BibleNotesPage` (`features/bible_notes/`).
- **Entry points:** Profile → `My Notes & Saved Verses`.
- **Inputs:** none.
- **State holder(s):** `BibleNotesCubit` (route scope, `application/bible/bible_notes_cubit.dart`). `BibleNotesState` has `status`, `items` (loaded `SavedVerse`s, newest first; each has an optional `note`), `isEndOfList`, `isLoadingMore`, `filter` (`BibleNotesFilter {all, withNotes}`), `texts` (saved verse id → `SavedVerseTextLoad`), `errorMessage`, toast `message` / `messageIsError` / `messageId`, and getter `visibleItems` (`items` matching `filter`). Pages of 30 (`getSavedVersesPage`).
- **States → what is shown:** `AppHeader` `Notes & Saved Verses`, filter chips `All` / `With notes`, then:
  - loading → `LoadingState`
  - failure → the error message + **Retry** (`load`)
  - success → one row per saved verse (each in a `ContentConstraint`): `bookmark` icon, `<reference>` (`titleSmall`; saved verses have no version), where it was saved `<series title> · Day <n>`, or `Featured on home` for a featured verse or pastor's encouragement (muted, one line; omitted when unknown), date (`DateFormats.shortDate`, `bodySmall`), and the note (if any) in a grey rounded box (4 lines). No verse text (it isn't stored, and the list makes no Bible API calls). Then a loading row while a page loads, or **Load more** while more pages exist (also loaded when scrolling within 200 px of the end). Empty: `No saved verses yet. Tap a verse while reading to save it or add a note.` (`No notes yet` with the filter).
- **User actions → methods:**
  - chip → `setFilter(filter)` (filters loaded items; it doesn't reload)
  - row → details sheet (follows changes to the saved verse while open): `bookmark` + `<reference>` + version button (`menu_book_outlined`, abbreviation of the version the text is in, or `Version`, `arrow_drop_down`) → the same **Version picker** as the reader (versions loaded once, when a saved verse is first opened; `Series version` row checked when there is no preference) → `selectBible(id | null)`: saved to `users/{uid}.preferred_bible_id`, published as `PreferredBibleChanged` (an open reader switches too), opened saved verses reload in it; save failure → error toast `Unable to save your Bible version`. Then `<series title> · Day <n>`, `Saved <date>`, the verses read from the Bible API in the user's version (`preferred_bible_id`, else the `scripture_bible_id` of the saved verse's series; `loadText(id)` → `texts[id]`: loading dots; the version doesn't contain the verses (API 404) → `This scripture doesn't exist in this Bible version`, no Retry; any other failure → `Unable to load scripture` + **Retry**; loaded once per screen), the note (if any), then:
    - **Open reading** → closes the sheet, `openContent(seriesId:, contentId:)` to the series day it was saved from, or `openFeaturedContent(id)` for a verse saved from featured content (switches to the Engage tab; back returns here)
    - **Add note** (no note) / **Edit note** (has a note) → the shared note editor (`NoteEditorSheet`, quoting the loaded verses) → `setNote(id, text)` on the same saved verse; with a note, its delete icon → confirm `Delete note` / `Delete this note? The verses stay saved.` → `setNote(id, null)`. The sheet stays open and shows the change.
    - **Remove** (red) → confirm `Remove saved verse` / `Remove <reference> from your saved verses?` (+ ` Your note will be deleted too.` when it has one) → `remove(id)`; the sheet closes on success
- **Validation & messages:** toasts `Note saved`, `Note deleted`, `Removed from saved`; errors `Unable to save note`, `Unable to delete note`, `Unable to remove verse`, and the `userMessageFor` message when a further page fails.
- **Navigation out:** pop → Profile; Open reading → Series content detail or Featured content (Engage branch).
- **Side effects:** Firestore reads of `users/{uid}/saved_verses` (`orderBy created_at desc`, paged), `note` updates and deletes. Changes emit `SavedVerseChanged` / `SavedVerseDeleted`, so an open content screen updates its highlights and note icons; saves and notes made while reading appear here the same way.

### Notification settings
- **Route:** `/profile/notification-settings` (`Paths.notificationSettings`, `Routes.notificationSettings`). Branch 1. `ScreenRegistry.notificationSettings()` → `BlocProvider(NotificationSettingsCubit(..)..load())` + `NotificationSettingsPage`. The cubit is route-scoped; it used to be scoped to the whole Profile tab.
- **Entry points:** Profile → `Notification Settings`.
- **Inputs:** none.
- **State holder(s):** `NotificationSettingsCubit`. `NotificationSettingsState` has `status`, `settings` (`NotificationSettingsEntity?`), `errorMessage`, `errorId`, and getters `isEnabled` (`settings != null`) and `valueOf(NotificationSetting)`.
- **States → what is shown:** `AppHeader` `Notification Settings`, then a `ListView` (max 720) with these sections and rows (title / subtitle):
  - `GENERAL`:
    - `Daily Engagement Reminder` / `Skipped on days you've already engaged`
    - `Remind me at` / the reminder time (`7:30 AM`, or `07:30` on a 24-hour device), only while the reminder is on. Shown as part of the daily reminder switch: inside the same cell (no divider), as an indented sage-tinted pill with a clock icon, the time in sage and a chevron. Tapping it opens the **Reminder time** sheet
    - `Prayers` / `Notify me when someone prays for my request`
    - `New Prayer Requests` / `Notify me when someone adds a new prayer request`
    - `Testimonies` / `Notify me when someone reacts to my testimony`
    - `New Testimonies` / `Notify me when someone adds a new testimony`
  - `CHALLENGE GROUPS`:
    - `Nudges` / `Notify me when someone in my group nudges me`
    - `Group Updates` / `Notify me of invites and changes to my groups`
    - `Group Reminders` / `Remind me to keep up with my group's reading`
  - `DISCUSSION FORUM`:
    - `New Threads` / `Notify me when a new thread is created`
    - `Replies` / `Notify me of replies to my comments`
    - `Thread Comments` / `Notify me of new comments in threads that I am following`
    - `Comment Likes` / `Notify me when someone likes my comment`

  Each row is a `SwitchRow`: title `bodyMedium`, subtitle `labelSmall` grey, and `Switch.adaptive` (Cupertino on iOS; selected track `wpaBlue@60%`). Switches are off and disabled until settings load. There is no spinner.
- **Reminder time sheet** (`showReminderTimeSheet`, `features/profile/reminder_time_sheet.dart`): title `Reminder time`, the note `We'll remind you at this time on days with an engagement, unless you've already done that day's.`, a wheel of the 48 half-hour times (midnight to 11:30 PM) with the current one highlighted, and a `Save` button. Save returns the time; dismissing returns nothing and changes nothing.
- **User actions → methods:** each switch → `toggle(NotificationSetting, value)`. Save in the reminder time sheet → `setDailyReminderTime(ReminderTime)` (optimistic; picking the current time writes nothing; the device's time zone is saved with it). The setting enum values in row order: `dailyEngagementReminder`, `prayers`, `newPrayerRequest`, `testimonies`, `newTestimony`, `challengeGroupNudges`, `challengeGroupUpdates`, `challengeGroupReminders`, `newForumThread`, `forumCommentReplies`, `forumThreadComments`, `forumCommentLikes`.
- **Validation & messages:** error toasts:
  - `Error loading notification settings` (load failure; switches stay disabled)
  - `Unable to subscribe` / `Unable to unsubscribe` (toggle failure; the optimistic value is reverted)
  - `Unable to change the reminder time` (the previous time is restored)
- **Navigation out:** back.
- **Side effects:** topic subscriptions and the settings document (see FEATURES.md → Notification settings).
- **Responsive notes:** the detail pane for Profile. From 760 px of content width, General on the left and Challenge Groups above Discussion Forum on the right.

### Report a problem
- **Route:** `/profile/report-problem` (`Paths.reportProblem`, `Routes.reportProblem`). Branch 1. `ScreenRegistry.reportProblem()` → `BlocProvider(BugReportCubit(repository, diagnostics)..load())` + `ReportProblemPage` (`features/profile/report_problem_page.dart`).
- **Entry points:** Profile → `Report a Problem`.
- **Inputs:** none.
- **State holder(s):** `BugReportCubit` (route scope, `application/bug_reports/bug_report_cubit.dart`). `BugReportState` has `category` (`BugReportCategory {notWorking, looksWrong, crash, other}`, starts on `notWorking`), `description` (trimmed), `descriptionError`, `diagnostics` (`Diagnostics`: `summary` + `sections`), `diagnosticsStatus`, `status` (`FormStatus`), `queued`, `errorMessage` / `errorId`, and getters `isValid`, `isSubmitting`, `canSubmit`. `load()` collects the diagnostics once, when the page opens; sending waits for them if they are still being collected.
- **States → what is shown:** `AppHeader` `Report a Problem` (eyebrow `Help us improve`), then one column (max 720):
  - `Tell us what went wrong and we’ll look into it. We may email you if we need more details.` (muted)
  - `WHAT KIND OF PROBLEM?` → choice chips `Something isn’t working`, `Something looks wrong`, `The app crashed or froze`, `Something else`
  - `WHAT HAPPENED?` → multi-line field (6–14 lines, hint `Describe the problem, and what you were doing when it happened.`, at most `kMaxBugReportDescription` = 2000 characters, counter within 200 of it)
  - `Send report` (`PrimaryButton`, send icon): disabled until something is written; a spinner while sending, when the chips and field are disabled too
  - a card **Sent with your report**: the diagnostics summary (`Version 3.0.1 (12) · iPhone 16 Pro · iOS 18.1`; `Gathering details…` while collecting). Tapping it lists every field, section by section (App, Device, Screen, Accessibility, Language & time, Notifications, Account, Recent activity): field names as labels (`os_version` → `OS version`), dates as `2026-11-07 14:03:09`, recent screens and errors one per line with their time.
- **User actions → methods:** chip → `categoryChanged`; typing → `descriptionChanged`; `Send report` → `submit()`; the details card toggles open / closed (local state).
- **Validation & messages:**
  - over the limit: `2000 character limit exceeded` under the field (only reachable by pasting; the field stops at the limit)
  - sent → toast `Thanks! Your report was sent.` and the page closes
  - no server reply within 15 s (offline) → toast `You’re offline. Your report will be sent when you’re back online.` and the page closes; Firestore keeps the write and sends it later
  - failure → error toast (the `userMessageFor` message, e.g. the permission message, else `Unable to send your report. Please try again.`); what was written stays
- **Navigation out:** back, or closes itself once sent.
- **Side effects:** one `bug_reports/{id}` document (see [`docs/firestore/bug_reports.md`](../firestore/bug_reports.md)). Collecting reads the device, package and push-permission details; nothing else is written.
- **Responsive notes:** a single form column at every size (max 720, centred).

### Terms of use (external link only)
- The in-app `TermsOfUsePage` (lorem-ipsum placeholder) was **deleted** during the refactor (`lib/presentation/profile/terms_of_use.dart`), even though spec §9.6 said to keep it. There is no route or widget for it now.
- Terms of use **is reachable**, but only as the Profile row `Terms of Use`, which opens `links.terms_of_use_link` externally. The real terms content must come from the church; it is not in the app.

### Notifications tab (planned, not implemented)
- There is no route, branch, destination or widget. The unwired placeholder `presentation/notifications/notifications_page.dart` was deleted. Foreground pushes appear only as the [banner](#foreground-push-banner).

---

## Admin branch

### Admin home
- **Route:** `/admin` (`Paths.admin`, `Routes.admin`). Root of branch 2. `ScreenRegistry.adminHome()` → `AdminHomePage` (no cubit).
- **Entry points:** the Admin destination (admins only).
- **Inputs:** none.
- **State holder(s):** none.
- **States → what is shown:** `PageHeading` `Admin Panel`, then a `Wrap` of three `AdminTile`s (white, radius 15, shadow, width 150, min height 125, icon 50, label `titleSmall`):
  - `User Verification` (`Icons.supervised_user_circle`, `amber[300]`)
  - `Prayer Request Approval` (`Icons.verified_user`, `greenAccent[400]`)
  - `Testimony Approval` (`Icons.book`, `blueAccent[400]`)
- **User actions → navigation:** tiles → `openUserVerification()` / `openPrayerRequestApproval()` / `openTestimonyApproval()` (push). Fixed: tiles no longer trigger a load before pushing; each queue loads its own data.
- **Permissions/visibility:** `RedirectPolicy` sends non-admins from `/admin` and below to `/engage`. The destination is hidden for non-admins.
- **Responsive notes:** a tile grid; the list pane of Admin → queues.

### Admin queues
One generic screen, `AdminQueuePage<T, C extends AdminQueueCubit<T>>` (`features/admin/admin_queue_page.dart`), serves three routes:

| Route (helper) | Cubit (`ScreenRegistry`) | Title | Item widget |
|---|---|---|---|
| `/admin/user-verification` (`Routes.userVerification`) | `UserVerificationCubit` (`userVerification()`) | `User Verification` | `UnverifiedUserTile`: `<First> <Last>` (`titleSmall`) + email (`bodyMedium`) |
| `/admin/prayer-request-approval` (`Routes.prayerRequestApproval`) | `PrayerRequestApprovalCubit` (`prayerRequestApproval()`) | `Prayer Request Approval` | `PendingPostTile`: body only, no author or date |
| `/admin/testimony-approval` (`Routes.testimonyApproval`) | `TestimonyApprovalCubit` (`testimonyApproval()`) | `Testimony Request Approval` (the tile says `Testimony Approval`) | `PendingPostTile` |

- **Entry points:** Admin home tiles; deep links `userSignUp`, `newPrayerRequestForApproval` and `newTestimonyForApproval`. Fixed: the queue now loads when opened from a deep link. It used to stay empty until a pull-to-refresh.
- **Inputs:** none.
- **State holder(s):** one cubit per route, with `..load()` called at creation. `AdminQueueState<T>{status, items, errorMessage, errorId}`.
- **States → what is shown:**
  - `status.isLoading` (only when there are no items yet) → `Scaffold(LoadingState)`, with no header
  - otherwise a pull-to-refresh column: `AppHeader` (back + title), then a list of `AdminQueueCard`s (`AppCard`, each in a `ContentConstraint`). Each card has the item widget plus a red `Icons.cancel` (40, `error@80%`, tooltip `Reject`) and a green `Icons.check_circle_rounded` (40, `success@80%`, tooltip `Approve`).
  - empty → `All caught up.` / `There are no pending items in this queue.` (redesign; it used to show no copy)
  - failure → error toast with `userMessageFor` text; the list stays as it was
- **User actions → methods:**
  - pull → `load()`. Fixed (B6): each page reloads its own queue.
  - ✕ → `reject(item)`: users → `deleteUnverifiedUsers`; posts → delete
  - ✓ → `approve(item)`: `verifyUser` / `approvePrayerRequest` / `approveTestimony`
  - Removal is optimistic and there is no confirmation. On failure → error toast, and the item is **not** put back.
- **Permissions/visibility:** admin-only (router redirect).
- **Navigation out:** back.
- **Responsive notes:** the detail pane of Admin home; cards max 720.

---

## Global surfaces

### Foreground push banner
- **Trigger:** `FirebaseMessaging.onMessage` → `FirebaseMessagingService.foregroundMessageStream` → `NotificationsCubit` (app scope) → the `AppShell` listener. Only shown while the shell is mounted.
- **Presentation:** `showNotificationBanner()` (`features/shell/in_app_notification_banner.dart`):
  - a `showGeneralDialog` with a transparent, dismissible barrier (label `Dismiss`), 400 ms slide-down, `easeOutCubic`
  - inside: `InAppNotificationBanner`, top-aligned in a `SafeArea`, max width 600
  - the banner is a white card (radius 20, hairline border, raised shadow, max width 560) with a bell icon tile, the title (`titleMedium`), ✕ (tooltip `Dismiss`), the body (muted) and a sage `PillButton` `VIEW`
- **Copy:** title = `notification.title`, body = `notification.body`. Mapped by `bannerNotification()` (`lib/app/router/deep_links.dart`) with the pre-refactor fallbacks: title `Notification`, body `New notification received`; data-only messages use `data['title']`.
- **Actions:**
  - ✕, a tap outside, or a swipe up (velocity < −100) → dismiss
  - `VIEW` → dismiss, then `context.navigator.openNotification(data)` (see the [deep-link map](#deep-link--screen-map))

### Toasts
- **API:** `AppToast.info(context, msg)` (the snackbar colours: `sageDark` with white text) and `AppToast.error(context, msg)` (`colorScheme.error` with `onError` text). Both follow light / dark mode.
- **Visual:** a rounded card (radius 14, max width 480, soft shadow) with `labelLarge` text, inserted into the **root** overlay. It sits 96 px + bottom safe area from the bottom (above the navigation bar), lasts 3 s, and ignores pointer events.
- **Messages in use:**
  - `Error opening page` (any external link or `mailto`, the Give card)
  - post forms: `Prayer request submitted for review`, `Testimony submitted for review` (info); `Unable to add prayer request.`, `Unable to add testimony.`
  - post lists:
    - info: `Prayer Request has been reported`, `Testimony has been reported`
    - errors: `Unable to delete prayer request`, `Unable to delete testimony`, `Unable to close prayer request`, `Unable to close testimony`, `Unable to report prayer request`, `Unable to report testimony`, `You already reported this prayer request`, `You already reported this testimony`, `Unable to complete request.`, and load-more errors
  - content detail action errors (`userMessageFor`)
  - profile: `Error uploading photo`
  - notification settings: `Error loading notification settings`, `Unable to subscribe`, `Unable to unsubscribe`
  - report a problem: `Thanks! Your report was sent.`, `You’re offline. Your report will be sent when you’re back online.` (info); `Unable to send your report. Please try again.` or the `userMessageFor` message
  - admin queue errors (`userMessageFor`)

### Snackbars
- **API:** `showSnack(context, msg)`, a Material `SnackBar` (floating, `sageDark`, radius 12), **4 s** for every message. The old follow/unfollow messages lasted 1 s.
- **Used by the forum screens only:**
  - Forum: `You must be signed in to create a thread.`, `Your thread was posted, but its first comment wasn't. Open the thread to add it.`, plus create errors
  - Thread detail: `Thread followed`, `Thread unfollowed`, `Unable to follow thread`, `Unable to unfollow thread`, `Reported`, `You need to sign in to like comments`, plus write errors (`userMessageFor`)

### Loader
- `LoadingState` (`design_system/components/states.dart`): three 9 px sage dots at 100/70/45% alpha, bouncing on a 1.1 s cycle, with semantics `Loading`.
- Used by: splash, auth while submitting, Engage home, All Bible series, post lists, admin queues.
- Forum and Thread detail use a `CircularProgressIndicator` instead. Bible series detail uses grey placeholders. Content detail shows nothing while loading.

### Dialogs (catalogue)
All dialogs are Material `AlertDialog`s from `design_system/components/app_dialogs.dart` (`showMessageDialog`, `showConfirmDialog`): paper background, radius 26, max width 440, serif title (23/600), muted body, `PillButton` actions (min 84×40, radius 12). `showConfirmDialog(destructive: true)` paints the confirm button red (used for delete / remove / leave).

| Title | Body | Buttons | Where |
|---|---|---|---|
| `Registration Successful!` | `Once your account is validated, a confirmation email will be sent to <email>` | `OK` → `goToSignIn()` | Sign up (`showMessageDialog`) |
| `Password Reset Successful!` | `Please follow instructions in email to reset password.` | `OK` → `goToSignIn()` | Password reset (`showMessageDialog`) |
| `Uploading Image in Progress` | `Must wait for image to uplaod before exiting this page` | `OK` | Content detail exit during upload |
| `No responses found` | `Please fill out responses before completing` | `OK` | Content detail complete |
| `Response(s) Saved as Draft` | `You can now exit this page and work on it later` | `OK` | Content detail complete (partial answers) |
| `Delete my Account` | `This account will be permanently disabled and all data associated with this account will be deleted. Would you like to proceed?` | `No` (muted) / `Yes` (primary) | Profile (`showConfirmDialog`, resolves `bool`) |

### Scripture reader
Part of [Series content detail](#series-content-detail): the scripture bodies, `features/bible_series/scripture/`, state in `ScriptureCubit` (`application/bible/scripture_cubit.dart`).
- **State (`ScriptureState`):** `passageIds`; `seriesBibleId` (the series' `scripture_bible_id`); `preferredBibleId` (the user's choice, `null` = series version); getter `bibleId` = preferred ?? series; `versionsStatus` + `versions` (sorted by language, then name); `passages` (passage id → `PassageLoad` in `bibleId`); `selectedVerseIds`; `savedVerses` (the user's `SavedVerse`s of this series day, each with an optional note; one `content_id` query started with the passages); `comparison` (`VerseComparison{bibleId, status, verses}` while the compare sheet is open); toast `message` / `messageIsError` / `messageId`. Getters: `selection` (reading order), `selectionReference` (e.g. `John 3:16-18, 20; Psalms 23:1`), `selectionText`, `savedVerseIds`, `notedVerseIds`, `notesFor(verseId)`, `isSelectionSaved`, `selectionSavedVerses` (what Unsave removes), `noteTarget` (the smallest saved verse of this day containing every selected verse), `defaultCompareBibleId` (another version in the same language, else any other).
- **Verses:** tap a verse (number or text) → `toggleVerse(verseId)`. Selected verses: dotted blue underline on a light blue background. Saved verses (of this series day, saved in the version being read): amber highlight. Switching versions hides the others until switching back. Verses with a note: `sticky_note_2_outlined` (16, blue) after the verse number; tap → that saved verse's note editor (or, when several saved verses with notes cover the verse, a `Notes` list sheet).
- **Version picker** (modal sheet, 85 % height): title `Bible version`, search field (`Search versions`, matches name, abbreviation or language), then `Series version` (series' version; checked when no choice is saved) and every version grouped by language (abbreviation, name, description; check on the selected one). Loading → `LoadingState`; failure → `Unable to load Bible versions` + **Retry** (`retryVersions`). Choosing → `selectBible(id | null)`: saved to `users/{uid}.preferred_bible_id` and used in every series; the selection is cleared and the passages reload in the new version. Save failure → error toast `Unable to save your Bible version` (the version still changes for this session).
- **`VerseActionBar`** (bottom bar while verses are selected): selection reference (`titleMedium`) + ✕ (tooltip `Clear selection` → `clearSelection`), then four equal actions:
  - **Note** (`edit_note`) → note editor sheet for `noteTarget` if there is one (its reference and current note), otherwise for the selection: `<reference> (<version>)`, the verses' text in the version being read, from the loaded passages (muted, 4 lines max), multiline field (hint `Write a note`), **Cancel**, **Save** (enabled when not blank) → `saveNote(text)`: sets the note on `noteTarget`, or saves the selection as a new saved verse with the note. When the target already has a note, a delete icon (tooltip `Delete note`) → confirm `Delete note` / `Delete this note? The verses stay saved.` → `setNote(id, null)`. From a verse's note icon the editor works on that saved verse (`setNote`). Toasts `Note saved` / `Note deleted`; errors `Unable to save note` / `Unable to delete note`.
  - **Save** (`bookmark_border`) → `toggleSaveSelection()` saves the selection with no note (toast `Saved <reference>`). When every selected verse is already saved it shows **Unsave** (`bookmark`) and removes the saved verses that include any selected verse (`selectionSavedVerses`, toast `Removed from saved`); if any of them has a note, it first confirms `Remove saved verses` / `Your note on <reference> will be deleted too.`. Errors `Unable to save verses` / `Unable to remove saved verses`. The selection is cleared on success.
  - **Compare** (`compare_arrows`) → compare sheet (75 % height): `Compare <reference>`, the current version (abbreviation + name) and its text, a divider, then another version (`defaultCompareBibleId`; tap the abbreviation ▾ to choose another version with the picker) and the same verses in it (`compare(bibleId)`; loading dots; the version doesn't contain the requested verses (API 404) → `This scripture doesn't exist in this Bible version`, no Retry; any other failure → `Unable to load this version` + **Retry**; single verses missing from a passage that loads show `(not in this version)`). Closing → `closeComparison()`.
  - **Copy** (`copy`) → clipboard `<reference> (<version>)\n<text>`, toast `Copied <reference> (<version>)`, selection cleared.

### Photo viewer
- Opened by tapping an uploaded image response. A `showDialog` shows a transparent `PhotoView` (`FractionallySizedBox` 0.9 width × 0.8 height; `minScale` contained × 0.8, `maxScale` covered × 2; spinner while loading) with a white ✕ (`IconButton`, tooltip `Close`) at top-left (30, 30). Back or ✕ closes it.

---

## Content body catalogue

Sources: `lib/domain/bible_series/entities.dart` (sealed `SeriesContentBody`, `SeriesContentBodyType`), `lib/infrastructure/bible_series/bible_series_documents.dart` (Firestore `body[].body_type` + properties), and `lib/presentation/features/bible_series/bodies/` (widgets). The body index in the list is the key under which responses are stored. `ContentDetailPage._ContentBodies` switches on the body type.

| Firestore `body_type` | Domain type | Data fields (Firestore → domain) | Widget | Display / interaction |
|---|---|---|---|---|
| `title` | `TitleBody` | `text`* | `TitleBodyView` | centred `headlineSmall` (24/700), 8 px vertical padding |
| `text` | `TextBody` | `paragraphs`* (list) | `TextBodyView` | each paragraph as `SelectableText` `bodyLarge` (16/400), 8 px vertical padding |
| `scripture` | `ScriptureBody` | `passage_ids`* | `ScriptureBodyView` | top right: `ReadingSettingsButton` (**Aa** pill → `showReadingSettings`: Size A− / A+ with the size (`Default` / `130%`) and a dot per size, Line spacing `SegmentedTabs` Compact / Default / Relaxed, a John 3:16 KJV sample in the chosen style, **Reset** when not default; changes apply at once through `AppearanceCubit`), then `BibleVersionButton` (`menu_book` icon + current version abbreviation, e.g. `KJV ▾`; `Version ▾` until the list loads; hidden until the version is known) → version picker. Per passage id, the passage loaded by `ScriptureCubit` (`ScriptureState.passages`): while loading, `LoadingState`; if the version doesn't contain the passage (API 404, `PassageLoad.notFound`), `This scripture doesn't exist in this Bible version` with no Retry; on any other failure, "Unable to load scripture" + **Retry** (`retryPassage`); on success, `PassageView` (all sizes below multiplied by the reading text size, and the paragraph line height set by the reading line spacing, via `ReadingStyles`): `BiblePassage.reference` (e.g. `John 3:16-18`) in `titleLarge`, section headings in `titleSmall`, each paragraph as rich text (`bodyLarge`, line height 1.6; poetry indented 16) with verse numbers in `verseNumber` (12/bold). Verses are tappable; see [scripture reader](#scripture-reader). Footer: each distinct API `copyright` of the loaded passages, once (`bodySmall`). |
| `question` | `QuestionBody` | `questions`* (list of strings) → `Question{question, location: [bodyIndex, qIndex]}` | `QuestionBodyView` | per question: `<n>.` + question text (input style 14/500). Below it a multiline collapsed field with an underline, hint `Share your thoughts ...`, initial value from `responses.at(bodyIndex, qIndex)`. Typing → `questionChanged(bodyIndex, qIndex, value)`. No length limit. Makes the content "response possible". |
| `image_input` | `ImageInputBody` | (none) | `ImageInputBodyView` | no image → `Icons.add_a_photo` (50, tooltip `Upload Photo`) + `Upload Photo!`; uploading → `<n>%` from the upload progress stream; uploaded → ✕ (tooltip `Remove photo`) above the preview at 0.8 width (server thumbnail, or the in-memory picked image right after upload, or the full URL). Tap the preview → [photo viewer](#photo-viewer). Pick from the **gallery** (`pickImageFromGallery`, bytes) → `uploadImage`; ✕ → `deleteImage`. Response stored at `responses[bodyIndex]['0']`, type `image`. |
| `audio` | `AudioBody` | `audio_file_url`*, `title`('') | `AudioBodyView` → `AudioPlayerCard` (`features/audio/`) | The track comes from `ContentDetailCubit.audioTrackFor(bodyIndex, body)`: id `<contentId>/<bodyIndex>`, title = body title (or the content title, or `Audio`), subtitle = content title and series title joined by ` · `, artwork = series image, origin = this content. A grey rounded card: title (`titleMedium`), subtitle (muted), `AudioSeekBar` (buffered progress, elapsed `m:ss`/`h:mm:ss` and remaining `-m:ss`, `--:--` until the duration is known; dragging previews and seeks **on release**), then back 10 s (`Icons.replay_10`), play/pause (64, spinner while loading/buffering), forward 30 s (`Icons.forward_30`), and a speed button (`1x` → `1.25x` → `1.5x` → `2x` → `0.75x`). Until this track is the current one only play is enabled. On failure: error icon + `This audio couldn't be played. Check your connection and try again.` + `Retry`. Actions → `AudioPlayerCubit.toggle/seek/skipBackward/skipForward/cycleSpeed/play`. Playback is app-wide and continues off the page and in the background (lock screen / notification controls). |
| `video` | `VideoBody` | `link`*, `title`('') | `VideoBodyView` | optional title (`titleLarge`). YouTube URLs (`YoutubePlayerController.convertUrlToId`) → `youtube_player_flutter` `YoutubePlayer` (not autoplay; red progress via `YoutubePlayerTheme`). Other URLs → `video_player`, with a tap-to-play overlay (big white ▶ on `black26`) and a scrubbable red/grey/white progress bar. While initialising → 200 px `black12` box with a spinner. If initialisation fails or the URL doesn't parse, the spinner stays (errors are swallowed). |
| `link` | `LinkBody` | `title`(''), `text`*, `link`* | `LinkBodyView` | optional title (`headlineSmall`); a grey rounded button (`cardGrey`, radius 15, min width 100) with `text` (`titleSmall`). Tap → `openExternal(link)`; on failure → toast `Error opening page`. |
| `divider` | `DividerBody` | — | `Divider()` | Material divider |
| *(other)* | — | — | — | the DTO throws `Invalid body_type: <x>`, so the whole content fails to load (`Error: Invalid body_type: <x>`). `EmptyBody` exists in the domain and renders `SizedBox.shrink()`, but the DTO never produces it. |

`*` = required (`require<T>`); `(x)` = default.

Response storage (`completions/{id}/responses/{id}`): `{user_id, responses: {"<bodyIndex>": {"<qIndex>": {response, type: 'text'|'image'}}}}`. Unchanged.

---

## Route & overlay index

Every path is in `Paths`/`Routes` and the typed helpers in `lib/app/router/routes.dart`. Path segments are URI-encoded by the helpers.

| Path | Helper | Branch | `ScreenRegistry` → widget | Cubit(s) (route scope) | Params |
|---|---|---|---|---|---|
| `/splash` | `Routes.splash` | root | `splash()` → `SplashPage` | — (app `AuthenticationCubit`) | — |
| `/sign-in` | `Routes.signIn` | root | `signIn()` → `SignInPage` | `SignInCubit` | — |
| `/sign-up` | `Routes.signUp` | root | `signUp()` → `SignUpPage` | `SignUpCubit` | — |
| `/password-reset` | `Routes.passwordReset` | root | `passwordReset()` → `PasswordResetPage` | `PasswordResetCubit` | — |
| `/engage` | `Routes.engage` | 0 Engage | `engageHome()` → `EngageHomePage` | `EngageHomeCubit` | — |
| `/engage/series` | `Routes.allSeries` | 0 | `allBibleSeries()` → `AllBibleSeriesPage` | `AllBibleSeriesCubit` | — |
| `/engage/series/:seriesId` | `BibleSeriesRoute(seriesId:)` | 0 | `bibleSeriesDetail(r)` → `BibleSeriesDetailPage` | `BibleSeriesDetailCubit` | path `seriesId` |
| `/engage/series/:seriesId/content/:contentId` | `ContentRoute(seriesId:, contentId:, contentType:)` | 0 | `contentDetail(r)` → `ContentDetailPage(contentType:)` | `ContentDetailCubit` | path `seriesId`, `contentId`; query `type?` |
| `/engage/featured/:featuredId` | `FeaturedContentRoute(featuredId:)` | 0 | `featuredContent(r)` → `FeaturedContentPage` | `FeaturedContentDetailCubit` (+ its `ScriptureCubit`) | path `featuredId` |
| `/engage/forums/:forumId` | `ForumRoute(forumId:)` | 0 | `forum(r)` → `ForumPage` | `ForumCubit` | path `forumId` |
| `/engage/forums/:forumId/threads/:threadId` | `ThreadDetailRoute(forumId:, threadId:, focusCommentId:)` | 0 | `threadDetail(r)` → `ThreadDetailPage(focusCommentId:)` | `ThreadCubit` | path `forumId`, `threadId`; query `comment?` |
| `/engage/prayer-requests`, `/engage/testimonies` | — | 0 | redirect to `/community?section=prayer` / `testimonies` (keeping `tab`) | — | query `tab?` |
| `/community` | `CommunityRoute(section:, tab:)` | 1 Community | `community(r)` → `CommunityPage` | `CommunityCubit`; prayer request and testimony list cubits; `DevotionalsCubit` | query `section?` = `prayer`\|`testimonies`\|`devotionals` (absent = groups); `tab?` = `mine`\|`closed` |
| `/community/devotionals/:devotionalId` | `DevotionalRoute(devotionalId:)` | 1 | `devotional(r)` → `DevotionalPage` | `DevotionalDetailCubit` | path `devotionalId` |
| `/community/groups/:groupId` | `ChallengeGroupRoute(groupId:)` | 1 | `challengeGroup(r)` → `ChallengeGroupPage` | `ChallengeGroupCubit` | path `groupId` |
| `/community/groups/:groupId/invite` | `InviteMembersRoute(groupId:)` | 1 | `inviteMembers(r)` → `InviteMembersPage` | `InviteMembersCubit` | path `groupId` |
| `/profile` | `Routes.profile` | 2 Profile | `profile()` → `ProfilePage(appVersion:)` | `ProfileCubit` | — |
| `/profile/notification-settings` | `Routes.notificationSettings` | 2 | `notificationSettings()` → `NotificationSettingsPage` | `NotificationSettingsCubit` | — |
| `/profile/report-problem` | `Routes.reportProblem` | 2 | `reportProblem()` → `ReportProblemPage` | `BugReportCubit` | — |
| `/admin` | `Routes.admin` | 3 Admin | `adminHome()` → `AdminHomePage` | — | — |
| `/admin/user-verification` | `Routes.userVerification` | 3 | `userVerification()` → `AdminQueuePage<LocalUser, UserVerificationCubit>` | `UserVerificationCubit` | — |
| `/admin/prayer-request-approval` | `Routes.prayerRequestApproval` | 3 | `prayerRequestApproval()` → `AdminQueuePage<PrayerRequest, PrayerRequestApprovalCubit>` | `PrayerRequestApprovalCubit` | — |
| `/admin/testimony-approval` | `Routes.testimonyApproval` | 3 | `testimonyApproval()` → `AdminQueuePage<Testimony, TestimonyApprovalCubit>` | `TestimonyApprovalCubit` | — |

All Engage, Community, Profile and Admin child routes are **direct children** of their branch root, not nested in each other. For example, content is a sibling of series detail, and thread is a sibling of forum. When a screen is pushed, back returns to the screen that pushed it. When a location is opened with `go` (deep links), the stack is the branch root plus the target.

**Overlay / modal surfaces**
- `grep "Overlay.of(context).insert" lib/presentation` finds **no** matches. The remaining overlay inserts are:
  1. `foundation/feedback/overlay_form.dart` → `showOverlayForm()`. It has exactly two callers: `showNewPostForm()` (new prayer request / testimony; home Life together `+` / `Share …` and the Community sections' `Share`) and `showThreadForm()` (Forum `+`, Thread detail `EDIT THREAD`).
  2. `foundation/feedback/toast.dart` → `AppToast` (root overlay).
- `showGeneralDialog` × 1: the push banner.
- `showDialog` × 3 call sites: `showMessageDialog`, `showConfirmDialog`, and the photo viewer.
- `PopupMenuButton` × 3: post card, thread menu, comment menu.
- `SnackBar` via `showSnack`: Forum and Thread detail.
- Bottom sheets: the scripture reader sheets and the Community [create / join sheets](#create-group--join-with-code-sheets).

**Deleted during the refactor** (unreachable or replaced; confirmed absent from `lib/`):
- `presentation/home/home_page.dart`
- `presentation/notifications/notifications_page.dart`
- `presentation/profile/terms_of_use.dart` (`TermsOfUsePage`)
- the dead `engage/main/widgets/*` duplicates and `PrayerRequestOptionsSlider`
- `LayoutFactory`, `TextFactory`, `NavigationBarBloc`, `LazyLoadIndexedStack`
- the per-tab nested `Navigator`s and the local `NavigationBar` class

---

## Two-pane (list / detail) readiness (spec §8.2)

Each detail below is identified **only by path params**, and its `ScreenRegistry` builder creates its own cubit from those params. Cross-pane consistency comes through `AppEventBus` (`CompletionChanged` refreshes series detail; `ThreadFollowChanged` refreshes forum bells). So any of these pairs can be shown side by side without shared state:

| List | Detail | Detail identified by | Ready? |
|---|---|---|---|
| All Bible series `/engage/series` | Bible series detail `/engage/series/:seriesId` | `seriesId` | yes |
| Bible series detail `/engage/series/:seriesId` | Content detail `/engage/series/:seriesId/content/:contentId` | `seriesId`, `contentId` (the `type` query is only a loading label) | yes |
| Forum `/engage/forums/:forumId` | Thread detail `/engage/forums/:forumId/threads/:threadId` | `forumId`, `threadId` (+ `comment?`) | yes |
| Admin home `/admin` | Admin queues `/admin/{user-verification,prayer-request-approval,testimony-approval}` | fixed path | yes (Admin home has no state) |
| Profile `/profile` | Notification settings `/profile/notification-settings` | fixed path | yes |
| Community `/community` | Challenge group `/community/groups/:groupId` | `groupId` | yes |
| Prayer requests / Testimonies | — | no detail screen | n/a |

Caveats for an implementer:
- Details are sibling routes of their lists (see the note under the index), and Content detail's `PopScope` controls the exit. A two-pane layout must still call `ContentDetailCubit.requestExit()` before it replaces the content pane, so drafts get saved.
- Bible series detail sizes its hero from the *screen* height, not its own constraints.

---

## Deep-link → screen map

The source of truth is `lib/app/router/deep_links.dart`: `locationForNotification(data)` (pure), `analyticsEventForNotification(data)`, and `NotificationOpener.open(data)`.
- `open` first logs the analytics event, if any, then:
  - an in-app location (no scheme) → `router.go(location)`
  - a URL with a scheme → opened externally (`canLaunchUrl` → `launchUrl`; no toast on failure)
  - `null` → nothing happens
- String values are only used when non-empty.

| `notificationType` | Location (helper) | Screen | Params from payload | Fallback | Analytics |
|---|---|---|---|---|---|
| `dailyEngagementReminder` | `/engage/series/<bibleSeriesId>` (`BibleSeriesRoute`) | [Bible series detail](#bible-series-detail) | `bibleSeriesId` | missing `bibleSeriesId` → `/engage` | `daily_engagement_notification_clicked` (then `bible_series_viewed` from the screen) |
| `prayerRequestPrayed` | `/community?section=prayer&tab=mine` | [Prayer requests](#prayer-requests), Mine | — | — | — |
| `testimonyPraised` | `/community?section=testimonies&tab=mine` | [Testimonies](#testimonies), Mine | — | — | — |
| `prayerRequestApproved`, `prayerRequestRejected` | `/community?section=prayer&tab=mine` | [Prayer requests](#prayer-requests), Mine | — | — | — |
| `testimonyApproved`, `testimonyRejected` | `/community?section=testimonies&tab=mine` | [Testimonies](#testimonies), Mine | — | — | — |
| `userSignUp` | `/admin/user-verification` | [User verification](#admin-queues) | — | non-admin → `/engage` (router) | — |
| `newPrayerRequestForApproval` | `/admin/prayer-request-approval` | [Prayer request approval](#admin-queues) | — | non-admin → `/engage` | — |
| `newTestimonyForApproval` | `/admin/testimony-approval` | [Testimony approval](#admin-queues) | — | non-admin → `/engage` | — |
| `newPrayerRequest` | `/community?section=prayer` | [Prayer requests](#prayer-requests), All | — | — | — |
| `newTestimony` | `/community?section=testimonies` | [Testimonies](#testimonies), All | — | — | — |
| `newForumThread`, `newForumComment`, `forumCommentReply`, `forumCommentLike` | `/engage/forums/<forumId>/threads/<threadId>[?comment=<commentId>]` (`ThreadDetailRoute`) | [Thread detail](#thread-detail) | `forumId`, `threadId`, `commentId` → focus | missing `forumId` or `threadId` → `/engage` | `<notificationType>_notification_clicked` |
| `challengeGroupInvite`, `challengeGroupJoinPrompt` | `/community` (`Routes.community`) | [Community](#community) (lists the invite) | — (an invite's `groupId` is ignored) | — | — |
| `challengeGroupNudge`, `challengeGroupOwnerAdded`, `challengeGroupSeriesStarted` | `/community/groups/<groupId>` (`ChallengeGroupRoute`) | [Challenge group](#challenge-group) | `groupId` (series reminders send one only when the member is in exactly one group) | missing `groupId` → `/community` | — |
| `link` | the `link` value as an external URL | external browser | `link` | missing `link` → nothing | — |
| anything else / missing | `null` | nothing | — | — | — |

**Entry paths** (all go through `NotificationOpener.open`, wired in `lib/app/app.dart`):
- **Cold start:** `FirebaseMessagingService.getInitialMessage()` in `_AppState.initState`. The `go` happens while auth is `unknown`, so `RedirectPolicy` saves the location as pending, shows splash, and restores it once authenticated.
- **Background tap:** `openedMessageStream` (`onMessageOpenedApp`).
- **Foreground:** the banner `VIEW` → `AppNavigator.openNotification(data)`.

`go` replaces the current branch stack, so back from a deep-linked screen returns to that branch's root.

---

## Analytics → screen map

The names are the contract in `AnalyticsEvents` (`lib/domain/common/analytics.dart`). They go through `IAnalytics.log`, implemented by `FirebaseAnalyticsAdapter` (`lib/infrastructure/analytics/`), which calls `FirebaseAnalytics.logEvent`. That is the only `logEvent` call site. Every name in spec Appendix B is present.

| Event | Call site | Screen / user action |
|---|---|---|
| `bible_series_viewed` | `BibleSeriesDetailCubit.load()` | Bible series detail opened (any entry, incl. deep link) |
| `engagement_viewed` | `ContentDetailCubit.load()` | Series content detail opened |
| `engagement_completed` | `ContentDetailCubit._markComplete()` (after the completion write) | Content detail grey check, when complete is allowed |
| `daily_engagement_notification_clicked` | `NotificationOpener.open` via `analyticsEventForNotification` | push opened (cold start, background tap, banner `VIEW`) → Bible series detail |
| `newForumThread_notification_clicked`, `newForumComment_notification_clicked`, `forumCommentReply_notification_clicked`, `forumCommentLike_notification_clicked` | same (`AnalyticsEvents.notificationClicked(type)`) | push opened → Thread detail |
| `prayer_request_created` | `PostActions.create` (via `NewPrayerRequestCubit.submit`) | New prayer request form `POST` (on success) |
| `prayer_request_prayed` | `PostActions.react` (via `AllPostsCubit.react`) | Prayer request card `PRAY` |
| `prayer_request_reported` | `PostActions.report` (via `PostListCubit.reportPost`) | card menu `REPORT AS INAPPROPRIATE` |
| `prayer_request_deleted` | `PostActions.delete` (via `deletePost`) | card menu `DELETE` |
| `prayer_request_answered` | `PostActions.close` (via `closePost`) | card menu `PRAYER ANSWERED` |
| `testimony_created` | `PostActions.create` (via `NewTestimonyCubit.submit`) | New testimony form `POST` |
| `amen_testimony` | `PostActions.react` | Testimony card `AMEN` |
| `testimony_reported` / `testimony_deleted` / `testimony_answered` | `PostActions.report` / `delete` / `close` | Testimony card menu `REPORT AS INAPPROPRIATE` / `DELETE` / `ARCHIVE` |
| `challenge_group_created` (`is_public`) | `CommunityCubit.createGroup` | Create group sheet `Create` (on success) |
| `challenge_group_edited` (`is_public`) | `ChallengeGroupCubit.updateGroup` | Edit group sheet `Save` |
| `challenge_group_member_removed` | `ChallengeGroupCubit.removeMember` | member ⋮ `Remove from group` |
| `challenge_group_owner_added` | `ChallengeGroupCubit.makeOwner` | member ⋮ `Make owner` |
| `challenge_group_joined_public` | `FindGroupsCubit.join` | Find a group `Join` |
| `challenge_group_deleted_by_admin` | `ChallengeGroupCubit.delete` (admin, not an owner) | Group page ⋯ → Delete group (admins, public groups) |
| `challenge_group_joined_with_code` | `CommunityCubit.joinWithCode` | Join with code sheet `Join` (on success) |
| `challenge_group_invite_accepted` / `challenge_group_invite_declined` | `CommunityCubit.acceptInvite` / `declineInvite` | Invite card `Accept` / `Decline` |
| `challenge_group_invites_sent` (`count`) | `InviteMembersCubit.submit` | Invite people `Invite` |
| `challenge_group_member_nudged` | `ChallengeGroupCubit.nudge` | Challenge group nudge button |
| `challenge_group_left` | `ChallengeGroupCubit.leave` | Challenge group menu `Leave group` |
| `challenge_group_deleted_by_owner` | `ChallengeGroupCubit.delete` | Challenge group menu `Delete group` |

All `PostActions` events are logged only after the repository call succeeds, as before the refactor. The two view events are logged at the start of `load()`, even if loading then fails.

---

## Open issues (summary)

Fixed in the Phase 7 commit: push-banner copy fallbacks restored; account-deletion failure now shows a toast; unknown locations fall back to `/engage` (go_router `onException`); sign-out no longer makes the next sign-in land on the page that was open.

Still present and relevant to a UI rebuild:
1. The hidden-thread marker is shown to everyone. `ForumState.isAdmin` says it is for admins but is unused for that, and hidden threads are not filtered (unchanged behaviour).
2. The Forum header always reads `Forum`. The loaded `ForumState.forum.title` is not displayed.
3. Admin queue actions are optimistic and never put a failed item back.
4. ~~Bible series detail in the failure state has no back button.~~ Fixed in the redesign: the failure state has a back button.
5. Copy that is still inconsistent or has typos (kept on purpose):
   - the tile says `Testimony Approval` but the screen says `Testimony Request Approval`
   - `uplaod`
   - the unused `LinksCubit` fallback `An unknown error occured`
   - `<n> Comments` even for 1

---

## Appendix — Styles (theme roles and tokens)

The November 2026 redesign follows the Figma file *Modernize Bible Engagement App* (export in `references/`): a "sage & paper" palette, **DM Sans** for UI text and **Newsreader** (serif) for display, headings and scripture. Both fonts are bundled under `assets/fonts/` (SIL OFL 1.1). Styles come from:
- **Colours** in `lib/presentation/design_system/palette.dart`: `AppPalette`, a `ThemeExtension` available as `context.colors`, with a `light` and a `dark` instance (`ink`, `inkSoft`, `inkFaint`, `paper`, `surface`, `sage`, `sageFill`, `sageInk`, `sageDark`, `sageSoft`, `sagePale`, `amber`, `amberPale`, `onHeroSoft`, `line`, `error`, `errorFill`, …, and the shadows `shadowSoft` / `shadowRaised`). Each field's doc comment gives its role. **To change the light colour theme, edit `AppPalette.light`**, then run `test/presentation/palette_test.dart` (contrast checks). Widgets never use raw `Color(0x…)` values.
- **Light / dark mode:** `MaterialApp.router(theme: buildAppTheme(), darkTheme: buildAppTheme(AppPalette.dark), themeMode: …)`, driven by the app-scope `AppearanceCubit` (Profile → Appearance; System by default). The choice is stored on the device (`AppearanceSettingsStore`, shared preferences) and read in `bootstrap` before the first frame. The native launch screens (before Flutter starts) follow the **device** setting and use the page colour, `paper`: `android/app/src/main/res/values{,-night}/colors.xml` (`launch_background`; `values{,-night}-v31/styles.xml` set the Android 12+ splash background) and `ios/Runner/Assets.xcassets/LaunchBackground.colorset` (used by `LaunchScreen.storyboard`). `palette_test.dart` checks they match the palette.
- **`Theme.of(context).textTheme`**, also available as `context.text`. Defined in `lib/presentation/design_system/theme.dart` (Material 3, built from an `AppPalette` and seeded from its `sage`; sizes respect the user's text scale).
- **`AppTextStyles`**, a `ThemeExtension` available as `context.textStyles`: `input`, `muted`, `link`, `hint`, `verseNumber`, `authButton`, `eyebrow` (upper-case tracked sage label), `reading` (scripture), `quote` (post bodies), `stat` (big serif numbers), `buttonSmall`. `AppTextStyles.of` (and `context.colors`) fall back to the defaults for the ambient brightness when the theme has no extension.
- **Tokens** in `lib/presentation/design_system/tokens.dart`: `AppSpacing` (incl. page gutters 20 / 32 / 40 and `columnGap`), `AppRadii`, `AppDurations`, `AppSizes`, `AppAssets`.
- **Components** in `lib/presentation/design_system/components/`: `AppHeader` (round back button, centred eyebrow + serif title, hairline), `PageHeading` (eyebrow + large serif title), `SectionHeader` (eyebrow + serif section title), `Eyebrow`, `AppCard` (white, hairline, radius 20, optional accent stripe), `HeroCard` (dark sage gradient), `IconTile`, `StatusBadge`, `AppProgressBar` (optional target marker), `PlaceholderBox`, `AppAvatar` (initials fallback; tapping a photo opens it full screen, `previewUrl` for a larger image, otherwise the full-size photo is looked up through `FullSizeImageScope`; `previewable: false` to turn it off), `FacePile` (faces not tappable), `AppNetworkImage`, `PreviewableImage` / `showImagePreview` (wrap any image to open it in a full-screen zoomable viewer: pinch / double-tap zoom, close button, the person's name when given; nothing happens without a URL. With `findFullSize`, the `FullSizeImageScope` resolver, installed in `lib/app/app.dart`, is asked for a larger image, shown once it resolves), `PrimaryButton` (52 px CTA with icon tile), `SoftButton`, `LinkButton`, `CardCarousel` (snapping cards with dots; the next card peeks in when not all fit; on phones the cards scroll out to the screen edge, on tablets they stay inside the carousel, cut off at its edges), `PrayingHandsIcon` / `PraiseHandsIcon` (drawn icons, sized and coloured like an `Icon`; `IconTile`, `SoftButton`, `StatusBadge` and `EmptyState` take them as `iconWidget`), `nearLimitCounter` (a text field counter shown near its `maxLength`), `CircleIconButton`, `PillButton`, `AddCircleButton`, `OverlayFormCard`, `SettingsRow`, `RowGroup`, `SwitchRow`, `LabeledDivider`, `PillTabBar`, `SegmentedTabs`, `LoadingState`, `EmptyState`, `ErrorState` (optional Retry), and the layout helpers `PageScrollView`, `TwoColumn` (`equalHeights`: side by side columns laid out as tall as the taller, for columns that can grow), `AdaptiveWrapGrid` (masonry card columns), `context.pageGutter`, `kPageMaxWidth` (1080), `kReadingMaxWidth` (720).

| Role | Font, size / weight |
|---|---|
| `displayLarge` / `displayMedium` / `displaySmall` | Newsreader 44 / 38 / 34, 600 |
| `headlineLarge` | Newsreader 32/600 (page titles; 36 on tablets via `PageHeading`) |
| `headlineMedium` | Newsreader 28/600 |
| `headlineSmall` | Newsreader 25/600 (section titles, sub-page headers) |
| `titleLarge` | Newsreader 21/600 (card titles, small headers) |
| `titleMedium` | DM Sans 16/600 |
| `titleSmall` | DM Sans 14/600 |
| `labelLarge` | DM Sans 14/600 |
| `labelMedium` | DM Sans 13/600 |
| `labelSmall` | DM Sans 11/500 ink-soft |
| `bodyLarge` | DM Sans 16/400 |
| `bodyMedium` | DM Sans 14/400 |
| `bodySmall` | DM Sans 12/400 ink-soft |

**Layout rules.** Phone and tablet layouts are designed separately: pages decide between one and two columns from the *available* width (`TwoColumn` switches at 680 px of content width, so the tablet rail is accounted for), card lists become `AdaptiveWrapGrid` columns (masonry: each card goes under the shortest column, so cards of different heights leave no gaps), and reading content (scripture, threads, forms) is centred at `kReadingMaxWidth`. Fixed heights that contain text are scaled with `MediaQuery.textScalerOf`.

**Visual review.** `flutter test test/presentation/screens_test.dart --dart-define=SCREENSHOTS=true` renders every smoke-tested screen inside the real shell at 390×1400, 834×1194 and 1194×834 with the real fonts, and writes PNGs to `build/screenshots/` (in that mode the profile case reports "Profile" twice, nav label plus heading; that failure is expected).
