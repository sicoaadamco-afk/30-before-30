import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/app_card.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../../settings/models/app_settings.dart';

/// Hub for secondary sections.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    final year = DateTime.now().year;
    final items = <_Item>[
      if (settings.isEnabled(AppModule.habits))
        const _Item(Icons.repeat, 'Habits', 'Routines & streaks', Routes.habits),
      if (settings.isEnabled(AppModule.books))
        const _Item(Icons.menu_book_outlined, 'Books', 'Reading tracker', Routes.books),
      const _Item(Icons.insights_outlined, 'Statistics', 'Charts & reports', Routes.statistics),
      const _Item(Icons.photo_album_outlined, 'Memory Lane', 'Everything you lived', Routes.memoryLane),
      const _Item(Icons.auto_awesome_outlined, 'Unplanned moments', 'Wins that weren\'t on the list', Routes.moments),
      _Item(Icons.card_giftcard_outlined, '$year Wrapped', 'Your year in review', '${Routes.wrapped}?year=$year'),
      const _Item(Icons.dashboard_customize_outlined, 'Goal templates', 'Reusable goal formats', Routes.templates),
      const _Item(Icons.picture_as_pdf_outlined, 'Export my journey', 'A PDF keepsake', Routes.export),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [for (final i in items) _Tile(item: i)],
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              subtitle: const Text('Theme, birthday, categories, modules, backup'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(Routes.settings),
            ),
          ),
        ],
      ),
    );
  }
}

class _Item {
  const _Item(this.icon, this.title, this.subtitle, this.route);
  final IconData icon;
  final String title;
  final String subtitle;
  final String route;
}

class _Tile extends StatelessWidget {
  const _Tile({required this.item});
  final _Item item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: () => context.push(item.route),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.icon, color: theme.colorScheme.primary),
          ),
          const Spacer(),
          Text(item.title, style: theme.textTheme.titleMedium),
          Text(item.subtitle, style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
