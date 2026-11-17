# Waqti | وقتي

**Focus. Plan. Repeat.** A private productivity companion built with Flutter for English and Arabic speakers.

Waqti brings a focus timer, a practical task list, and repeatable habits together in one calm, mobile-friendly app. It supports light and dark themes, right-to-left Arabic layouts, and local persistence.

## Features

- **Focus:** timestamp-based Pomodoro timer, three presets, short and long breaks, optional automatic phase starts, and a daily session history.
- **Tasks:** create, edit, prioritize, and complete tasks; add due dates; use a month calendar with task markers and a selected-day agenda; sort into Today, Upcoming, All, and Completed; swipe to complete or delete and undo a deletion.
- **Habits:** daily, selected weekdays, or monthly schedules; every-N-day/week/month intervals; per-day targets; completion tracking; streaks; and archive/restore.
- **Home:** today’s focus time, due task and habit counts, quick completion, and a shortcut into Focus.
- **Preferences:** English or Arabic, system/light/dark appearance, remembered on this device.
- **Privacy:** no account, analytics, or app network requests. Productivity records are stored on device.

## Run locally

Install the Flutter SDK, then from the project folder run:

```sh
flutter pub get
flutter run
```

To generate localization files after changing the ARB translations:

```sh
flutter gen-l10n
```

The project currently targets Android, iOS, web, and desktop through Flutter. The experience is designed primarily for phones.

## Project structure

```text
lib/
├── app/                 # App shell, routes, theme
├── core/                # Shared providers and helpers
├── domain/              # Task, habit, focus models and statistics
├── features/            # Home, Focus, Tasks, Habits, Settings, local state
└── l10n/                # English and Arabic translations
```

```mermaid
flowchart TD
  UI[Flutter screens] --> State[Riverpod productivity state]
  State --> Domain[Task, habit and focus models]
  State --> Local[On-device preferences]
  UI --> L10n[English and Arabic localization]
```

## Local data

The current release serializes task, habit, timer, and session state into the platform’s local preferences store. Nothing is sent to a server. This is appropriate for the current personal-use feature set; a SQLite-backed store and validated backup/import flow are the next persistence steps for larger datasets and migration support.

The timer stores its phase end time instead of decrementing a value in the background. When Waqti is opened again, it recalculates the remaining time and moves to the next phase if the current one ended. Local end-of-phase notifications are not enabled yet, so the app must be opened to see a completed phase reflected in the session history.

## License

Waqti is released under the MIT License. See [LICENSE](LICENSE).
