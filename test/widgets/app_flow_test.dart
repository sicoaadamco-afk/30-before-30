import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('dashboard shows a gentle welcome and the 30-slot tracker on first launch', (tester) async {
    await pumpTestApp(tester);
    expect(find.text('30 Before 30'), findsOneWidget);
    expect(find.text('Your story starts here'), findsOneWidget);
    expect(find.text('When is your birthday?'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('tap a circle'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('30'), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('add a goal, see it in My 30 Things and on the dashboard', (tester) async {
    await pumpTestApp(tester, location: '/goals');
    expect(find.text('Your list is waiting'), findsOneWidget);

    await tester.tap(find.text('Add goal'));
    await settle(tester);
    expect(find.text('New goal'), findsOneWidget);

    // Validation: empty title is rejected.
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Title is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Learn to surf');
    await tester.tap(find.text('Save'));
    await settle(tester);

    // Lands on the detail page.
    expect(find.text('Learn to surf'), findsWidgets);
    expect(find.text('Mark completed'), findsOneWidget);

    // Back to the list: the goal is there.
    await tester.pageBack();
    await settle(tester);
    expect(find.text('Learn to surf'), findsOneWidget);

    // Dashboard updated automatically.
    await tester.tap(find.text('Home'));
    await settle(tester);
    expect(find.text('Your story starts here'), findsNothing);
  });

  testWidgets('delete asks for confirmation', (tester) async {
    await pumpTestApp(tester, location: '/goals');
    await tester.tap(find.text('Add goal'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Temporary goal');
    await tester.tap(find.text('Save'));
    await settle(tester);
    await tester.pageBack();
    await settle(tester);
    // Let the "Goal added" snackbar disappear.
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);

    await tester.tap(find.byTooltip('More actions'));
    await settle(tester);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    expect(find.text('Delete this goal?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.text('Temporary goal'), findsOneWidget);

    await tester.tap(find.byTooltip('More actions'));
    await settle(tester);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settle(tester);
    expect(find.text('Temporary goal'), findsNothing);
    expect(find.text('Your list is waiting'), findsOneWidget);
  });

  testWidgets('journal shows an empty state and saves an entry', (tester) async {
    await pumpTestApp(tester, location: '/journal');
    expect(find.text('A blank page'), findsOneWidget);
    await tester.tap(find.text('Write'));
    await settle(tester);
    await tester.tap(find.text('What did I learn?'));
    await tester.enterText(find.byType(TextField).last, 'That rest is productive too.');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('What did I learn?'), findsOneWidget);
    expect(find.text('That rest is productive too.'), findsOneWidget);
  });

  testWidgets('disabled modules show a gentle prompt instead', (tester) async {
    await pumpTestApp(tester, location: '/journal', prefs: {'app_settings_v1': '{"disabledModules":["journal"]}'});
    expect(find.text('Journal is turned off'), findsOneWidget);
    await tester.tap(find.text('Turn it on'));
    await settle(tester);
    expect(find.text('A blank page'), findsOneWidget);
  });

  testWidgets('more, calendar and statistics screens render', (tester) async {
    await pumpTestApp(tester, location: '/more');
    expect(find.text('Memory Lane'), findsOneWidget);
    await tester.tap(find.text('Calendar'));
    await settle(tester);
    expect(find.text('Month'), findsOneWidget);
    await tester.tap(find.text('Year'));
    await settle(tester);
    expect(find.text('Jan'), findsOneWidget);
    await tester.tap(find.text('More'));
    await settle(tester);
    await tester.tap(find.text('Statistics'));
    await settle(tester);
    expect(find.text('Overall'), findsOneWidget);
    expect(find.text('Monthly accomplishments'), findsOneWidget);
  });
}
