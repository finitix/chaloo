# Chaloo by FINITIX

**Let's go together.**

A dark-themed Flutter travel-community app built around four live features:

| Feature | What it does |
| --- | --- |
| **Airpool** | Share airport cabs — post a flight, find compatible pools, connect, create a group, chat |
| **Travel Buddies** | Post a trip, discover travellers on the same route/date, connect and chat |
| **Train Friends** | Save your journey, see same-train companions, connect and chat. Seats stay private |
| **Cash Exchange** | Post a cash↔online exchange nearby, browse, connect and arrange in person |

Plus **groups**, a **chat inbox**, **notifications** and **My Plans**.

> **Honest status.** Community posts, groups and chat are stored in **Supabase**
> and update near-live via broadcast + periodic refresh. Sign-in uses the real
> **phone.email** verification flow and profiles live in Supabase. **No money
> moves** (Cash Exchange is a listing board), **no identity verification** is
> claimed, and **no push service** is connected. Compatibility scores are
> on-device heuristics, not verified matches.

---

## 1. Quick start

| Tool | Version used |
| --- | --- |
| Flutter | 3.47.x (stable) |
| Dart | 3.13.5 |
| Android SDK | Platform **37** + Build Tools |
| Java | Bundled with Android Studio (AGP 9.x) |

```bash
cd Chaloo
flutter pub get
flutter analyze
flutter run
```

Build an APK:

```bash
flutter build apk --release
# output: build/app/outputs/flutter-apk/app-release.apk
```

---

## 2. Backend setup (required once)

### 2.1 Run both migrations

Supabase dashboard → **SQL Editor → New query → Run**, in order:

1. `supabase/migrations/001_chaloo_profiles.sql`
   Creates `public.profiles`, profile RPCs (`chaloo_get_profile`,
   `chaloo_username_available`, `chaloo_upsert_profile`), and the **private**
   `kyc` storage bucket (upload-only).
2. `supabase/migrations/002_community_realtime.sql`
   Creates the community tables (airpool, buddies, train journeys, cash
   exchange, groups, conversations, messages, reports) plus every
   `SECURITY DEFINER` RPC the app calls, and the realtime broadcast setup.

If 002 is missing the app shows a cloud warning and community features stay
empty — nothing fails silently.

### 2.2 Environment values

`lib/core/config/backend_config.dart` holds only **publishable** values:

- Supabase project URL and **publishable (anon) key**
- phone.email **client id** (the API key is intentionally not in the app)
- OpenStreetMap / Nominatim / OSRM endpoints

> **Never bundle the Supabase secret/service key or the phone.email API key in
> the APK.** They bypass RLS and can read every row and stored file. If a secret
> key was ever shared or committed, rotate it in
> Supabase → Project Settings → API.

### 2.3 phone.email OTP

The number and code are entered in Chaloo's own screens:

```
POST https://auth.phone.email/submit-login
  phone_country=+91, phone_no=<10 digits>, client_id, redirect_url=

POST https://auth.phone.email/verify-login
  otp=<6 digits>, client_id, device=<persistent-uuid>,
  ue=<0|1>, flag_allow_auth_name=<from submit-login>
```

`submit-login` returns a `PHPSESSID` cookie that ties the OTP to the session.
`verify-login` returns `flag: 1` only when the code is correct, which is the
app's proof that the number is verified. The app never generates, compares or
stores an OTP. After verification an existing profile opens Home; a new number
goes to profile setup.

### 2.4 Identity model for community data

There is **no Supabase Auth session** in the app yet. Community identity is

```
user_ref = sha256(digits of verified phone)
```

computed on the device. Raw phone numbers never reach the community tables and
are never returned by any RPC.

> **Known limitation:** because RPCs are callable with the publishable key and
> no signed JWT, a caller who knows another `user_ref` could pass it. This is
> acceptable for a pre-release build but **must** be replaced with short-lived
> JWTs issued after phone.email verification before public launch.

### 2.5 Realtime model

- RPCs are the source of truth; all reads/writes go through them.
- Clients subscribe to the public broadcast channel `chaloo-community`.
- A broadcast only says *"something changed"* (plus an optional conversation
  id). Message bodies are always fetched through membership-checked RPCs.
- Periodic refresh (about every 20–25 s) and 8 s chat polling cover missed
  broadcasts. There is no push notification service.

---

## 3. What is in the app

### Authentication and onboarding
1. **Splash** — brand artwork, dark overlay, loader.
2. **Mobile number** — Chaloo's own screen → phone.email sends the SMS.
3. **OTP** — entered in-app and verified by phone.email.
4. **New vs existing** — existing profile → Home; new number → profile setup.
5. **Profile setup** — name, unique username, gender, DOB, ID *type*, and a
   live **front-camera selfie**. On-device ML Kit confirms a face is visible
   (a presence check, **not** liveness or identity verification). Gallery is
   disabled for the selfie step.
6. **Save** — profile upserted via RPC; ID image and selfie uploaded to the
   private `kyc` bucket. Documents are never stored locally, logged or exposed
   to other users, and the app never claims they were verified.

### Main navigation
- **Home** — greeting, notification badge, live counts for the four features,
  cloud status banner with retry, nearby buddies preview and chats shortcut.
