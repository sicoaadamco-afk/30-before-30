import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utilities/view_status.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../memory_lane/models/memory_item.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../../settings/models/app_settings.dart';
import '../cubit/statistics_cubit.dart';
import '../models/statistics_report.dart';
import '../widgets/stat_charts.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: BlocBuilder<StatisticsCubit, StatisticsState>(
        builder: (context, state) {
          final report = state.report;
          if (state.status == ViewStatus.failure) {
            return ErrorView(message: state.error ?? '', onRetry: context.read<StatisticsCubit>().load);
          }
          if (report == null) return const LoadingView();
          return _Body(report: report);
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.report});
  final StatisticsReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsCubit>().state;
    final f = context.read<SettingsCubit>().formatters;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
      children: [
        const SectionHeader('Overall'),
        AppCard(child: StatusDonut(report: report)),
        const SectionHeader('By category'),
        AppCard(child: CategoryBars(categories: report.categories)),
        const SectionHeader('Monthly accomplishments'),
        AppCard(child: MonthlyBarChart(months: report.months)),
        const SectionHeader('Goals completed over time'),
        AppCard(
          child: ProgressLineChart(months: report.months, cumulative: report.cumulativeCompleted),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _Tile(
                icon: Icons.local_fire_department_outlined,
                title: 'Most active month',
                value: report.mostActiveMonth == null
                    ? '—'
                    : DateFormat('MMM yyyy').format(report.mostActiveMonth!.month),
                caption: report.mostActiveMonth == null
                    ? 'Still to come'
                    : '${report.mostActiveMonth!.total} accomplishments',
              ),
            ),
            const SizedBox(width: 12),
            if (settings.isEnabled(AppModule.books))
              Expanded(
                child: _Tile(
                  icon: Icons.menu_book_outlined,
                  title: 'Books this year',
                  value: '${report.booksThisYear}',
                  caption: '${report.booksTotal} finished in total',
                ),
              ),
          ],
        ),
        if (settings.isEnabled(AppModule.habits)) ...[
          const SectionHeader('Habits'),
          AppCard(
            child: Row(
              children: [
                ProgressRing(
                  value: report.habitRate,
                  size: 72,
                  stroke: 7,
                  child: Text('${(report.habitRate * 100).round()}%'),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('30-day completion rate', style: theme.textTheme.titleMedium),
                      Text(
                        '${report.habitCheckIns} check-ins · best streak ${report.bestStreak}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        SectionHeader(
          'Accomplishment timeline',
          actionLabel: 'Memory Lane',
          onAction: () => context.push(Routes.memoryLane),
        ),
        if (report.timeline.isEmpty)
          Text('Completed goals, unplanned wins and finished books will appear here.', style: theme.textTheme.bodySmall)
        else
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (final item in report.timeline.take(8))
                  ListTile(
                    leading: Icon(switch (item.kind) {
                      MemoryKind.goal => Icons.check_circle_outline,
                      MemoryKind.achievement => Icons.auto_awesome_outlined,
                      MemoryKind.book => Icons.menu_book_outlined,
                    }, color: theme.colorScheme.primary),
                    title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Text(f.date(item.date), style: theme.textTheme.labelSmall),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, required this.value, required this.caption});
  final IconData icon;
  final String title;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(height: 8),
          Text(title, style: theme.textTheme.labelMedium),
          Text(value, style: theme.textTheme.headlineSmall),
          Text(caption, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
