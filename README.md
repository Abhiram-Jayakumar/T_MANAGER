# T-Manager

A Flutter productivity & personal-finance app with an AI assistant. Manage
tasks, run focus sessions, track money, and get AI-powered suggestions — all in
one Deel-inspired UI.

> Runs on a local/mock backend out of the box (no setup required). Flip one flag
> to switch to **Firebase Auth + Cloud Firestore**.

## Features

- **Tasks** — create, categorize, prioritize, set reminders, and track time per task.
- **Focus** — Pomodoro-style focus sessions with a live timer and weekly stats.
- **Money** — transactions, liabilities/EMIs, planned entries, and finance insights.
- **AI Assistant** — chat advisor and task suggestions powered by Groq.
- **Insights** — productivity, finance, and gamification stats with charts.
- **App Blocker** — Android accessibility service to block distracting apps during focus.
- **Notifications & Alarms** — local reminders and alarm screen.

## Tech stack

- **Flutter / Dart** (Android-first; iOS & web scaffolding included)
- **Firebase** — Authentication + Cloud Firestore (optional backend)
- **Groq** — AI chat & suggestions

## Getting started

```bash
flutter pub get
flutter run
```

This launches the app on the **local/mock backend** — no Firebase or AI keys
needed. Sample data is seeded automatically.

### Enable the AI assistant (Groq)

The Groq API key is read from a gitignored `env.json` (fed via
`--dart-define-from-file`). Copy the template and add your key:

```bash
cp env.example.json env.json
# edit env.json and set your GROQ_API_KEY
```

Then run with the VS Code launch config **"T-Manager (Groq)"**, or:

```bash
flutter run --dart-define-from-file=env.json
```

### Enable the Firebase backend

The Firebase integration is fully written. To switch from local to Firebase, see
[FIREBASE_SETUP.md](FIREBASE_SETUP.md). In short: run `flutterfire configure`,
enable Auth + Firestore in the console, deploy [firestore.rules](firestore.rules),
and flip `AppConfig.backend` to `AppBackend.firebase` in
[lib/app_config.dart](lib/app_config.dart).

## Configuration & secrets

These files hold project keys and are **gitignored** — they are not in the repo.
Recreate them from the checked-in templates (or via `flutterfire configure`):

| File | Template |
|------|----------|
| `env.json` (Groq key) | `env.example.json` |
| `lib/firebase_options.dart` | `lib/firebase_options.dart.example` |
| `android/app/google-services.json` | `android/app/google-services.json.example` |

## Project structure

```
lib/
  data/        repositories (local + Firestore implementations)
  models/      domain models (Task, Money, Liability, …)
  screens/     UI screens (tasks, focus, money, ai, insights, …)
  services/    auth, AI, notifications, app blocker
  state/       stores & controllers
  theme/       design tokens (colors, spacing, typography)
  widgets/     shared UI components
test/          unit & widget tests
```

## Tests

```bash
flutter test
```
