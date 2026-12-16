# Architecture

## The big picture

```mermaid
flowchart TB
  subgraph UI["Presentation (widgets & screens)"]
    S1[Dashboard] --- S2[My 30 Things] --- S3[Journal] --- S4[Calendar] --- S5[More: Habits, Books, Stats, Memory Lane, Wrapped, Templates, Export, Settings]
  end
  subgraph STATE["State (one Cubit per feature, immutable states)"]
    C1[DashboardCubit] & C2[GoalsCubit / GoalDetailCubit / CategoriesCubit] & C3[JournalCubit] & C4[HabitsCubit] & C5[BooksCubit] & C6[CalendarCubit / StatisticsCubit / MemoryLaneCubit / WrappedCubit] & C7[SettingsCubit / BackupCubit / ExportCubit]
  end
  subgraph DATA["Data (Repository pattern, interfaces + SQLite implementations)"]
    R1[GoalRepository] & R2[CategoryRepository] & R3[JournalRepository] & R4[HabitRepository] & R5[BookRepository] & R6[AchievementRepository] & R7[TemplateRepository] & R8[SettingsRepository]
  end
  subgraph CORE["Core"]
    DB[(SQLite: AppDatabase + migrations)]
    SP[(SharedPreferences)]
    BUS{{DataChangeBus}}
    SV[Services: photos, reminders, backup, files, PDF]
  end
  UI -- "user actions" --> STATE
  STATE -- "Result<T>" --> UI
  STATE --> DATA
  DATA --> DB
  R8 --> SP
  DATA -- "notify(scopes)" --> BUS
  BUS -- "reload" --> STATE
  STATE --> SV
```

### How a change flows (example: ticking a milestone)

1. The checkbox calls `GoalDetailCubit.toggleMilestone()` (no logic in the widget).
2. The cubit calls `GoalRepository.toggleMilestone()`, wrapped in `guard()` so errors become a friendly `Failure`.
3. The repository updates the milestone **and** recalculates the goal's progress (`GoalRules`) in one SQLite transaction.
4. It broadcasts `{goals, milestones}` on the `DataChangeBus`.
5. Every cubit that cares (goal detail, goals list, dashboard, calendar, statistics) reloads, so all screens update immediately.
6. The widget shows a snackbar from the returned `Result`.

### Rules the code follows

| Rule | Where |
|---|---|
| Widgets never touch the database or files | Widgets call cubits; cubits call repositories/services |
| One Cubit per feature, immutable `Equatable` states | `features/*/cubit/` |
| Repository interfaces, SQLite implementations | `features/*/repository/` |
| Dependency injection in one place | `core/di/service_locator.dart` |
| Central theme and routes | `core/theme/`, `core/router/` |
| Consistent errors | `AppException` / `ValidationException` → `Result` via `guard()` → `AppFeedback` |
| Validation in UI *and* data layer | `Validators` in forms and repositories |
| Pure, tested business rules | `GoalRules`, `HabitStats`, `StatisticsReport`, `WrappedReport`, `CalendarCubit.buildEvents` |
| Data is never hard-coded | Default categories are seeded once, then fully editable |

### Navigation

```mermaid
flowchart LR
  Shell[Bottom bar] --> Home & My30[My 30 Things] & Journal & Calendar & More
  My30 --> GoalDetail[Goal detail] --> GoalForm[Edit goal]
  GoalDetail --> Reflect[Journal reflection]
  More --> Habits & Books & Statistics & MemoryLane[Memory Lane] & Moments[Unplanned moments] & Wrapped & Templates & Export & Settings
  Settings --> Categories & DashboardLayout[Dashboard widgets] & Backup
```

## Database schema

SQLite, versioned with `PRAGMA user_version`. Migrations live in `lib/core/database/migrations.dart`:
**v1** core tables + default categories, **v2** unplanned achievements and goal templates.
Fresh installs run every migration in order; upgrades run only the new ones, inside a transaction.
Dates are ISO-8601 text, booleans are 0/1, lists (photos, quotes, weekdays, template milestones) are JSON text.
Foreign keys are enforced (`PRAGMA foreign_keys = ON`).

```mermaid
erDiagram
  categories ||--o{ goals : groups
  goals ||--o{ milestones : "has (cascade)"
  goals ||--o{ journal_entries : "reflections (set null)"
  goals ||--o{ habits : "optionally supports (set null)"
  habits ||--o{ habit_logs : "check-ins (cascade)"
  categories ||--o{ achievements : groups
  categories ||--o{ goal_templates : groups
  books
```

Schema version: **2**

### `categories`

| Column | Type | Null? | Default | Key / notes |
|---|---|---|---|---|
| id | TEXT | yes |  | PK |
| name | TEXT | no |  |  |
| icon_key | TEXT | no |  |  |
| color | INTEGER | no |  |  |
| sort_order | INTEGER | no | 0 |  |
| created_at | TEXT | no |  |  |
| updated_at | TEXT | no |  |  |

### `goals`

