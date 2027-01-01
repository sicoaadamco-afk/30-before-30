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
  try {
    await _prepare();
  } catch (e, st) {
    // Never leave a blank page: show what went wrong and how to retry.
    debugPrint('startup failed: $e\n$st');
    reportStartupStep('failed: $e');
    runApp(StartupProblemApp(details: '$e'));
    return;
  }
  // Debug-only hook to open a specific screen (used for screenshots / QA).
  final debugRoute = kDebugMode ? debugInitialRoute() : null;
  runApp(ThirtyBeforeThirtyApp(router: debugRoute == null ? null : createRouter(initialLocation: debugRoute)));

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    reportStartupDone();
    if (_storageWarning) {
      reportStartupWarning(
        'Your saved entries could not be opened just now, so this is a blank journal for this visit. '
        'Nothing was deleted. Close the app fully and open it again.',
      );
    }
    // Initialise reminders after the first frame so start-up stays fast.
    try {
      await sl<ReminderService>().init();
      await sl<ReminderScheduler>().sync();
    } catch (_) {
      // Notifications are optional; the app works fully without them.
    }
  });
}

bool _storageWarning = false;

/// Opens storage and brings this device up to date. Every step has a time
/// limit, so a stuck browser database or an unreachable sync service can only
/// slow start-up down, never stop it.
Future<void> _prepare() async {
  setUpDatabaseFactory();
  reportStartupStep('opening saved entries');
  try {
    await configureDependencies().timeout(const Duration(seconds: 12));
  } catch (first) {
    if (!kIsWeb) rethrow;
    debugPrint('storage (worker) failed: $first');
    reportStartupStep('opening saved entries again (direct)');
    try {
      // Same saved data, opened in the page instead of the shared worker.
      useDatabaseWithoutWorker();
      await configureDependencies().timeout(const Duration(seconds: 12));
    } catch (second) {
      debugPrint('storage (direct) failed: $second');
      reportStartupStep('saved entries unavailable, starting with a blank journal');
      _storageWarning = true;
      // A browser that blocks local storage still gets a working app; the
      // entries then live in the account only (see SyncEngine).
      await configureDependencies(database: AppDatabase(path: inMemoryDatabasePath));
    }
  }
  // Web app: bring this device up to date before the first screen, but never
  // wait long; syncing carries on in the background.
  if (kIsWeb) {
    reportStartupStep('syncing');
    final engine = sl<SyncEngine>();
    final account = sl<AccountService>();
    Future<CloudStore?> connect() async {
      // Inside Claude: the person's Claude account. On the website: email sign-in.
      final claude = await connectCloudStore();
      if (claude != null) return claude;
      await account.init().timeout(const Duration(seconds: 6), onTimeout: () {});
      return account.store();
    }

    final starting = engine.start(connect: connect).then((_) => account.linkTo(engine));
    try {
      await starting.timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint('sync start: $e'); // keeps going in the background, or the app stays local
    }
  }
}

/// Shown only if start-up itself fails, instead of a blank page.
class StartupProblemApp extends StatelessWidget {
  const StartupProblemApp({super.key, required this.details});
  final String details;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFF6F1E8),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '30 Before 30 could not open',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    const Text('Your entries have not been deleted. Please close the app fully and open it again.'),
                    const SizedBox(height: 16),
                    SelectableText('Details: $details', style: const TextStyle(fontSize: 13, color: Color(0xFF6B6459))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
