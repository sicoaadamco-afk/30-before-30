# 30 Before 30

A gentle, local-first Flutter app to plan, track and **document** the things you want to do before turning 30, and to remember how you lived, learned and grew along the way.

> It is not a scoreboard. Goals can be paused, changed or archived, finishing is always your choice, and reminders are opt-in.

| Home | My 30 | Goal | Journal | Memory Lane | Dark |
|---|---|---|---|---|---|
| ![](docs/screenshots/home.png) | ![](docs/screenshots/goals.png) | ![](docs/screenshots/goal.png) | ![](docs/screenshots/journal.png) | ![](docs/screenshots/memory.png) | ![](docs/screenshots/home_dark.png) |

## Features

| Area | What you can do |
|---|---|
| **Dashboard** | Overall progress ring, completed / in progress / not started / on hold counts, days until 30 (from your birthday), a 30-circle visual tracker, daily gentle message, today's habits, upcoming dates, recently updated goals. Widgets can be hidden and reordered. Updates instantly when anything changes. |
| **My 30 Things** | Add, edit, delete (with confirmation), reorder (drag), archive, duplicate, change category, update progress, mark completed. Fields: title, description, category, cover photo or icon, priority, start/target dates, status, progress, notes, completion date, reflection, photos, optional money target (in your currency). Search and filter by status and category. |
| **Categories** | 8 editable defaults (Personal Growth, Health & Wellness, Travel & Adventure, Financial Goals, Career & Learning, Relationships, Experiences, Creativity & Hobbies). Create, rename, recolour, change icon, reorder, delete (goals are kept). |
| **Milestones** | Break goals into steps with title, description, target date, checkbox and notes. Progress is calculated from milestones automatically (can be switched to manual per goal). Drag to reorder, swipe to delete. |
| **Journal** | Daily entries and goal reflections, mood tracking, date/time, photos, search, filter by mood and type, edit and delete. Reflection prompts: *What did I learn? What challenged me? What am I proud of? What would I do differently? How did this change my perspective?* |
| **Habits** | Daily (any weekdays), weekly or monthly with a target count, streaks (rest days don't break them), longest streak, 30-day rate, month calendar (tap to log/undo), history, optional reminder, optional link to a goal. |
| **Books** | Title, author, cover, genre, status, dates, star rating, favourite quotes, notes, reflection, monthly reading target and a yearly overview chart. |
| **Calendar** | Month and year views with goal targets, milestones, habit check-ins, journal entries, completed goals, unplanned wins and finished books. Filter by type. |
| **Statistics** | Status donut, per-category progress, stacked monthly accomplishments, goals completed over time, most active month, habit rate and best streak, books, accomplishment timeline. |
| **Settings** | Name, app name & subtitle, birthday, light/dark/auto, 6 accent colours, dashboard widgets, categories, custom status labels, modules on/off (Journal, Habits, Books), reminders (journal, target dates), currency (default ₱ PHP), date format (default `MMM d, yyyy`), backup and restore. |
| **Memory Lane** | Automatic timeline of completed goals, unplanned moments and finished books with photos, dates and reflections, grouped by year. |
| **Unplanned moments** | Record spontaneous wins that were never on the list. They appear in Memory Lane, statistics, calendar and Wrapped. |
| **Year Wrapped** | Swipeable annual report: totals, favourite moments, fullest month, top category, most common mood, favourite book, longest streak, lessons from your reflections. |
| **Goal templates** | Save any goal (with its milestones) as a template, create goals from templates, edit templates, plus 5 starter ideas (e.g. *Read 12 books in a year* with monthly milestones). |
| **Export My Journey** | Creates a PDF keepsake offline (bundled fonts): cover, things you did with photos and reflections, unplanned moments, goals still unfolding, books, journal pages. Shared via the system share sheet. |

## Quick start

Requirements: Flutter **3.50+** (Dart 3.14+). This project uses `package:material_ui`, which replaced `package:flutter/material.dart` in Flutter 3.47.

```bash
flutter pub get
flutter run            # on an Android or iOS device / emulator
flutter test           # 46 unit, cubit, repository and widget tests
flutter analyze        # should report: No issues found!
```

Build a release APK: `flutter build apk --release` (set up your own signing key first; the template signs release builds with the debug key).

Optional desktop preview (used for the screenshots): `flutter build linux --debug`. Desktop builds use SQLite through FFI. In debug mode you can open a specific screen with `T30_INITIAL_ROUTE=/statistics`.

Demo data for manual testing: `SEED_DB=/path/to/thirty_before_thirty.db flutter test tool/seed_demo_test.dart`.

## Platform notes

* **Android**: notification permission, boot receiver and core library desugaring are configured for `flutter_local_notifications`; `compileSdk` is at least 37.
* **iOS**: photo library and camera usage strings are in `Info.plist`; the notification delegate is set in `AppDelegate.swift`. Minimum iOS 15.
* **Web**: `flutter build web --release --no-web-resources-cdn` works. SQLite runs as WebAssembly (`sqflite_common_ffi_web`, files `web/sqlite3.wasm` and `web/sqflite_sw.js`, made with `dart run sqflite_common_ffi_web:setup`) and saves into the browser's IndexedDB; photos go into a small separate browser database. Reminders are switched off on the web. When hosted as a Claude artifact (with the `db`, `user` and `downloads` capabilities), `web/t30_bridge.js` and `lib/core/sync/` save every row, setting and photo to the viewer's private artifact database with a three-way row sync, so phone and tablet share one journal; backups and the PDF download through the host.
* **Offline**: the app never needs internet. Data lives in SQLite, settings in SharedPreferences, photos are copied into the app's private folder.

## Project structure

```
lib/
  main.dart                    bootstraps DI, runs the app, starts reminders
  app.dart                     app-wide BlocProviders + MaterialApp.router + theme
  core/
    constants/                 seed categories, prompts, messages, currencies, icon registry
    database/                  AppDatabase, versioned migrations, table names, DataChangeBus, base repository
    di/                        get_it service locator (single place that builds everything)
    router/                    GoRouter config, route paths, bottom-navigation shell
    services/                  photos, reminders (notifications), backup/restore, share/save/pick files
    theme/                     Japandi palette, accent colours, Material 3 theme (light & dark)
    utilities/                 Result/AppException, validators, date helpers, formatters, ids
    widgets/                   reusable UI: cards, empty/error/loading states, feedback & dialogs,
                               progress ring, photo strip, date field, icon/colour/mood pickers, month grid
  features/
    dashboard/   cubit, screens, widgets
    goals/       cubit (goals, goal detail, categories), models, repository (+ pure GoalRules), screens, widgets
    journal/     cubit, models, repository, screens, widgets
    habits/      cubit, models (+ pure HabitStats), repository, screens, widgets
    books/       cubit, models, repository, screens, widgets
    calendar/    cubit, models, screens, widgets
    statistics/  cubit, models (JourneySnapshot, StatisticsReport), repository (JourneyLoader), screens, widgets
    settings/    cubit (settings, backup), models, repository, services (ReminderScheduler), screens
    achievements/ templates/ memory_lane/ wrapped/ export/ more/
test/
  repositories/ cubits/ models/ widgets/ helpers/
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the architecture diagram, data flow and full database schema.

## Dependencies

| Package | Why |
|---|---|
| `flutter_bloc`, `equatable` | Cubit state management with immutable, comparable states |
| `go_router` | Centralised navigation with a stateful bottom-navigation shell |
| `get_it` | Dependency injection |
| `sqflite` (+ `sqflite_common_ffi` for desktop/tests) | Local SQLite database with migrations |
| `shared_preferences` | App settings |
| `flutter_local_notifications`, `timezone`, `flutter_timezone` | Opt-in reminders at local times |
| `material_ui` | Material 3 widgets (Flutter 3.47+) |
| `fl_chart` | Statistics charts |
| `image_picker`, `path_provider`, `path` | Photos copied into private app storage |
| `pdf` | Offline PDF keepsake |
| `file_picker`, `share_plus` | Save/share backups and PDFs, pick a backup to restore |
| `intl`, `uuid` | Date/currency formatting, globally unique ids |
| dev: `bloc_test`, `mocktail`, `flutter_lints` | Cubit tests, mocks, lints |

## Backup format

A single JSON file: `{ app, formatVersion, schemaVersion, exportedAt, settings, tables: { categories: [...], goals: [...], ... }, photos: { "<file>": "<base64>" } }`. Restore validates the file, then replaces all data inside one transaction (if anything fails, nothing changes). Columns unknown to the current schema are ignored, so older backups keep working.

## Extending

* **New module**: add `features/<name>/{models,repository,cubit,screens}`, register the repository in `core/di/service_locator.dart`, add routes in `core/router/`, and (optionally) a tile on the More screen.
* **Schema change**: add a migration to `core/database/migrations.dart`; the version bumps automatically.
* **Cloud sync later**: every record has a UUID and `created_at`/`updated_at`; screens and cubits depend only on repository interfaces, and every write is broadcast on `DataChangeBus`. A sync engine can listen to the bus and push changes, or a remote-backed repository can replace the SQLite one without touching the UI.
