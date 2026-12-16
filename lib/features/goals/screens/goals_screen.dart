import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utilities/view_status.dart';
import '../../../core/widgets/state_views.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../../templates/cubit/templates_cubit.dart';
import '../cubit/categories_cubit.dart';
import '../cubit/goals_cubit.dart';
import '../models/goal_status.dart';
import '../widgets/goal_actions.dart';
import '../widgets/goal_widgets.dart';

/// "My 30 Things": list, filter, search, reorder and manage goals.
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  // Purely presentational toggles, so local state is appropriate here.
  bool _reordering = false;
  bool _searching = false;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GoalsCubit, GoalsState>(
      builder: (context, state) {
        final cubit = context.read<GoalsCubit>();
        final canReorder = !state.isFiltered && !state.showArchived && state.active.length > 1;
        return Scaffold(
          appBar: AppBar(
            title: _searching
                ? TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Search goals',
                      border: InputBorder.none,
                      filled: false,
                    ),
                    onChanged: cubit.search,
                  )
                : Text(state.showArchived ? 'Archived' : 'My 30 Things'),
            actions: [
              IconButton(
                tooltip: _searching ? 'Close search' : 'Search',
                icon: Icon(_searching ? Icons.close : Icons.search),
                onPressed: () {
                  if (_searching) cubit.search('');
                  setState(() => _searching = !_searching);
                },
              ),
              if (canReorder)
                IconButton(
                  tooltip: _reordering ? 'Done reordering' : 'Reorder',
                  icon: Icon(_reordering ? Icons.check : Icons.swap_vert),
                  onPressed: () => setState(() => _reordering = !_reordering),
                ),
              IconButton(
                tooltip: state.showArchived ? 'Show active goals' : 'Show archived goals',
                icon: Icon(state.showArchived ? Icons.inventory_2 : Icons.inventory_2_outlined),
                onPressed: () {
                  setState(() => _reordering = false);
                  cubit.toggleArchived();
                },
              ),
            ],
          ),
          floatingActionButton: state.showArchived
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _add(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add goal'),
                ),
          body: Column(
            children: [
              if (!_reordering) const _Filters(),
              Expanded(child: _body(context, state)),
            ],
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context, GoalsState state) {
    if (state.status == ViewStatus.loading || state.status == ViewStatus.initial) return const LoadingView();
    if (state.status == ViewStatus.failure) {
      return ErrorView(message: state.error ?? '', onRetry: context.read<GoalsCubit>().load);
    }
    final goals = state.visible;
    if (goals.isEmpty) {
      if (state.isFiltered) {
        return EmptyState(
          icon: Icons.filter_alt_off_outlined,
          title: 'Nothing matches',
          message: 'Try a different filter or search.',
          actionLabel: 'Clear filters',
          onAction: context.read<GoalsCubit>().clearFilters,
        );
      }
      return state.showArchived
          ? const EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'No archived goals',
              message: 'Goals you archive rest here. Nothing is lost.',
            )
          : EmptyState(
              icon: Icons.format_list_numbered,
              title: 'Your list is waiting',
              message: 'Write down the first thing you would love to do, learn or experience before 30.',
              actionLabel: 'Add a goal',
              onAction: () => context.push(Routes.goalNew),
            );
    }
    const padding = EdgeInsets.fromLTRB(16, 8, 16, 100);
    if (_reordering) {
      return ReorderableListView.builder(
        padding: padding,
        itemCount: goals.length,
        onReorderItem: context.read<GoalsCubit>().reorder,
        itemBuilder: (context, i) => Padding(
          key: ValueKey(goals[i].id),
          padding: const EdgeInsets.only(bottom: 10),
          child: GoalCard(
            goal: goals[i],
            index: i,
            trailing: ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle)),
          ),
        ),
      );
    }
    final allActive = state.active;
    return ListView.separated(
      padding: padding,
      itemCount: goals.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final goal = goals[i];
        final number = state.showArchived ? i : allActive.indexWhere((g) => g.id == goal.id);
        return GoalCard(
          key: ValueKey(goal.id),
          goal: goal,
          index: number < 0 ? i : number,
          onTap: () => context.push(Routes.goal(goal.id)),
          trailing: IconButton(
            tooltip: 'More actions',
            icon: const Icon(Icons.more_vert),
            onPressed: () => GoalActions.showMenu(context, goal),
          ),
        );
      },
    );
  }

  Future<void> _add(BuildContext context) async {
    final templates = context.read<TemplatesCubit>().state.templates;
    if (templates.isEmpty) {
      context.push(Routes.goalNew);
      return;
    }
    final choice = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Start from scratch'),
              onTap: () => Navigator.pop(context, ''),
            ),
            const Divider(),
            const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text('From a template')),
            for (final t in templates)
              ListTile(
                leading: const Icon(Icons.dashboard_customize_outlined),
                title: Text(t.name),
                subtitle: Text('${t.milestones.length} milestones'),
                onTap: () => Navigator.pop(context, t.id),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    context.push(choice.isEmpty ? Routes.goalNew : Routes.goalFromTemplate(choice));
  }
}

class _Filters extends StatelessWidget {
  const _Filters();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GoalsCubit>().state;
    final categories = context.watch<CategoriesCubit>().state.categories;
    final settings = context.watch<SettingsCubit>().state;
    final cubit = context.read<GoalsCubit>();
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          ChoiceChip(
            label: const Text('All'),
            selected: state.statusFilter == null,
            onSelected: (_) => cubit.setStatusFilter(null),
          ),
          for (final s in GoalStatus.values) ...[
            const SizedBox(width: 6),
            ChoiceChip(
              label: Text(settings.statusLabel(s)),
              selected: state.statusFilter == s,
              onSelected: (selected) => cubit.setStatusFilter(selected ? s : null),
            ),
          ],
          const SizedBox(width: 12),
          PopupMenuButton<String>(
            tooltip: 'Filter by category',
            onSelected: (id) => cubit.setCategoryFilter(id.isEmpty ? null : id),
            itemBuilder: (_) => [
              const PopupMenuItem(value: '', child: Text('All categories')),
              for (final c in categories) PopupMenuItem(value: c.id, child: Text(c.name)),
            ],
            child: Chip(
              avatar: const Icon(Icons.category_outlined, size: 16),
              label: Text(context.read<CategoriesCubit>().state.byId(state.categoryFilter)?.name ?? 'Category'),
            ),
          ),
        ],
      ),
    );
  }
}
