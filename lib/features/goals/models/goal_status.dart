import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

enum GoalStatus {
  notStarted('Not started', AppColors.notStarted, Icons.radio_button_unchecked),
  inProgress('In progress', AppColors.inProgress, Icons.timelapse_outlined),
  completed('Completed', AppColors.completed, Icons.check_circle_outline),
  onHold('On hold', AppColors.onHold, Icons.pause_circle_outline);

  const GoalStatus(this.defaultLabel, this.color, this.icon);
  final String defaultLabel;
  final Color color;
  final IconData icon;

  static GoalStatus fromName(String? name) =>
      GoalStatus.values.firstWhere((s) => s.name == name, orElse: () => GoalStatus.notStarted);
}

enum GoalPriority {
  low('Low'),
  medium('Medium'),
  high('High');

  const GoalPriority(this.label);
  final String label;

  static GoalPriority fromIndex(int? index) =>
      GoalPriority.values[(index ?? 1).clamp(0, GoalPriority.values.length - 1)];
}
