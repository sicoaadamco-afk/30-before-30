import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

enum CalendarEventType {
  goalDeadline('Goal target', Icons.flag_outlined, AppColors.inProgress),
  milestone('Milestone', Icons.linear_scale, Color(0xFFB08968)),
  goalCompleted('Completed', Icons.check_circle_outline, AppColors.completed),
  habit('Habit', Icons.repeat, Color(0xFF8FA89B)),
  journal('Journal', Icons.edit_note_outlined, Color(0xFF9C8AA5)),
  achievement('Unplanned win', Icons.auto_awesome_outlined, Color(0xFFC08C84)),
  book('Book finished', Icons.menu_book_outlined, Color(0xFF6F7F8C));

  const CalendarEventType(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

class CalendarEvent extends Equatable {
  const CalendarEvent({required this.type, required this.title, required this.date, this.refId});

  final CalendarEventType type;
  final String title;
  final DateTime date;

  /// Id of the related record, used for navigation.
  final String? refId;

  @override
  List<Object?> get props => [type, title, date, refId];
}
