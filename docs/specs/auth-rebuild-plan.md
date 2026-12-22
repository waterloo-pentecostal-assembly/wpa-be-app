# Sign-in rebuild: plan

Status: **Phase 1 built and tested on dev; paused until noreply@wpa.church
is set up** (December 22, 2026). Covers wpa-be-app, wpa-be-firebase,
wpa-be-admin, wpa-be-bible-proxy, and the Google Workspace setup for
noreply@wpa.church (`wpa-be-firebase/docs/noreply-email-setup.md`). Update
this file as phases land.

## Resume here (state on December 22, 2026)

**Code:** committed on a `sign-in-codes` branch in wpa-be-app,
wpa-be-firebase, wpa-be-admin-2 and wpa-be-bible-proxy (pushed to GitHub, not merged into `dev`). wpa-be-app's commit also contains the Bible version
changes (NIV fallback, ignoring a preferred version the proxy no longer
allows).

**Deployed to dev (`wpa-be-app-dev`), December 22:**
- functions `sendSignInCode`, `verifySignInCode`, `sendEmailChangeCode`,
  `confirmEmailChange`, `userApproved`, `newDeviceEngagementSub`,
  `newUserNotification`
- the TTL policy on `sign_in_codes.expire_at`
- dev sends no email (`MAIL_TRANSPORT` unset, so `log`): codes are in the
  function logs. `firebase functions:log --project wpa-be-app-dev --debug`
  and look for "Email (MAIL_TRANSPORT=log, not sent)" (`--only
  sendSignInCode` fails), or Firebase console → Functions →
  `sendSignInCode` → Logs.

**Tested:** the app's code sign-in on dev (Joshua, December 22): email →
code → name → waiting screen; sign out and back in.

**Not deployed anywhere:** `sendAdminSignInCode`, `verifyAdminSignInCode`
(the admin portal and proxy console code logins). Prod is unchanged.

