import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/settings/cubit/settings_cubit.dart';
import '../../features/settings/models/app_settings.dart';
import 'state_views.dart';

/// Shows [child] only when [module] is enabled, otherwise a gentle prompt.
class ModuleGate extends StatelessWidget {
  const ModuleGate({super.key, required this.module, required this.child, this.title});

  final AppModule module;
  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final enabled = context.select<SettingsCubit, bool>((c) => c.state.isEnabled(module));
    if (enabled) return child;
    return Scaffold(
      appBar: AppBar(title: Text(title ?? module.label)),
      body: EmptyState(
        icon: Icons.toggle_off_outlined,
        title: '${module.label} is turned off',
        message: 'You switched this module off in Settings. Turn it back on anytime; your data is kept.',
        actionLabel: 'Turn it on',
        onAction: () => context.read<SettingsCubit>().toggleModule(module, true),
      ),
    );
  }
}
