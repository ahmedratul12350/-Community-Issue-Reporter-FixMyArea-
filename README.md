# FixMyArea

FixMyArea is a Flutter app for reporting neighbourhood issues and following
their progress. Residents can report problems, find similar reports, upvote
issues, and discuss updates. Administrators can prioritize reports and record
status changes.

## Features

- Email/password registration and sign-in, with resident profiles and areas.
- Live issue feed with status, category, and area filters and sorting by
  newest, recently updated, or most upvoted.
- Similar open-issue suggestions before a report is submitted.
- Issue details with comments and an append-only status timeline.
- Upvotes stored as per-user vote documents and updated transactionally with
  the issue counter.
- Anonymous reports that keep reporter ownership information in a private
  Firestore document.
- Reporter editing and deletion while an issue is still reported.
- Duplicate linking, reopen requests on resolved issues, and an admin queue
  with status notes and priority.
- Admin dashboard with status counts and resolution-time statistics.

## Tech stack

### UI reference

The blue theme, authentication layouts, illustrated home screen, menu-card grid,
and shared headers are adapted from
[Academix by Shishir707 and contributors](https://github.com/Shishir707/Flutter_CSC464_Flutter_Final_Project-Group10-Section2-P005).
The original home illustration is retained in `assets/images/reference_home.png`
for reference; the visible artwork is a custom neighborhood vector scene in
`lib/community_art.dart`, also animated on the opening splash screen. A matching
web loading screen avoids a white flash before Flutter starts.
Academic features are mapped to FixMyArea features; Firebase configuration,
security rules, and reporting data remain specific to this project.

- Flutter and Dart
- Provider for application state
- Firebase Authentication (Email/Password)
- Cloud Firestore

## Mobile layout checks

`flutter test` includes portrait layouts at 320, 360, 390, and 430 pixels wide,
landscape at 844 × 390, and 150% text scaling. It covers authentication, the
home menu, reporting form, profile, long report cards, and splash lifecycle.
The menu keeps three columns on wide screens and uses two on narrow phones.
These are automated widget checks, not a substitute for real-device testing.

### Branding and motion

- Original map-pin/house/check logo for Android (including adaptive icons), iOS,
  web, and in-app headers. `tools/generate_app_icons.py` regenerates PNGs using Pillow.
- Poppins Regular, Medium, SemiBold, and Bold are bundled locally under
  `assets/fonts/`, with the SIL Open Font License included. No runtime font
  download or system-font dependency for the app's Latin text.
- Login and home illustrations include swaying residents, a pointing-arm gesture,
  cartoon blinks/smiles, squash-and-stretch map pins, sparkle accents, a traveling
  report marker, and moving notification/plant details.
  Menu cards have staggered entrances,
  hover/press feedback, and primary buttons have press/loading transitions.
  Motion follows the device's reduced-motion preference.

## Requirements

- Flutter SDK with Dart 3.5 or later
- A Firebase project with Email/Password Authentication and Cloud Firestore
- Firebase CLI for deploying Firestore rules and indexes

The app has been configured for Firebase project
`community-issue-reporter-4587f`. Firebase client configuration is included in
`lib/firebase_options.dart` and `android/app/google-services.json`.

## Run the app

From the project directory:

```shell
flutter pub get
flutter run -d chrome
```

For Android, install the Android SDK and run `flutter run -d android`. iOS
builds require macOS and Xcode.

## Firebase setup

1. In the Firebase console, open the project and enable **Authentication >
   Sign-in method > Email/Password**.
2. Create a Cloud Firestore database if one does not already exist.
3. Sign in with the Firebase CLI and deploy the checked-in rules and indexes:

   ```shell
   firebase login
   firebase deploy --only firestore:rules,firestore:indexes
   ```

   The default Firebase project is set in `.firebaserc`.
4. To grant administrator access, register the intended admin in the app, copy
   their UID from **Firebase Console > Authentication > Users**, and create a
   Firestore document at `admins/{USER_UID}`. Add an `addedAt` timestamp field.
   Admin documents must be created by a trusted administrator in the Firebase
   console or another privileged environment; client-side writes are denied by
   the rules.

The report form's area options are currently seeded in `lib/models.dart`
(`Central`, `Northside`, `Riverside`, and `West End`); Firestore `areas`
documents are not required by the current app.

### Using a different Firebase project

Create a Firebase project, enable Email/Password Authentication and Firestore,
then configure the Flutter platforms from this directory:

```shell
dart pub global activate flutterfire_cli
flutterfire configure --project YOUR_FIREBASE_PROJECT_ID
```

Select the platforms you intend to build. This regenerates
`lib/firebase_options.dart` and platform-specific client configuration. Update
the default project in `.firebaserc` (or use `firebase use --add`), then deploy
the rules and indexes with the command above.

## Firestore structure

- `/users/{userId}` — resident profile.
- `/admins/{userId}` — admin membership; document existence grants the role.
- `/issues/{issueId}` — issue details, status, priority, and counters.
- `/issues/{issueId}/private/owner` — creator UID, kept separate from the
  publicly readable issue data.
- `/issues/{issueId}/votes/{userId}` — one vote document per user and issue.
- `/issues/{issueId}/timeline/{entryId}` — immutable status-history entries.
- `/issues/{issueId}/comments/{commentId}` — comments and reopen requests.
- `/users/{userId}/issueViews/{issueId}` — last-seen status timestamp.

Security rules are in `firestore.rules`; composite indexes are in
`firestore.indexes.json`. Deploy them before using the app against a new
Firebase project.

## Security notes

Firebase client configuration is included so the client app can connect to
Firebase; it is not a substitute for access control. Firestore rules enforce
authentication, issue ownership, voting constraints, and admin-only actions.
Never commit Firebase Admin service-account keys, private keys, or other
server-side credentials. `.gitignore` excludes common local credential files.
