import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilities/view_status.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/calendar_cubit.dart';
import '../models/calendar_event.dart';
import '../widgets/calendar_widgets.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CalendarCubit, CalendarState>(
      builder: (context, state) {
        final cubit = context.read<CalendarCubit>();
        final theme = Theme.of(context);
        final f = context.read<SettingsCubit>().formatters;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Calendar'),
            actions: [
              IconButton(tooltip: 'Today', icon: const Icon(Icons.today_outlined), onPressed: cubit.goToToday),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: SegmentedButton<CalendarViewMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: CalendarViewMode.month, label: Text('Month')),
                    ButtonSegment(value: CalendarViewMode.year, label: Text('Year')),
                  ],
                  selected: {state.mode},
                  onSelectionChanged: (s) => cubit.setMode(s.first),
                ),
              ),
            ],
          ),
          body: switch (state.status) {
            ViewStatus.initial || ViewStatus.loading => const LoadingView(),
            ViewStatus.failure => ErrorView(message: state.error ?? '', onRetry: cubit.load),
            ViewStatus.ready => RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                children: [
                  Row(
                    children: [
                      IconButton(icon: const Icon(Icons.chevron_left), onPressed: cubit.previous),
                      Expanded(
                        child: Center(
                          child: Text(
                            state.mode == CalendarViewMode.month
                                ? DateFormat('MMMM yyyy').format(state.focused)
                                : '${state.focused.year}',
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.chevron_right), onPressed: cubit.next),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _Legend(state: state),
                  const SizedBox(height: 12),
                  AppCard(
                    padding: const EdgeInsets.all(10),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: state.mode == CalendarViewMode.month
                          ? CalendarMonthView(key: const ValueKey('m'), state: state)
                          : CalendarYearView(key: const ValueKey('y'), state: state),
                    ),
                  ),
                  if (state.mode == CalendarViewMode.month) ...[
                    const SizedBox(height: 16),
                    Text(f.date(state.selected), style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    if (state.eventsOn(state.selected).isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'A quiet day.',
                          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      )
                    else
                      Card(
                        child: Column(
                          children: [for (final e in state.eventsOn(state.selected)) CalendarEventTile(event: e)],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          },
        );
      },
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.state});
  final CalendarState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CalendarCubit>();
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final t in CalendarEventType.values) ...[
            FilterChip(
              visualDensity: VisualDensity.compact,
              avatar: CircleAvatar(backgroundColor: t.color, radius: 5),
              label: Text(t.label),
              selected: !state.hiddenTypes.contains(t),
              showCheckmark: false,
              onSelected: (_) => cubit.toggleType(t),
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}