| Column | Type | Null? | Default | Key / notes |
|---|---|---|---|---|
| id | TEXT | yes |  | PK |
| title | TEXT | no |  |  |
| description | TEXT | no | '' |  |
| category_id | TEXT | yes |  | FK → categories.id (on delete set null) |
| icon_key | TEXT | no |  |  |
| cover_photo | TEXT | yes |  |  |
| priority | INTEGER | no | 1 |  |
| start_date | TEXT | yes |  |  |
| target_date | TEXT | yes |  |  |
| status | TEXT | no | 'notStarted' |  |
| progress | INTEGER | no | 0 |  |
| auto_progress | INTEGER | no | 1 |  |
| notes | TEXT | no | '' |  |
| completed_at | TEXT | yes |  |  |
| reflection | TEXT | no | '' |  |
| photos | TEXT | no | '[]' |  |
| target_amount | REAL | yes |  |  |
| current_amount | REAL | yes |  |  |
| sort_order | INTEGER | no | 0 |  |
| archived | INTEGER | no | 0 |  |
| created_at | TEXT | no |  |  |
| updated_at | TEXT | no |  |  |

Indexes: idx_goals_status

### `milestones`

| Column | Type | Null? | Default | Key / notes |
|---|---|---|---|---|
| id | TEXT | yes |  | PK |
| goal_id | TEXT | no |  | FK → goals.id (on delete cascade) |
| title | TEXT | no |  |  |
| description | TEXT | no | '' |  |
| target_date | TEXT | yes |  |  |
| completed | INTEGER | no | 0 |  |
| completed_at | TEXT | yes |  |  |
| notes | TEXT | no | '' |  |
| sort_order | INTEGER | no | 0 |  |
| created_at | TEXT | no |  |  |
| updated_at | TEXT | no |  |  |

Indexes: idx_milestones_goal

### `journal_entries`

| Column | Type | Null? | Default | Key / notes |
|---|---|---|---|---|
| id | TEXT | yes |  | PK |
| title | TEXT | no | '' |  |
| body | TEXT | no | '' |  |
| mood | INTEGER | yes |  |  |
| goal_id | TEXT | yes |  | FK → goals.id (on delete set null) |
| prompt | TEXT | yes |  |  |
| entry_date | TEXT | no |  |  |
| photos | TEXT | no | '[]' |  |
| created_at | TEXT | no |  |  |
| updated_at | TEXT | no |  |  |

Indexes: idx_journal_date

### `habits`

| Column | Type | Null? | Default | Key / notes |
|---|---|---|---|---|
| id | TEXT | yes |  | PK |
| title | TEXT | no |  |  |
| description | TEXT | no | '' |  |
| frequency | TEXT | no | 'daily' |  |
| weekdays | TEXT | no | '[]' |  |
| target_count | INTEGER | no | 1 |  |
| reminder_time | TEXT | yes |  |  |
| goal_id | TEXT | yes |  | FK → goals.id (on delete set null) |
| icon_key | TEXT | no |  |  |
| color | INTEGER | no |  |  |
| archived | INTEGER | no | 0 |  |
| sort_order | INTEGER | no | 0 |  |
| created_at | TEXT | no |  |  |
| updated_at | TEXT | no |  |  |

### `habit_logs`

| Column | Type | Null? | Default | Key / notes |
|---|---|---|---|---|
| id | TEXT | yes |  | PK |
| habit_id | TEXT | no |  | FK → habits.id (on delete cascade) |
| day | TEXT | no |  |  |
| created_at | TEXT | no |  |  |

Unique: (habit_id, day)

### `books`

| Column | Type | Null? | Default | Key / notes |
|---|---|---|---|---|
| id | TEXT | yes |  | PK |
| title | TEXT | no |  |  |
| author | TEXT | no | '' |  |
| cover_photo | TEXT | yes |  |  |
| genre | TEXT | no | '' |  |
| status | TEXT | no | 'wantToRead' |  |
| start_date | TEXT | yes |  |  |
| finished_at | TEXT | yes |  |  |
| rating | INTEGER | no | 0 |  |
| quotes | TEXT | no | '[]' |  |
| notes | TEXT | no | '' |  |
| reflection | TEXT | no | '' |  |
| created_at | TEXT | no |  |  |
| updated_at | TEXT | no |  |  |

### `achievements`

| Column | Type | Null? | Default | Key / notes |
|---|---|---|---|---|
| id | TEXT | yes |  | PK |
| title | TEXT | no |  |  |
| description | TEXT | no | '' |  |
| category_id | TEXT | yes |  | FK → categories.id (on delete set null) |
| achieved_on | TEXT | no |  |  |
| photos | TEXT | no | '[]' |  |
| reflection | TEXT | no | '' |  |
| created_at | TEXT | no |  |  |
| updated_at | TEXT | no |  |  |

### `goal_templates`

| Column | Type | Null? | Default | Key / notes |
|---|---|---|---|---|
| id | TEXT | yes |  | PK |
| name | TEXT | no |  |  |
| title | TEXT | no |  |  |
| description | TEXT | no | '' |  |
| category_id | TEXT | yes |  | FK → categories.id (on delete set null) |
| icon_key | TEXT | no |  |  |
| priority | INTEGER | no | 1 |  |
| milestones | TEXT | no | '[]' |  |
| created_at | TEXT | no |  |  |
| updated_at | TEXT | no |  |  |

Settings are stored separately as one JSON value (`app_settings_v1`) in SharedPreferences; unknown or missing keys fall back to defaults.
