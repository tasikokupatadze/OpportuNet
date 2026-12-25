# OpportuNet

OpportuNet helps students in Georgia find extracurricular opportunities without searching across dozens of separate sites. The app brings listings, an academic calendar, and a student community together in **Georgian and English**.

Built with Flutter and Firebase for Android, iOS, and the web. The web build is deployed through Vercel.

## What you can do

- **Find opportunities:** Browse exchange programs, national and international olympiads, volunteering, camps, scholarships, and grants. Filter by subject, save listings, and keep track of deadlines.
- **Plan what to study next:** Explore specialized schools and roadmaps organized by subject or goal.
- **Connect with other students:** Share posts, comment, and discover what others are working on.
- **Stay on top of dates:** Check the shared academic calendar and receive in-app and push alerts for new posts and calendar events, a daily push about new opportunities that match your interests, and reminders before the deadlines of saved ones.
- **Ask AI:** Get answers to questions in chat. Organizers can also use AI to draft listings; automatically collected drafts go into a review queue before publication.

## Project structure

| Path | Purpose |
| --- | --- |
| `lib/` | Flutter screens, authentication, localization, and notification handling |
| `functions/` | AI chat and listing drafts, scheduled opportunity collection, and analytics aggregation |
| `notification-functions/` | Notification delivery, deadline reminders, and cleanup of comments on deleted posts |
| `firestore.rules` | Firestore access rules for students, organizers, and administrative workflows |
| `test/` | Flutter unit and widget tests |

The Flutter app uses Firebase Authentication, Cloud Firestore, Cloud Storage, and Firebase Cloud Messaging. The two Cloud Functions codebases share data through Firestore. AI requests are handled on the server using Anthropic.

## Run locally

You'll need the Flutter SDK, Git, and access to a Firebase project configured for the platform you're testing. For backend development, you'll also need Node.js and the Firebase CLI. Check `pubspec.yaml` and the backend package manifests for version requirements.

```bash
git clone https://github.com/tasikokupatadze/OpportuNet.git
cd OpportuNet
flutter pub get
flutter run -d chrome
```

To run on mobile, select a connected device or emulator from `flutter devices` and run `flutter run -d DEVICE_ID`, replacing `DEVICE_ID` with its listed ID.

### Firebase setup

- Use a development Firebase project and configure the app for the platforms you want to run. If you're using a different project from the one in the repository, regenerate `lib/firebase_options.dart` with FlutterFire.
- Enable email/password and Google sign-in, and set up Firestore and Cloud Storage. Configure Cloud Messaging for any platform where you want to test push delivery.
- Store `ANTHROPIC_API_KEY` in Firebase as a server-side secret for the AI functions. Do not put it in the Flutter app or commit it to the repository.
- Apply the repository's Firestore rules to your development project before testing role-based behavior.

## Checks

```bash
flutter analyze
flutter test
```

The backend codebases have separate Node tests for AI, listing collection, analytics, and notifications. Run the test scripts from their respective package directories. Pull requests are scanned with CodeQL.

## License

OpportuNet is released under the MIT License.
