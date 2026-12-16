import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilities/json_codec_x.dart';

enum HabitFrequency {
  daily('Daily', 'day'),
  weekly('Weekly', 'week'),
  monthly('Monthly', 'month');

  const HabitFrequency(this.label, this.unit);
  final String label;
  final String unit;

  static HabitFrequency fromName(String? name) =>
      HabitFrequency.values.firstWhere((f) => f.name == name, orElse: () => HabitFrequency.daily);
}

/// A recurring routine, independent of goals but optionally linked to one.
class Habit extends Equatable {
  const Habit({
    required this.id,
    required this.title,
    this.description = '',
    this.frequency = HabitFrequency.daily,
    this.weekdays = const [],
    this.targetCount = 1,
    this.reminderTime,
    this.goalId,
    this.iconKey = 'spa',
    required this.color,
    this.archived = false,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final HabitFrequency frequency;

  /// For daily habits: the weekdays (1 = Mon .. 7 = Sun) it is scheduled on.
  /// Empty means every day.
  final List<int> weekdays;

  /// For weekly / monthly habits: completions needed per period.
  final int targetCount;

  /// `HH:mm`, or null for no reminder.
  final String? reminderTime;
  final String? goalId;
  final String iconKey;
  final Color color;
  final bool archived;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool isScheduledOn(DateTime day) =>
      frequency != HabitFrequency.daily || weekdays.isEmpty || weekdays.contains(day.weekday);

  TimeOfDay? get reminder {
    final value = reminderTime;
    if (value == null) return null;
    final parts = value.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String get scheduleLabel {
    switch (frequency) {
      case HabitFrequency.daily:
        if (weekdays.isEmpty || weekdays.length == 7) return 'Every day';
        const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final sorted = [...weekdays]..sort();
        return sorted.map((d) => names[d - 1]).join(', ');
      case HabitFrequency.weekly:
        return '$targetCount× a week';
      case HabitFrequency.monthly:
        return '$targetCount× a month';
    }
  }

  Habit copyWith({
    String? title,
    String? description,
    HabitFrequency? frequency,
    List<int>? weekdays,
    int? targetCount,
    String? Function()? reminderTime,
    String? Function()? goalId,
    String? iconKey,
    Color? color,
    bool? archived,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Habit(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    frequency: frequency ?? this.frequency,
    weekdays: weekdays ?? this.weekdays,
    targetCount: targetCount ?? this.targetCount,
    reminderTime: reminderTime != null ? reminderTime() : this.reminderTime,
    goalId: goalId != null ? goalId() : this.goalId,
    iconKey: iconKey ?? this.iconKey,
    color: color ?? this.color,
    archived: archived ?? this.archived,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'description': description,
    'frequency': frequency.name,
    'weekdays': jsonEncode(weekdays),
    'target_count': targetCount,
    'reminder_time': reminderTime,
    'goal_id': goalId,
    'icon_key': iconKey,
    'color': color.toARGB32(),
    'archived': boolToInt(archived),
    'sort_order': sortOrder,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory Habit.fromMap(Map<String, Object?> map) => Habit(
    id: map['id'] as String,
    title: map['title'] as String,
    description: map['description'] as String? ?? '',
    frequency: HabitFrequency.fromName(map['frequency'] as String?),
    weekdays: (jsonDecode(map['weekdays'] as String? ?? '[]') as List).cast<int>(),
    targetCount: map['target_count'] as int? ?? 1,
    reminderTime: map['reminder_time'] as String?,
    goalId: map['goal_id'] as String?,
    iconKey: map['icon_key'] as String? ?? 'spa',
    color: Color(map['color'] as int),
    archived: parseBool(map['archived']),
    sortOrder: map['sort_order'] as int? ?? 0,
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
  );

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    frequency,
    weekdays,
    targetCount,
    reminderTime,
    goalId,
    iconKey,
    color,
    archived,
    sortOrder,
    createdAt,
    updatedAt,
  ];
}
