import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utilities/view_status.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../goals/cubit/categories_cubit.dart';
import '../cubit/memory_lane_cubit.dart';
import '../models/memory_item.dart';

/// Memory Lane: an automatic, photo-rich timeline of what you accomplished.
class MemoryLaneScreen extends StatelessWidget {
  const MemoryLaneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Memory Lane')),
      body: BlocBuilder<MemoryLaneCubit, MemoryLaneState>(
        builder: (context, state) {
          if (state.status == ViewStatus.initial || state.status == ViewStatus.loading) return const LoadingView();
          if (state.status == ViewStatus.failure) {
            return ErrorView(message: state.error ?? '', onRetry: context.read<MemoryLaneCubit>().load);
          }
          final cubit = context.read<MemoryLaneCubit>();
          final byYear = state.byYear;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
            children: [
              Text('Look back on how you lived, learned and grew.', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: [
                  for (final (kind, label) in [
                    (MemoryKind.goal, 'Goals'),
                    (MemoryKind.achievement, 'Unplanned'),
                    (MemoryKind.book, 'Books'),
                  ])
                    FilterChip(
                      label: Text(label),
                      selected: state.kinds.contains(kind),
                      onSelected: (_) => cubit.toggleKind(kind),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (byYear.isEmpty)
                const EmptyState(
                  icon: Icons.photo_album_outlined,
                  title: 'Your memories will gather here',
                  message: 'When you complete a goal or log an unplanned moment, it appears on this timeline with its photos and reflections.',
                )
              else
                for (final entry in byYear.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 20, 0, 8),
                    child: Text('${entry.key}', style: Theme.of(context).textTheme.headlineMedium),
                  ),
                  for (var i = 0; i < entry.value.length; i++)
                    _TimelineEntry(item: entry.value[i], isLast: i == entry.value.length - 1),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({required this.item, required this.isLast});
  final MemoryItem item;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = context.select<CategoriesCubit, String?>((c) => c.state.byId(item.categoryId)?.name);
    final (icon, label) = switch (item.kind) {
      MemoryKind.goal => (Icons.check_circle, 'One of my 30'),
      MemoryKind.achievement => (Icons.auto_awesome, 'Unplanned'),
      MemoryKind.book => (Icons.menu_book, 'Book finished'),
    };
    final route = switch (item.kind) {
      MemoryKind.goal => Routes.goal(item.refId),
      MemoryKind.achievement => Routes.momentEdit(item.refId),
      MemoryKind.book => Routes.book(item.refId),
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Icon(icon, size: 20, color: theme.colorScheme.primary),
                if (!isLast) Expanded(child: Container(width: 2, color: theme.colorScheme.outlineVariant)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => context.push(route),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${DateFormat('MMM d').format(item.date)} · $label${category == null ? '' : ' · $category'}',
                      style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 2),
                    Text(item.title, style: theme.textTheme.titleLarge),
                    if (item.subtitle.isNotEmpty) Text(item.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (item.photos.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      item.photos.length == 1
                          ? AspectRatio(aspectRatio: 4 / 3, child: AppImage(item.photos.first))
                          : PhotoStrip(photos: item.photos, size: 120),
                    ],
                    if (item.reflection.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 3)),
                        ),
                        child: Text(
                          item.reflection,
                          maxLines: 6,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(fontFamily: 'Lora', fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
