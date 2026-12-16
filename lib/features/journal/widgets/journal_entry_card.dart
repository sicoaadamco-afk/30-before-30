import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../goals/cubit/goals_cubit.dart';
import '../models/journal_entry.dart';

class JournalEntryCard extends StatelessWidget {
  const JournalEntryCard({super.key, required this.entry});
  final JournalEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goalTitle = entry.goalId == null
        ? null
        : context.select<GoalsCubit, String?>(
            (c) => c.state.goals.where((g) => g.id == entry.goalId).firstOrNull?.title,
          );
    return AppCard(
      onTap: () => context.push(Routes.entry(entry.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Text(DateFormat('d').format(entry.entryDate), style: theme.textTheme.headlineSmall),
                Text(
                  DateFormat('EEE').format(entry.entryDate).toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                if (entry.mood != null) ...[
                  const SizedBox(height: 6),
                  Icon(entry.mood!.icon, size: 20, color: theme.colorScheme.primary),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (goalTitle != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Icon(Icons.flag_outlined, size: 14, color: theme.colorScheme.primary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            goalTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.primary),
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  entry.displayTitle,
                  style: theme.textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (entry.body.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    entry.body.trim(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
                if (entry.photos.isNotEmpty) ...[const SizedBox(height: 8), PhotoStrip(photos: entry.photos, size: 56)],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
