import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utilities/view_status.dart';
import '../../../core/widgets/module_gate.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../settings/models/app_settings.dart';
import '../cubit/habits_cubit.dart';
import '../widgets/habit_widgets.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ModuleGate(
      module: AppModule.habits,
      child: Scaffold(
        appBar: AppBar(title: const Text('Habits & routines')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push(Routes.habitNew),
          icon: const Icon(Icons.add),
          label: const Text('New habit'),
        ),
        body: BlocBuilder<HabitsCubit, HabitsState>(
          builder: (context, state) {
            if (state.status == ViewStatus.initial || state.status == ViewStatus.loading) return const LoadingView();
            if (state.status == ViewStatus.failure) {
              return ErrorView(message: state.error ?? '', onRetry: context.read<HabitsCubit>().load);
            }
            if (state.habits.isEmpty) {
              return EmptyState(
                icon: Icons.repeat,
                title: 'No habits yet',
                message:
                    'Gentle routines like reading for 20 minutes or journaling before sleep. Missing a day is okay.',
                actionLabel: 'Create a habit',
                onAction: () => context.push(Routes.habitNew),
              );
            }
            final active = state.active;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                if (active.isNotEmpty) ...[_RateCard(rate: state.overallRate), const SizedBox(height: 12)],
                for (final h in active) ...[HabitTile(habit: h, stats: state.statsFor(h)), const SizedBox(height: 10)],
                if (state.archived.isNotEmpty) ...[
                  const SectionHeader('Archived'),
                  for (final h in state.archived)
                    ListTile(
                      title: Text(h.title),
                      subtitle: Text(h.scheduleLabel),
                      leading: const Icon(Icons.archive_outlined),
                      onTap: () => context.push(Routes.habit(h.id)),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RateCard extends StatelessWidget {
  const _RateCard({required this.rate});
  final double rate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            ProgressRing(value: rate, size: 64, stroke: 7, child: Text('${(rate * 100).round()}%')),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Last 30 days', style: theme.textTheme.titleMedium),
                  Text('Consistency, not perfection. Every check-in counts.', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
