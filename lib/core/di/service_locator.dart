import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../sync/account_service.dart';
import '../sync/sync_engine.dart';

import '../../features/achievements/repository/achievement_repository.dart';
import '../../features/achievements/repository/sqlite_achievement_repository.dart';
import '../../features/books/repository/book_repository.dart';
import '../../features/books/repository/sqlite_book_repository.dart';
import '../../features/goals/repository/category_repository.dart';
import '../../features/goals/repository/goal_repository.dart';
import '../../features/goals/repository/sqlite_category_repository.dart';
import '../../features/goals/repository/sqlite_goal_repository.dart';
import '../../features/habits/repository/habit_repository.dart';
import '../../features/habits/repository/sqlite_habit_repository.dart';
import '../../features/journal/repository/journal_repository.dart';
import '../../features/journal/repository/sqlite_journal_repository.dart';
import '../../features/settings/repository/settings_repository.dart';
import '../../features/settings/services/reminder_scheduler.dart';
import '../../features/statistics/repository/journey_loader.dart';
import '../../features/templates/repository/sqlite_template_repository.dart';
import '../../features/templates/repository/template_repository.dart';
import '../database/app_database.dart';
import '../database/data_change_bus.dart';
import '../services/backup_service.dart';
import '../services/file_gateway.dart';
import '../services/image_storage_service.dart';
import '../services/reminder_service.dart';

/// Global service locator. Widgets never use it directly; the app root reads
/// from it to create cubits, keeping construction in one place.
final GetIt sl = GetIt.instance;

/// Registers every dependency. Platform services can be overridden (tests).
Future<void> configureDependencies({
  AppDatabase? database,
  SharedPreferences? preferences,
  ImageStorageService? images,
  ReminderService? reminders,
  FileGateway? files,
}) async {
  await sl.reset();

  final db = database ?? AppDatabase();
  await db.open();
  sl
    ..registerSingleton<AppDatabase>(db)
    ..registerSingleton<DataChangeBus>(db.bus)
    ..registerSingleton<SharedPreferences>(preferences ?? await SharedPreferences.getInstance());

  images ??= await createPlatformImageStorage();
  sl
    ..registerSingleton<ImageStorageService>(images)
    ..registerSingleton<ReminderService>(reminders ?? (kIsWeb ? NoopReminderService() : LocalReminderService()))
    ..registerSingleton<FileGateway>(files ?? PlatformFileGateway(cloud: () => sl<SyncEngine>().store));

  // Repositories (registered by interface).
  sl
    ..registerLazySingleton<CategoryRepository>(() => SqliteCategoryRepository(sl()))
    ..registerLazySingleton<GoalRepository>(() => SqliteGoalRepository(sl()))
    ..registerLazySingleton<JournalRepository>(() => SqliteJournalRepository(sl()))
    ..registerLazySingleton<HabitRepository>(() => SqliteHabitRepository(sl()))
    ..registerLazySingleton<BookRepository>(() => SqliteBookRepository(sl()))
    ..registerLazySingleton<AchievementRepository>(() => SqliteAchievementRepository(sl()))
    ..registerLazySingleton<TemplateRepository>(() => SqliteTemplateRepository(sl(), sl()))
    ..registerLazySingleton<SettingsRepository>(() => PrefsSettingsRepository(sl(), sl()));

  // Services built on repositories.
  sl
    ..registerLazySingleton<ReminderScheduler>(() => ReminderScheduler(sl(), sl(), sl(), sl()))
    ..registerLazySingleton<BackupService>(() => BackupService(sl(), sl(), sl()))
    ..registerLazySingleton<AccountService>(AccountService.new)
    ..registerLazySingleton<SyncEngine>(() => SyncEngine(database: sl(), settings: sl(), images: sl()))
    ..registerLazySingleton<JourneyLoader>(
      () => JourneyLoader(categories: sl(), goals: sl(), journal: sl(), habits: sl(), books: sl(), achievements: sl()),
    );
}
