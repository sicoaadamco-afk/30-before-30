import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../cubit/settings_cubit.dart';
import '../models/app_settings.dart';

class DashboardLayoutScreen extends StatelessWidget {
  const DashboardLayoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsCubit>().state;
    final cubit = context.read<SettingsCubit>();
    final hidden = DashboardWidgetType.values.where((w) => !s.dashboardWidgets.contains(w)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard widgets')),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text('Drag to reorder what you see on Home. Switch off anything that does not feel helpful.'),
          ),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            onReorderItem: cubit.reorderDashboardWidgets,
            children: [
              for (final w in s.dashboardWidgets)
                SwitchListTile(
                  key: ValueKey(w),
                  secondary: const Icon(Icons.drag_handle),
                  title: Text(w.label),
                  value: true,
                  onChanged: (v) => cubit.toggleDashboardWidget(w, v),
                ),
            ],
          ),
          if (hidden.isNotEmpty) ...[
            const Divider(),
            for (final w in hidden)
              SwitchListTile(
                secondary: const Icon(Icons.visibility_off_outlined),
                title: Text(w.label),
                value: false,
                onChanged: (v) => cubit.toggleDashboardWidget(w, v),
              ),
          ],
        ],
      ),
    );
  }
}
