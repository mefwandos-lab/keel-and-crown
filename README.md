# Keel & Crown

Flutter app for iOS and Android: bottle inventory and personal liquor scoring.

## Phase 1 MVP (this build)

- **Age gate** (21+), shown once per device; an under-age answer stays blocked.
- **Email sign-in**: create account (sends a verification email), sign in, password reset, sign out.
- **Bottle inventory**: add by photo (camera or library) plus details, or fully manual. Fields follow App Project Plan 5.1: brand, age statement, type (Role is derived), volume, ABV (proof is computed), retail and secondary price, quantity, fill status and % left, dates acquired and opened, production terms per category, additive-free flag for tequila and mezcal, tasting notes (Nose / Palate / Finish plus word-bank tags for base spirits; Sweetness / Body / Flavor tags for modifiers), personal notes.
- **AI label reading**: after a photo of a new bottle, Gemini (Firebase AI Logic, `lib/services/label_reader.dart`) reads the label and fills in brand, type, sub-style, age, ABV, volume and production fields it is sure of. On edits, "Fill in from label" only fills empty fields. Needs Firebase AI Logic switched on (Gemini Developer API) in the console.
- **Pours**: score something you don't own (a bar, a friend's house, a cruise). "Score a pour" on the home page takes a photo or name plus where you had it, then goes straight to scoring. Pours (`owned: false`) count in scores, rankings and the community score, but not in cellar totals, value or inventory numbers. "I bought this" moves a pour into the cellar.
- **Paste scores**: paste many score lines at once (Duane's one-line format, or rows copied from a spreadsheet; blind and judge columns optional). The AI sorts the names into type and sub-style for review, then they are saved as pours, or added to an existing bottle or pour with the same name.
- **Duplicate check**: same brand + age statement + volume offers "Add 1 to existing" or "Add as new" (section 6.2).
- **Inventory numbers** auto-assigned per alcohol type (ready for DDD later).
- **Collection**: home dashboard (totals, value, open bottles, recent, top scored), searchable grid with role filters and sorting, bottle detail with Details / Tasting / Score tabs (Addendum 5.1a), edit, duplicate, delete.
- **Scoring**: Duane's 100-point system, with My, Group and Community scores. See below.
- **Store requirements**: draft privacy policy in-app, account deletion (bottles, photos, profile and login), "Help Shape Future Batches" opt-in, off by default.
- **Look**: Muted Amber skin, no mascot. All colors live in `lib/theme.dart` as a `KcSkin`; other skins are one more `KcSkin`.

Phase 2 (not here): remote Group Tastings, cocktails, locations, community reviews and comments, DDD and games, contests, skin switching, barcode scanning.

## Scoring (Duane's system)

`lib/models/scoring.dart` is the single source of truth:

- Nine whole-number criteria summing to 100: Look 5, Nose 15, Palate 20, Mouthfeel 5, Finish 15, Balance and Integration 15, Complexity and Development 15, Price 7, Availability 3. Liquid Score = Nose through Complexity (max 85). Value = Price + Availability (max 10).
- Tiers: Crown 90+, Duke 80+, Baron 70+, Knight 60+, Squire 50+, Banished under 50.
- Every criterion's rubric anchors are shown live while scoring, plus what to look for per spirit (whiskey, tequila, gin, rum, from `scoring_guidance.dart`) and common flaws. The tequila blanco balance note is marked PROPOSED.
- Totals, Liquid and tier are always computed from the nine scores, never typed. Out-of-range scores are rejected.
- Blind is stored as a flag only.
- Paste Duane's one-line format (`New Score, not blind, Aberlour 18 Year Double Cask, Duane, 4, 14, 18, 4, 14, 13, 14, 4, 3`) to fill the form.
- Rankings per category and sub-style; ties break on Liquid, then Palate, Balance, Finish, Complexity, Mouthfeel, Nose (`tiebreakOrder`, PROVISIONAL). Number one holds the Crown Jewel, shared on a tie.

### Three scores per bottle

| Score | What it is | Phase 1 |
|---|---|---|
| **My Score** | The account holder's own latest entry. | Yes |
| **Group Score** | Average of every judge's latest entry. | Judges scoring on the same phone ("Guest judge"). Remote, any-time Group Tastings come next (below). |
| **Community Score** | Average of every account's My Score for the same product. One voice per account, anonymous. | Yes. Opt-out in Profile withdraws your ratings. |

A rescore replaces that judge's current entry; older entries stay in the log marked "not current". Identical entries from two judges are flagged (the duplicate-entry slip).

### Next: remote Group Tastings (designed, not built)

A user starts a Group Tasting and shares an invite code. Members join from their own phones and add scores whenever they like; no one has to be together or score at the same time.

```
groups/{groupId}                 name, ownerUid, memberUids[], inviteCode, createdAt
groups/{groupId}/scores/{uid}_{productKey}
                                 the member's current entry for that product
                                 (nine scores, judge name, date, blind)
inviteCodes/{code}               groupId (lets a user find a group to join)
```

Group Score = average of member entries for a product in that group. Rules: only members read a group; each member writes only their own score docs.

## Run it without Firebase (demo mode)

```
flutter run --dart-define=KC_DEMO=true
```

Everything is kept in memory; any email and an 8+ character password create an account.

## Firebase (done, December 2026)

Project **keel-and-crown-app** on the Blaze plan with a $10/month budget alert. Email/Password sign-in is on, Firestore (`nam5`) and Storage are created, and `firestore.rules` / `storage.rules` from this repo are published. The app settings are in `lib/firebase_options.dart` (also `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist` for reference). These are public identifiers, not secrets.

If you change the rules files, paste them into the console's Rules tabs (or run `firebase deploy --only firestore:rules,storage`).

Run against Firebase on a phone or simulator: `flutter run`.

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
firestore.rules           owner-only users/{uid} and bottles; anonymous community ratings
storage.rules             owner-only photos, images only, 5 MB max
```
