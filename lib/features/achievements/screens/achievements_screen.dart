import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utilities/view_status.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/achievements_cubit.dart';

/// Unplanned Achievements: spontaneous experiences worth remembering.
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final f = context.read<SettingsCubit>().formatters;
    return Scaffold(
      appBar: AppBar(title: const Text('Unplanned moments')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.momentNew),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Log a moment'),
      ),
      body: BlocBuilder<AchievementsCubit, AchievementsState>(
        builder: (context, state) {
          if (state.status == ViewStatus.initial || state.status == ViewStatus.loading) return const LoadingView();
          if (state.status == ViewStatus.failure) {
            return ErrorView(message: state.error ?? '', onRetry: context.read<AchievementsCubit>().load);
          }
          if (state.items.isEmpty) {
            return EmptyState(
              icon: Icons.auto_awesome_outlined,
              title: 'Life happens off-list',
              message:
                  'A spontaneous trip, a brave conversation, a new friend. Record the good things you never planned.',
              actionLabel: 'Log a moment',
              onAction: () => context.push(Routes.momentNew),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: state.items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final a = state.items[i];
              return AppCard(
                onTap: () => context.push(Routes.momentEdit(a.id)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(f.date(a.achievedOn), style: Theme.of(context).textTheme.labelSmall),
                    Text(a.title, style: Theme.of(context).textTheme.titleMedium),
                    if (a.description.isNotEmpty) Text(a.description, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (a.photos.isNotEmpty) ...[const SizedBox(height: 8), PhotoStrip(photos: a.photos, size: 72)],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
