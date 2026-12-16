import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/achievements/screens/achievement_form_screen.dart';
import '../../features/achievements/screens/achievements_screen.dart';
import '../../features/books/screens/book_detail_screen.dart';
import '../../features/books/screens/book_form_screen.dart';
import '../../features/books/screens/books_screen.dart';
import '../../features/calendar/cubit/calendar_cubit.dart';
import '../../features/calendar/screens/calendar_screen.dart';
import '../../features/dashboard/cubit/dashboard_cubit.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/export/cubit/export_cubit.dart';
import '../../features/export/screens/export_screen.dart';
import '../../features/goals/cubit/goal_detail_cubit.dart';
import '../../features/goals/screens/goal_detail_screen.dart';
import '../../features/goals/screens/goal_form_screen.dart';
import '../../features/goals/screens/goals_screen.dart';
import '../../features/habits/screens/habit_detail_screen.dart';
import '../../features/habits/screens/habit_form_screen.dart';
import '../../features/habits/screens/habits_screen.dart';
import '../../features/journal/screens/journal_editor_screen.dart';
import '../../features/journal/screens/journal_entry_screen.dart';
import '../../features/journal/screens/journal_screen.dart';
import '../../features/memory_lane/cubit/memory_lane_cubit.dart';
import '../../features/memory_lane/screens/memory_lane_screen.dart';
import '../../features/more/screens/more_screen.dart';
import '../../features/settings/cubit/backup_cubit.dart';
import '../../features/settings/screens/backup_screen.dart';
import '../../features/settings/screens/categories_screen.dart';
import '../../features/settings/screens/dashboard_layout_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/statistics/cubit/statistics_cubit.dart';
import '../../features/statistics/screens/statistics_screen.dart';
import '../../features/templates/screens/template_form_screen.dart';
import '../../features/templates/screens/templates_screen.dart';
import '../../features/wrapped/cubit/wrapped_cubit.dart';
import '../../features/wrapped/screens/wrapped_screen.dart';
import '../di/service_locator.dart';
import 'app_shell.dart';
import 'routes.dart';

/// Centralised navigation. Tabs keep their state via an indexed stack;
/// detail pages are pushed above the bottom bar.
GoRouter createRouter({String initialLocation = Routes.home}) {
  final rootKey = GlobalKey<NavigatorState>();

  GoRoute page(String path, Widget Function(GoRouterState s) builder) =>
      GoRoute(path: path, parentNavigatorKey: rootKey, builder: (context, state) => builder(state));

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/', redirect: (_, _) => Routes.home),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (_, _) => BlocProvider(
                  create: (_) => DashboardCubit(sl(), sl(), sl(), sl())..load(),
                  child: const DashboardScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.goals, builder: (_, _) => const GoalsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.journal, builder: (_, _) => const JournalScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.calendar,
                builder: (_, _) =>
                    BlocProvider(create: (_) => CalendarCubit(sl(), sl())..load(), child: const CalendarScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.more, builder: (_, _) => const MoreScreen())],
          ),
        ],
      ),

      // Goals
      page(Routes.goalNew, (s) => GoalFormScreen(templateId: s.uri.queryParameters['template'])),
      page('/goal/:id', (s) {
        final id = s.pathParameters['id']!;
        return BlocProvider(
          create: (_) => GoalDetailCubit(id, sl(), sl(), sl(), sl())..load(),
          child: GoalDetailScreen(goalId: id),
        );
      }),
      page('/goal/:id/edit', (s) => GoalFormScreen(goalId: s.pathParameters['id'])),

      // Journal
      page(
        Routes.entryNew,
        (s) => JournalEditorScreen(goalId: s.uri.queryParameters['goal'], prompt: s.uri.queryParameters['prompt']),
      ),
      page('/entry/:id', (s) => JournalEntryScreen(entryId: s.pathParameters['id']!)),
      page('/entry/:id/edit', (s) => JournalEditorScreen(entryId: s.pathParameters['id'])),

      // Habits
      page(Routes.habits, (_) => const HabitsScreen()),
      page(Routes.habitNew, (_) => const HabitFormScreen()),
      page('/habits/:id', (s) => HabitDetailScreen(habitId: s.pathParameters['id']!)),
      page('/habits/:id/edit', (s) => HabitFormScreen(habitId: s.pathParameters['id'])),

      // Books
      page(Routes.books, (_) => const BooksScreen()),
      page(Routes.bookNew, (_) => const BookFormScreen()),
      page('/books/:id', (s) => BookDetailScreen(bookId: s.pathParameters['id']!)),
      page('/books/:id/edit', (s) => BookFormScreen(bookId: s.pathParameters['id'])),

      // Insights & extras
      page(
        Routes.statistics,
        (_) => BlocProvider(create: (_) => StatisticsCubit(sl(), sl())..load(), child: const StatisticsScreen()),
      ),
      page(
        Routes.memoryLane,
        (_) => BlocProvider(create: (_) => MemoryLaneCubit(sl(), sl())..load(), child: const MemoryLaneScreen()),
      ),
      page(Routes.moments, (_) => const AchievementsScreen()),
      page(Routes.momentNew, (_) => const AchievementFormScreen()),
      page('/moments/:id/edit', (s) => AchievementFormScreen(achievementId: s.pathParameters['id'])),
      page(Routes.templates, (_) => const TemplatesScreen()),
      page('/templates/:id/edit', (s) => TemplateFormScreen(templateId: s.pathParameters['id']!)),
      page(Routes.wrapped, (s) {
        final year = int.tryParse(s.uri.queryParameters['year'] ?? '') ?? DateTime.now().year;
        return BlocProvider(
          create: (_) => WrappedCubit(sl(), year: year)..load(),
          child: const WrappedScreen(),
        );
      }),
      page(
        Routes.export,
        (_) => BlocProvider(create: (_) => ExportCubit(sl(), sl(), sl(), sl()), child: const ExportScreen()),
      ),

      // Settings
      page(Routes.settings, (_) => const SettingsScreen()),
      page(Routes.categories, (_) => const CategoriesScreen()),
      page(Routes.dashboardLayout, (_) => const DashboardLayoutScreen()),
      page(Routes.backup, (_) => BlocProvider(create: (_) => BackupCubit(sl(), sl()), child: const BackupScreen())),
    ],
  );
}
