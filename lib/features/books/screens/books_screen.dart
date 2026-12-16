import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utilities/view_status.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/module_gate.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/state_views.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../../settings/models/app_settings.dart';
import '../cubit/books_cubit.dart';
import '../models/book.dart';
import '../widgets/book_widgets.dart';

class BooksScreen extends StatelessWidget {
  const BooksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ModuleGate(
      module: AppModule.books,
      child: Scaffold(
        appBar: AppBar(title: const Text('Reading')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push(Routes.bookNew),
          icon: const Icon(Icons.add),
          label: const Text('Add book'),
        ),
        body: BlocBuilder<BooksCubit, BooksState>(
          builder: (context, state) {
            if (state.status == ViewStatus.initial || state.status == ViewStatus.loading) return const LoadingView();
            if (state.status == ViewStatus.failure) {
              return ErrorView(message: state.error ?? '', onRetry: context.read<BooksCubit>().load);
            }
            final cubit = context.read<BooksCubit>();
            final books = state.visible;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                const _YearOverview(),
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: state.filter == null,
                        onSelected: (_) => cubit.setFilter(null),
                      ),
                      for (final s in ReadingStatus.values) ...[
                        const SizedBox(width: 6),
                        ChoiceChip(
                          label: Text(s.label),
                          selected: state.filter == s,
                          onSelected: (sel) => cubit.setFilter(sel ? s : null),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (books.isEmpty)
                  EmptyState(
                    compact: true,
                    icon: Icons.menu_book_outlined,
                    title: state.books.isEmpty ? 'Your bookshelf is empty' : 'No books here',
                    message: state.books.isEmpty
                        ? 'Add a book you are reading or want to read.'
                        : 'Try another filter.',
                  )
                else
                  for (final b in books) ...[BookCard(book: b), const SizedBox(height: 10)],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _YearOverview extends StatelessWidget {
  const _YearOverview();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<BooksCubit>().state;
    final monthlyTarget = context.select<SettingsCubit, int>((c) => c.state.monthlyReadingTarget);
    final year = state.today.year;
    final finished = state.finishedIn(year).length;
    final thisMonth = state.finishedIn(year, state.today.month).length;
    final yearlyTarget = monthlyTarget * 12;
    final counts = state.monthlyCounts(year);
    final maxCount = counts.fold<int>(monthlyTarget, (a, b) => b > a ? b : a);
    return AppCard(
      onTap: () => _editTarget(context, monthlyTarget),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProgressRing(
                value: yearlyTarget == 0 ? 0 : finished / yearlyTarget,
                size: 72,
                stroke: 7,
                child: Text('$finished', style: theme.textTheme.titleLarge),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$year in books', style: theme.textTheme.titleMedium),
                    Text('$finished finished · gentle target $yearlyTarget', style: theme.textTheme.bodySmall),
                    Text('This month: $thisMonth of $monthlyTarget', style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.tune, size: 18),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 60,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var m = 0; m < 12; m++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          height: maxCount == 0 ? 2 : 2 + 30 * counts[m] / maxCount,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: m == state.today.month - 1
                                ? theme.colorScheme.primary
                                : theme.colorScheme.primary.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('JFMAMJJASOND'[m], style: theme.textTheme.labelSmall),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editTarget(BuildContext context, int current) async {
    final value = await AppFeedback.prompt(
      context,
      title: 'Books per month',
      initial: '$current',
      label: 'Monthly reading target',
    );
    final parsed = int.tryParse(value ?? '');
    if (parsed == null || parsed < 0 || !context.mounted) return;
    await context.read<SettingsCubit>().update((s) => s.copyWith(monthlyReadingTarget: parsed));
  }
}
