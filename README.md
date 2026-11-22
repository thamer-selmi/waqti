# Waqti | وقتي

> **Focus. Plan. Repeat.**

Waqti is a privacy-first productivity app for managing focus sessions, tasks, and recurring habits in one place. Built with Flutter, it supports English and Arabic, including right-to-left layouts and light or dark appearance.

## What Waqti does

### Focus

- Run a Pomodoro-style focus timer with focus, short-break, and long-break phases.
- Choose a preset or set custom lengths for every phase.
- Choose how many focus sessions happen before a long break.
- Pause, resume, reset, or skip a phase.
- Keep the timer accurate after leaving and returning to the app by calculating time from the saved phase end time.
- Review today’s completed focus time and recent sessions.

### Tasks

- Add tasks with notes, due dates, and low, medium, or high priority.
- Browse tasks by Today, Upcoming, All, or Completed.
- Filter any task view by priority.
- Use the month calendar to see task markers and view a selected day’s agenda.
- Swipe to complete or delete tasks, with an undo action after deletion.

### Habits

- Create daily, weekly, or monthly habits.
- Set intervals, selected weekdays, day-of-month schedules, and a daily target count.
- Track completion, current streak, best streak, and recent consistency.
- See a summary of today’s habit progress and 30-day consistency.
- Archive a habit to keep its history, restore it later, or permanently delete it and its progress.

### Personal experience

- English and Arabic, including RTL support.
- System, light, and dark themes.
- Responsive bottom navigation on phones and navigation rail on larger screens.
- Local-only data storage with no account or analytics.

## Screenshots

Add your screenshots here before publishing the repository.

| Home | Focus | Tasks | Habits |
| --- | --- | --- | --- |
| `docs/screenshots/home.png` | `docs/screenshots/focus.png` | `docs/screenshots/tasks.png` | `docs/screenshots/habits.png` |

## Tech stack

| Area | Technology |
| --- | --- |
| Framework | Flutter and Dart |
| State | Riverpod |
| Navigation | go_router |
| Storage | shared_preferences |
| Localization | Flutter localization and intl |
| UI | Material 3 |

## Getting started

### Requirements

- Flutter SDK compatible with Dart `^3.6.0`
- Android Studio, Xcode, or a supported Flutter device/browser target

### Run the app

```bash
git clone https://github.com/<your-username>/waqti.git
cd waqti
flutter pub get
flutter run
```

### Useful commands

```bash
# Check code quality
flutter analyze

# Run tests
flutter test

# Regenerate localization code after changing an ARB file
flutter gen-l10n

# Build an Android release APK
flutter build apk --release
```

## Project structure

```text
lib/
├── app/                         # App shell, router, theme
├── core/                        # Shared providers and utilities
├── domain/
│   ├── entities/                # Task, habit, and focus models
│   └── usecases/                # Recurrence and habit statistics
├── features/
│   ├── home/                    # Daily dashboard
│   ├── pomodoro/                # Focus timer and session history
│   ├── tasks/                   # Task list and calendar
│   ├── habits/                  # Habit tracking and progress
│   ├── settings/                # Language and appearance preferences
│   └── productivity/            # Local state and persistence
└── l10n/                        # English and Arabic translations
```

## Architecture

```mermaid
flowchart TD
  Screens[Flutter screens] --> State[Riverpod state]
  State --> Domain[Domain entities and use cases]
  State --> Storage[Local device storage]
  Screens --> L10n[English and Arabic localization]
```

## Privacy

Waqti does not require an account and does not include analytics or a backend service. Tasks, habits, focus settings, and session history are stored locally on the device.

## Current storage model

The app currently stores productivity data using the platform’s local preferences store. This keeps setup simple and private for a personal productivity app. SQLite storage, backup/export, reminders, and notifications are planned improvements for a future release.

## Roadmap

- [ ] Local notifications for focus phases and reminders
- [ ] Task recurrence and reminders
- [ ] Habit history calendar and charts
- [ ] Backup and restore
- [ ] SQLite persistence for larger datasets
- [ ] Automated test coverage and CI

## Contributing

Contributions and feedback are welcome. For a feature request or bug report, please open an issue with a clear description and steps to reproduce when relevant.

## License

Released under the [MIT License](LICENSE).
