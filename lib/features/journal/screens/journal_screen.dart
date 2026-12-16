import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/routes.dart';
import '../../../core/utilities/view_status.dart';
import '../../../core/widgets/module_gate.dart';
import '../../../core/widgets/state_views.dart';
import '../../settings/models/app_settings.dart';
import '../cubit/journal_cubit.dart';
import '../models/journal_entry.dart';
import '../widgets/journal_entry_card.dart';

class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ModuleGate(
      module: AppModule.journal,
      child: BlocBuilder<JournalCubit, JournalState>(
        builder: (context, state) {
          final cubit = context.read<JournalCubit>();
          return Scaffold(
            appBar: AppBar(title: const Text('Journal')),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => context.push(Routes.entryNew),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Write'),
            ),
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: SearchBar(
                    hintText: 'Search entries',
                    leading: const Icon(Icons.search),
                    elevation: const WidgetStatePropertyAll(0),
                    onChanged: cubit.search,
                  ),
                ),
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    children: [
                      for (final kind in JournalKind.values) ...[
                        ChoiceChip(
                          label: Text(switch (kind) {
                            JournalKind.all => 'All',
                            JournalKind.daily => 'Daily',
                            JournalKind.reflections => 'Goal reflections',
                          }),
                          selected: state.kind == kind,
                          onSelected: (_) => cubit.filterKind(kind),
                        ),
                        const SizedBox(width: 6),
                      ],
                      const SizedBox(width: 6),
                      for (final mood in Mood.values) ...[
                        FilterChip(
                          avatar: Icon(mood.icon, size: 16),
                          label: Text(mood.label),
                          selected: state.mood == mood,
                          onSelected: (selected) => cubit.filterMood(selected ? mood : null),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                Expanded(child: _list(context, state)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _list(BuildContext context, JournalState state) {
    if (state.status == ViewStatus.initial || state.status == ViewStatus.loading) return const LoadingView();
    if (state.status == ViewStatus.failure) {
      return ErrorView(message: state.error ?? '', onRetry: context.read<JournalCubit>().load);
    }
    final entries = state.visible;
    if (entries.isEmpty) {
      return state.isFiltered
          ? const EmptyState(
              icon: Icons.search_off,
              title: 'No entries found',
              message: 'Try another search or filter.',
            )
          : EmptyState(
              icon: Icons.auto_stories_outlined,
              title: 'A blank page',
              message: 'Write about your day, a small win, or something you learned. A sentence is enough.',
              actionLabel: 'Write my first entry',
              onAction: () => context.push(Routes.entryNew),
            );
    }
    final items = <Widget>[];
    String? currentMonth;
    for (final e in entries) {
      final month = DateFormat('MMMM yyyy').format(e.entryDate);
      if (month != currentMonth) {
        currentMonth = month;
        items.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
            child: Text(month, style: Theme.of(context).textTheme.titleMedium),
          ),
        );
      }
      items.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: JournalEntryCard(entry: e),
        ),
      );
    }
    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 100), children: items);
  }
}

extension JournalEntryListX on List<JournalEntry> {
  JournalEntry? byId(String id) => where((e) => e.id == id).firstOrNull;
}
