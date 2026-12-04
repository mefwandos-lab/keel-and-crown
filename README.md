# Keel & Crown

Flutter app for iOS and Android: bottle inventory and personal liquor scoring.

## Phase 1 MVP (this build)

- **Age gate** (21+), shown once per device; an under-age answer stays blocked.
- **Email sign-in**: create account (sends a verification email), sign in, password reset, sign out.
- **Bottle inventory**: add by photo (camera or library) plus details, or fully manual. Fields follow App Project Plan 5.1: brand, age statement, type (Role is derived), volume, ABV (proof is computed), retail and secondary price, quantity, fill status and % left, dates acquired and opened, production terms per category, additive-free flag for tequila and mezcal, tasting notes (Nose / Palate / Finish plus word-bank tags for base spirits; Sweetness / Body / Flavor tags for modifiers), personal notes.
- **Duplicate check**: same brand + age statement + volume offers "Add 1 to existing" or "Add as new" (section 6.2).
- **Inventory numbers** auto-assigned per alcohol type (ready for DDD later).
- **Collection**: home dashboard (totals, value, open bottles, recent, top scored), searchable grid with role filters and sorting, bottle detail with Details / Tasting / Score tabs (Addendum 5.1a), edit, duplicate, delete.
- **Scoring**: see below.
- **Store requirements**: draft privacy policy in-app, account deletion (bottles, photos, profile and login), "Help Shape Future Batches" opt-in, off by default.
- **Look**: Muted Amber skin, no mascot. All colors live in `lib/theme.dart` as a `KcSkin`; other skins are one more `KcSkin`.

Phase 2 (not here): cocktails, locations, community ratings, DDD and games, contests, skin switching, barcode scanning, AI label reading.

## Scoring system

`lib/models/scoring.dart` holds the scoring system as data: criteria, each with a range, step and weight, and the scale of the final score. The score screen is generated from it. **The current criteria are a placeholder** until Duane's own system is dropped in. Each saved score records which system made it, so old scores are never silently reinterpreted.

## Run it without Firebase (demo mode)

```
flutter run --dart-define=KC_DEMO=true
```

Everything is kept in memory; any email and an 8+ character password create an account.

## Firebase setup (one time, needs Duane's Google account)

1. Go to https://console.firebase.google.com, **Add project**, name it `keel-crown`.
2. Upgrade to **Blaze** (Settings > Usage and billing). Photo storage requires it.
3. **Set a budget alert right away**: Google Cloud console > Billing > Budgets & alerts > Create budget (for example $25/month with alerts at 50%, 90%, 100%). Blaze has no hard spending cap.
4. **Authentication** > Get started > enable **Email/Password**.
5. **Firestore Database** > Create database (production mode, a US region).
6. **Storage** > Get started (same region).
7. On a computer with Flutter installed:
   ```
   dart pub global activate flutterfire_cli
   npm install -g firebase-tools
   firebase login
   flutterfire configure --project=<your-project-id> --platforms=ios,android
   firebase deploy --only firestore:rules,storage
   ```
   `flutterfire configure` replaces the placeholder `lib/firebase_options.dart` and adds the iOS/Android config files.
8. `flutter run` on a phone or simulator.

## Develop

```
flutter pub get
flutter analyze
flutter test
```

## Layout

```
lib/
  main.dart               startup, picks Firebase or demo services
  app.dart                age gate > sign-in > app
  theme.dart              skins (Muted Amber)
  models/                 alcohol types and roles, bottle, scoring
  services/               auth, bottle repository, photo storage, age gate
  screens/                age gate, sign-in, inventory, bottle form/detail, score, profile
  widgets/                shared pieces (photo, wax-seal score, tag picker)
firestore.rules           owner-only access to users/{uid} and their bottles
storage.rules             owner-only photos, images only, 5 MB max
```