- **My Plans** — your airpool post, buddy post, train journey, exchange posts
  and groups in one place, with pull-to-refresh.
- **Explore** — hubs for Airpool, Buddies, Train Friends and Cash Exchange plus
  community lists.
- **Chats** — inbox with unread counts and per-conversation threads.
- **Profile / Settings** — edit profile, saved places, payment *preference*
  (no processing), emergency contact, notification/privacy toggles,
  help/FAQ, terms, privacy, About, reset and logout.

### Community flows
- **Airpool** — create a pool request, browse compatible requests, open
  details, connect (creates a conversation), create a group for the trip, and
  coordinate in group chat.
- **Travel Buddies** — post a trip, browse sorted by local compatibility,
  connect, chat, view connected buddies, create groups.
- **Train Friends** — save a journey, see same-train/same-day companions,
  connect and chat. Exact seats and phone numbers are never shown publicly.
- **Cash Exchange** — create a cash→online or online→cash listing, browse and
  filter nearby, connect/chat, cancel or mark complete. Introduction only: no
  escrow, no money movement, no banking credentials requested.
- **Groups** — chat with every member; plans stay inside the group.
- **Reports** — in-app report actions for buddies, train friends and chats go
  to the Supabase moderation queue (`chaloo_reports`).

---

## 4. Deleted feature

**Book a Ride** has been removed completely: screens, routes, models,
repositories, mock rides, fare splitting, payments and ride tracking. Removed
files are kept outside the build in `removed-ride-feature/` for reference only.

---

## 5. Working vs limited

### Really works
- phone.email mobile verification with a persistent device id.
- Supabase profile read/upsert, username uniqueness, private KYC upload.
- Airpool / buddies / train / exchange create, list, connect, group and chat
  flows backed by real RPCs.
- Near-live updates through broadcast plus periodic refresh.
- On-device compatibility estimates.
- Local persistence of profile cache, preferences, saved places and session.

### Limited or simulated
- **Identity** — ID images and selfies are uploaded but **not verified**.
- **Payments** — no gateway and no money movement; the payment screen stores a
  preference only.
- **Push notifications** — in-app activity only; no FCM/APNs.
- **Compatibility** — local heuristics (same date/route/interests/budget), not
  a verified match or safety rating.
- **Auth hardening** — community RPCs are not yet bound to a signed user
  session (see 2.4).

---

## 6. Privacy and security decisions

- No real money is processed in the frontend.
- No UPI PIN, card number, CVV, banking password or banking OTP is collected.
- No OTP is generated, compared or stored by the app.
- Government-ID numbers are not asked for or persisted.
- ID images and selfies go to a **private** bucket under `sha256(phone)` with
  upload-only policies and no download policy.
- Phone numbers are hidden by default in community views.
- Train seat numbers are private.
- Blocking is enforced by the backend; reports go to a moderation queue.
- Only the publishable Supabase key ships in the client.

---

## 7. Architecture

```
lib/
├── main.dart                 # bootstrap, Supabase init, providers
├── app.dart                  # MaterialApp.router, dark theme
├── core/                     # config, routing, theme, utils, shared widgets
├── data/
│   ├── models/               # profile, community, chat, notification models
│   └── repositories/         # auth/profile/prefs persistence interfaces
├── services/
│   ├── community_service.dart  # Supabase RPC client + broadcast
│   ├── supabase_service.dart   # profile + storage RPCs
│   ├── phone_auth_service.dart # phone.email verification
│   └── match_service.dart      # on-device compatibility heuristics
├── state/
│   ├── session_controller.dart # auth, profile, preferences
│   └── app_controller.dart     # community state, chat, notifications
└── features/                   # airpool, buddies, train, exchange, groups,
                                # chat, home, plans, explore, profile,
                                # settings, notifications, auth, splash, shell
```

**State:** `provider` (`ChangeNotifier`).
**Navigation:** `go_router` with an auth redirect guard and an indexed-stack
shell (`Home · My Plans · Explore · Profile`) plus full-screen community routes.
**Backend client:** `CommunityService` calls one parallel batch of six RPCs per
refresh (`airpool`, `buddies`, `train`, `exchange`, `groups`,
`conversations`) and falls back to polling if broadcast is missed.

---

## 8. Build

```bash
flutter analyze          # expect 0 errors
flutter test             # widget smoke tests
flutter build apk --release
```

The release APK currently uses the **debug signing config** so it can be
installed directly on a personal phone. Replace it with a private keystore
before any distribution.

---

## 9. Troubleshooting

| Symptom | Fix |
| --- | --- |
| Community lists are empty / cloud warning | Run migration `002_community_realtime.sql` in the Supabase SQL Editor |
| “Cloud table missing” on profile | Run migration `001_chaloo_profiles.sql` |
| Profile saves locally but not to Supabase | Confirm the `kyc` bucket and RPC grants from 001 exist |
| OTP does not arrive | Check connectivity to `auth.phone.email`; provider may rate-limit (wait ~3 min) or run out of SMS credit |
| Realtime feels delayed | Broadcast may be missed; the app refreshes every ~20–25 s, and chat every 8 s |
| Stale local state | Settings → Reset device, or `adb shell pm clear com.finitix.chaloo` |

---

© FINITIX — Chaloo. Pre-release build; not a production transportation,
payment or identity-verification service.