**Setup done:** `mailer` service accounts created (Client IDs: prod
`107576432771807299207`, dev `106016404080018654323`, in Josh's doc). Josh's
instructions sent.

**Next steps, in order:**
1. Josh confirms: noreply@wpa.church created and licensed, both Client IDs
   authorized with `https://www.googleapis.com/auth/gmail.send`, SPF record
   added (`v=spf1 include:_spf.google.com ~all`).
2. Joshua, per project (dev first): enable the Gmail API (if not done), then
   IAM & Admin → Service Accounts → `mailer` → Principals with access →
   Grant access: `<project number>-compute@developer.gserviceaccount.com`
   (the functions' runtime account; check under Cloud Run → a function →
   Security) as **Service Account Token Creator**.
3. Claude:
   - Fix `functions-v2/.gitignore` (its `! .env.example` line has a stray
     space, and `.env*` hides the per-project files), then add
     `functions-v2/.env.wpa-be-app-dev` and `.env.wpa-be-app` with
     `MAIL_TRANSPORT=gmail-api`. They hold no secrets, so commit them.
   - Deploy to dev: `sendSignInCode`, `sendEmailChangeCode`,
     `sendAdminSignInCode`, `verifyAdminSignInCode`.
   - Send Joshua a test code; check Gmail's "Show original" for SPF, DKIM
     and DMARC passes.
4. Phase 2: branded HTML email (preview to Joshua first), then prod: merge
   the branches, deploy indexes and functions to `wpa-be-app` (with step 2
   done there), release the app, then remove "Use a password instead" from
   the admin portal and proxy console.

## Why

Signing up today is confusing:

- Sign up (name, email, password). The person isn't signed in, and isn't
  told that a pastor has to approve them.
- After approval, Firebase emails a "verify your email" link from
  `noreply@wpa-be-app.firebaseapp.com`. The link opens a generic Firebase
  page with a "Complete verification" button.
- Until then, sign-in just shows "User not verified" / "Email not verified".
- Password reset is another long link to the same generic page.

Prod (December 21): 1,840 users, 1 sign-up waiting (2 days old). Approval is
fast; the flow around it is the problem.

## The new experience

1. **Continue with email.** One screen for sign-in and sign-up: enter your
   email.
2. **Enter the code** we emailed you (6 digits, valid 10 minutes).
3. **New here?** Enter your name.
4. **Almost there.** New people wait for a pastor's approval on a screen that
   says so. When they're approved they get a notification, and the app opens
   by itself.

No passwords, no links, no websites. Later, "Continue with Google" and
"Continue with Apple" sit next to "Continue with email".

## Decisions

| | Decision |
|---|---|
| Pastor approval | **Keep** (`users/{uid}.is_verified`) |
| Passwords | **None in new builds.** Sign in with an emailed code |
| Firebase Auth | **Keep.** Our functions check the code, then give the app a Firebase custom token. After that it's a normal Firebase session, so rules, functions, the Bible proxy and the admin console are unchanged |
| Accounts | Found by email and keyed by **uid**. The 1,840 existing members sign in with a code at their current email, with no migration |
| Email sender | A setting: `log` (dev, code in the logs), `smtp` (e.g. a personal Gmail app password, for testing), `gmail-api` (**noreply@wpa.church**, prod) |
| Google and Apple | Phase 3 |
| Admin consoles | **The same codes.** The admin portal and the Bible proxy's `/debug` console sign in with a code emailed only to admins (`sendAdminSignInCode`, `verifyAdminSignInCode`); the answer never says whether an email is an admin. "Use a password instead" stays until codes can be emailed in prod |

## How code sign-in works

```
App                                Cloud Functions                    Firebase Auth
 │ sendSignInCode(email) ────────▶ save the code (hashed), email it
 │ verifySignInCode(email, code) ▶ check it → find the account by email,
 │                                 or create it (email confirmed)
 │ ◀──────────── custom token ──── createCustomToken(uid)
 │ signInWithCustomToken ─────────────────────────────────────────────▶ normal session
```

- **`sendSignInCode({ email })`**, callable, App Check enforced:
  - 5 codes per hour per email.
  - Always answers "sent", so it never reveals whether an account exists.
  - Saves `sign_in_codes/{sha256(email)}`:
    `{ code_hash: HMAC-SHA256(SIGN_IN_CODE_SECRET, email + code),
    expires_at: +10 min, attempts: 0 }`. A new code replaces the old one.
  - Emails the code.
- **`verifySignInCode({ email, code })`**, callable, App Check enforced:
  - In a transaction: missing, expired or 5 attempts → "This code has
    expired". Otherwise add 1 to `attempts`, then compare
    (`timingSafeEqual`).
  - Wrong code: "That code isn't right" plus the tries left.
  - Right code:
    - delete the doc (single use)
    - `getUserByEmail`, or `createUser({ email, emailVerified: true })`
    - refuse disabled accounts ("This account is disabled")
    - existing accounts get `emailVerified: true`
    - return `createCustomToken(uid)`
- **Rules:** clients can't read or write `sign_in_codes`. A TTL policy on
  `expires_at` cleans up.
- **Security:** 6 digits with 5 tries per code gives a 1 in 200,000 guess
  chance. Codes are rate limited and expire in 10 minutes. They're stored
  hashed with a secret.
- **App Store review:** `REVIEW_ACCOUNTS` (a function secret, e.g.
  `review@wpa.church:123456`) lets Apple's reviewers sign in without an
  inbox. Empty means off; turn it on only during reviews.

## Phases

### Phase 0: Setup

| Task | Who |
|---|---|
| noreply@wpa.church, domain-wide delegation, SPF record (`wpa-be-firebase/docs/noreply-email-setup.md`) | Josh |
| Gmail API enabled and a `mailer` service account (no key) in `wpa-be-app` and `wpa-be-app-dev`; send Josh their Unique IDs | Joshua |
| Give the functions' service account **Service Account Token Creator** on itself (needed for custom tokens and keyless Gmail) | Joshua |
| Secrets: `SIGN_IN_CODE_SECRET`, `REVIEW_ACCOUNTS`, and `SMTP_*` if testing with SMTP (`firebase functions:secrets:set`) | Joshua |
| App Check debug tokens for tester devices (dev) | Joshua |

Only the first two rows block Phase 2. Phase 1 runs on dev with the `log`
sender.

### Phase 1: Code sign-in and waiting for approval (dev)

**Functions (wpa-be-firebase)**
- `sendSignInCode`, `verifySignInCode` (above).
- `sendEmailChangeCode({ newEmail })` and `confirmEmailChange({ code })`,
  callable, signed in:
  - The code goes to the new address.
  - On success: update the email on the Firebase account and
    `users/{uid}.email`.
  - Refuse an email another account uses.
- Mailer (`functions-v2/src/mail/`) with the `log`, `smtp` and `gmail-api`
  senders (`MAIL_TRANSPORT`); plain-text email for now.
- **Approval:** when `is_verified` becomes true:
  - push "You're in! Your account was approved" to the user's devices
  - subscribe those devices to the user's notification topics
- **Topic privacy fix:** `newDeviceEngagementSub` subscribes a device to
  topics only once its user is approved. Otherwise people waiting would get
  posts (e.g. new prayer requests) before approval.
- `newUserNotification`: "Jane Doe signed up", which opens the approval
  queue.
- `sendVerificationEmail`: no change. New accounts already have a confirmed
  email, so it doesn't send to them; it keeps working for 3.0.1.
- **Tests:**
  - unit tests (codes, hashing, expiry, attempts, rate limits, review
    accounts, mailer)
  - emulator integration tests

**App (wpa-be-app)**
- **Continue with email:** email field, then the code screen:
  - one-time-code autofill, paste
  - "Resend code" after 60 s
  - "Check your spam folder"
  - "Use a different email"
- **New account:** "What's your name?" (first, last), which writes
  `users/{uid}` (unapproved). The same screen appears for any signed-in
  account without a profile.
- **Almost there** (new `/pending` route and `AuthStatus`):
  - ✓ Account created
  - ◻ Approval from the church team, "usually within a day or two; we'll send
    you a notification"
  - Signed in as **jane@example.com**, with Change email and Sign out
  - The app watches `users/{uid}` and goes straight in once approved.
- **Not approved** (an admin deleted the profile while the person waited):
  "Your sign-up wasn't approved. Contact the church office", with the
  office's help email from `links`.
- The device registers for notifications at sign-in, approved or not.
- **Profile → Change email** (code to the new address).
- **Removed:** the Sign up, Password reset and password fields, the
  "Registration Successful" dialog, and the email-verified check (with its
  extra verification email on every sign-in).
- **Facade:** `loadAccount()` returns signed out / waiting / no profile /
  approved; `watchAccount()`; `completeProfile()`. Approved users still go
  through the session, so the rest of the app doesn't change.
- **Docs:** SCREENS.md, FEATURES.md, ARCHITECTURE.md, CHANGELOG.

**Admin console (wpa-be-admin)**
- The "Active" filter means approved and not disabled (it meant "clicked the
  email link").

### Phase 2: noreply@wpa.church and prod

- Switch dev, then prod, to the `gmail-api` sender (after Phase 0).
- **Branded HTML email:** logo, colours, the code shown large, "expires in 10
  minutes", "didn't ask? ignore this", office contact. Joshua approves a
  preview.
- **Prod deploy:** rules, then functions, then the app release. Watch
  sign-ins for a week.

### Phase 3: Google and Apple

- **Setup (Joshua):**
  - enable both providers in Firebase (dev and prod)
  - Sign in with Apple capability, Services ID and key
  - Android SHA fingerprints
  - Google URL scheme on iOS
- **App:**
  - "Continue with Google" and "Continue with Apple" (`google_sign_in`,
    `sign_in_with_apple`)
  - The name comes from the provider (Apple shares it only once); otherwise
    "What's your name?"
  - An existing member with the same email lands in their account, since
    Firebase matches by email. With a different email, ask "Already have an
    account? Continue with email first" and connect it, so they don't get a
    second empty account.
  - Profile → Connect Google / Apple
  - Account deletion revokes Sign in with Apple (App Store rule)
- **Admin:**
  - the approval queue leads with the name (Apple's "Hide My Email"
    addresses aren't recognizable)
  - possible-duplicate hint for same-name sign-ups

### Later: retire passwords

Once prod emails codes, remove "Use a password instead" from the admin portal and the proxy console. The admin CLI (`wpa-be-admin` `adminSession.js`, used for Bible proxy calls) still signs in with a password; move it to codes too.

Once nobody uses 3.0.1 (consider a minimum-version prompt when 4.x ships):
- remove `sendVerificationEmail`
- turn off the Email/Password provider in Firebase

Until then, 3.0.1 keeps passwords and Firebase's reset and verification
links. Accounts created on new builds have no password, so they can't sign
in on 3.0.1.

## Fixing a wrong email

A mistyped email can't finish sign-up (the code never arrives). After that:
- **Signed in:** Profile → Change email.
- **Can't get in** (e.g. lost access to that inbox): the church office
  changes it in the admin console (exists today), then they sign in with a
  code at the new address.

## Ideas for later

- **Admin sign-in from the app** instead of an emailed code: (A) the app shows a short-lived code behind Face ID, (B) "Approve sign-in?" on the phone, or (C) scanning a QR code shown by the portal. Discussed December 22, 2026; parked in favour of emailed codes.

## Open questions

- The office contact shown in the app: is `links.helpEmail` right?
- `noreply@` or something friendlier (`app@`)?
- Google Workspace for Nonprofits (license cost)?
- Should admins be able to approve straight from the notification?
