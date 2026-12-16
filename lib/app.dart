import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/di/service_locator.dart';
import 'core/router/app_router.dart';
import 'core/services/image_storage_service.dart';
import 'core/theme/app_theme.dart';
import 'features/achievements/cubit/achievements_cubit.dart';
import 'features/books/cubit/books_cubit.dart';
import 'features/goals/cubit/categories_cubit.dart';
import 'features/goals/cubit/goals_cubit.dart';
import 'features/habits/cubit/habits_cubit.dart';
import 'features/journal/cubit/journal_cubit.dart';
import 'features/settings/cubit/settings_cubit.dart';
import 'features/settings/models/app_settings.dart';
import 'features/templates/cubit/templates_cubit.dart';

/// Root widget: provides app-wide cubits and applies the user's theme.
class ThirtyBeforeThirtyApp extends StatefulWidget {
  const ThirtyBeforeThirtyApp({super.key, this.router});

  /// Optional router override (tests).
  final GoRouter? router;

  @override
  State<ThirtyBeforeThirtyApp> createState() => _ThirtyBeforeThirtyAppState();
}

class _ThirtyBeforeThirtyAppState extends State<ThirtyBeforeThirtyApp> {
  late final GoRouter _router = widget.router ?? createRouter();

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<ImageStorageService>.value(
      value: sl<ImageStorageService>(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SettingsCubit(sl(), sl(), scheduler: sl())),
          BlocProvider(create: (_) => CategoriesCubit(sl(), sl())..load()),
          BlocProvider(create: (_) => GoalsCubit(sl(), sl())..load()),
          BlocProvider(create: (_) => JournalCubit(sl(), sl())..load()),
          BlocProvider(create: (_) => HabitsCubit(sl(), sl(), scheduler: sl())..load()),
          BlocProvider(create: (_) => BooksCubit(sl(), sl())..load()),
          BlocProvider(create: (_) => AchievementsCubit(sl(), sl())..load()),
          BlocProvider(create: (_) => TemplatesCubit(sl(), sl())..load()),
        ],
        child: BlocSelector<SettingsCubit, AppSettings, (String, ThemeMode, Object)>(
          selector: (s) => (s.appName, s.themeMode, s.accent),
          builder: (context, values) {
            final settings = context.read<SettingsCubit>().state;
            return MaterialApp.router(
              title: values.$1,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(settings.accent),
              darkTheme: AppTheme.dark(settings.accent),
              themeMode: values.$2,
              routerConfig: _router,
            );
          },
        ),
      ),
    );
  }
}
