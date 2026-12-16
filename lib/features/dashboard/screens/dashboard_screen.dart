import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utilities/view_status.dart';
import '../../../core/widgets/state_views.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../../settings/models/app_settings.dart';
import '../cubit/dashboard_cubit.dart';
import '../cubit/dashboard_state.dart';
import '../widgets/dashboard_cards.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<DashboardCubit, DashboardState>(
          builder: (context, state) {
            if (state.status == ViewStatus.initial || state.status == ViewStatus.loading) {
              return const LoadingView();
            }
            if (state.status == ViewStatus.failure) {
              return ErrorView(message: state.error ?? '', onRetry: context.read<DashboardCubit>().load);
            }
            final sections = settings.dashboardWidgets
                .where((w) => w != DashboardWidgetType.habitsToday || settings.isEnabled(AppModule.habits))
                .map((w) => _section(w, state))
                .whereType<Widget>()
                .toList();
            return RefreshIndicator(
              onRefresh: context.read<DashboardCubit>().load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  _Header(settings: settings),
                  const SizedBox(height: 16),
                  if (state.total == 0) ...[_WelcomeCard(), const SizedBox(height: 14)],
                  for (final s in sections) ...[s, const SizedBox(height: 14)],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget? _section(DashboardWidgetType type, DashboardState state) => switch (type) {
    DashboardWidgetType.summary => SummaryCard(state: state),
    DashboardWidgetType.countdown => const CountdownCard(),
    DashboardWidgetType.tracker => GoalTrackerGrid(goals: state.goals),
    DashboardWidgetType.motivation => const MotivationCard(),
    DashboardWidgetType.habitsToday => HabitsTodayCard(items: state.habitsToday),
    DashboardWidgetType.upcoming => UpcomingCard(items: state.upcoming),
    DashboardWidgetType.recent => state.recent.isEmpty ? null : RecentCard(goals: state.recent),
  };
}

class _Header extends StatelessWidget {
  const _Header({required this.settings});
  final AppSettings settings;

  String get _greeting {
    final hour = DateTime.now().hour;
    final part = hour < 12 ? 'Good morning' : (hour < 18 ? 'Good afternoon' : 'Good evening');
    return settings.displayName.isEmpty ? part : '$part, ${settings.displayName}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_greeting, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              const SizedBox(height: 2),
              Text(settings.appName, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 2),
              Text(
                settings.subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Add a goal',
          onPressed: () => context.push(Routes.goalNew),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: EmptyState(
        compact: true,
        icon: Icons.auto_awesome_outlined,
        title: 'Your story starts here',
        message: 'Add the first of your 30 things. There is no rush, and the list can change as you do.',
        actionLabel: 'Add my first thing',
        onAction: () => context.push(Routes.goalNew),
      ),
    );
  }
}
