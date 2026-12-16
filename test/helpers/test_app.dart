import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thirty_before_thirty/app.dart';
import 'package:thirty_before_thirty/core/di/service_locator.dart';
import 'package:thirty_before_thirty/core/router/app_router.dart';
import 'package:thirty_before_thirty/core/services/reminder_service.dart';

import 'fakes.dart';
import 'test_db.dart';

/// Boots the real app (real cubits, repositories and SQLite) with fake
/// platform services, starting at [location].
Future<void> pumpTestApp(WidgetTester tester, {String location = '/home', Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  await tester.runAsync(() async {
    await configureDependencies(
      database: await openTestDatabase(),
      preferences: await SharedPreferences.getInstance(),
      images: FakeImageStorage(),
      reminders: NoopReminderService(),
      files: FakeFileGateway(),
    );
  });
  await tester.binding.setSurfaceSize(const Size(420, 900));
  await tester.pumpWidget(ThirtyBeforeThirtyApp(router: createRouter(initialLocation: location)));
  await settle(tester);
}

/// Lets database futures and animations finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}
