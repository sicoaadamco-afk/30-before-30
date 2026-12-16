import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/categories_cubit.dart';
import '../models/goal.dart';
import '../models/goal_status.dart';

/// Colour of a goal: its category colour, or a neutral fallback.
Color goalColor(BuildContext context, Goal goal) =>
    context.select<CategoriesCubit, Color?>((c) => c.state.byId(goal.categoryId)?.color) ?? AppColors.completed;

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.dense = false});
  final GoalStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final label = context.select<SettingsCubit, String>((c) => c.state.statusLabel(status));
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 5),
      decoration: BoxDecoration(color: status.color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: dense ? 12 : 14, color: status.color),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: status.color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// List card for a goal in "My 30 Things".
class GoalCard extends StatelessWidget {
  const GoalCard({super.key, required this.goal, required this.index, this.onTap, this.trailing});

  final Goal goal;
  final int index;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = goalColor(context, goal);
    final category = context.select<CategoriesCubit, String?>((c) => c.state.byId(goal.categoryId)?.name);
    final formatters = context.read<SettingsCubit>().formatters;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          _Cover(goal: goal, color: color, index: index),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  goal.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    decoration: goal.isCompleted ? TextDecoration.lineThrough : null,
                    decorationColor: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusChip(goal.status, dense: true),
                    if (category != null) Text(category, style: theme.textTheme.labelSmall?.copyWith(color: color)),
                    if (goal.targetDate != null && !goal.isCompleted)
                      Text(
                        '· ${formatters.date(goal.targetDate)}',
                        style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                  ],
                ),
                if (!goal.isCompleted && goal.progress > 0) ...[
                  const SizedBox(height: 10),
                  SoftProgressBar(value: goal.progress / 100, color: color, height: 5),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.goal, required this.color, required this.index});
  final Goal goal;
  final Color color;
  final int index;

  @override
  Widget build(BuildContext context) {
    const size = 54.0;
    if (goal.coverPhoto != null) {
      return SizedBox(
        width: size,
        height: size,
        child: AppImage(goal.coverPhoto!, width: size, height: size),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(16)),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(goal.isCompleted ? Icons.check_rounded : AppIcons.of(goal.iconKey), color: color, size: 26),
          Positioned(
            left: 6,
            top: 4,
            child: Text(
              '${index + 1}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
