import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sqflite/sqflite.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/di/service_locator.dart';
import 'core/router/app_router.dart';
import 'core/services/database_platform_io.dart'
    if (dart.library.js_interop) 'core/services/database_platform_web.dart';
import 'core/services/reminder_service.dart';
import 'core/sync/cloud_store.dart';
import 'core/sync/account_service.dart';
import 'core/sync/sync_engine.dart';
import 'features/settings/services/reminder_scheduler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setUpDatabaseFactory();
  try {
    await configureDependencies();
  } catch (_) {
    if (!kIsWeb) rethrow;
    // A browser that blocks local storage still gets a working app; the
    // entries then live in your account only (see SyncEngine).
    await configureDependencies(database: AppDatabase(path: inMemoryDatabasePath));
  }
  // Web app: bring this device up to date before the first screen, but never
  // wait long; syncing carries on in the background.
  if (kIsWeb) {
    final engine = sl<SyncEngine>();
    final account = sl<AccountService>();
    Future<CloudStore?> connect() async {
      // Inside Claude: the person's Claude account. On the website: email sign-in.
      final claude = await connectCloudStore();
      if (claude != null) return claude;
      await account.init();
      return account.store();
    }

    final starting = engine.start(connect: connect).then((_) => account.linkTo(engine));
    await starting.timeout(const Duration(seconds: 8), onTimeout: () {});
  }
  // Debug-only hook to open a specific screen (used for screenshots / QA).
  final debugRoute = kDebugMode ? debugInitialRoute() : null;
  runApp(ThirtyBeforeThirtyApp(router: debugRoute == null ? null : createRouter(initialLocation: debugRoute)));

  // Initialise reminders after the first frame so start-up stays fast.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      await sl<ReminderService>().init();
      await sl<ReminderScheduler>().sync();
    } catch (_) {
      // Notifications are optional; the app works fully without them.
    }
  });
}
