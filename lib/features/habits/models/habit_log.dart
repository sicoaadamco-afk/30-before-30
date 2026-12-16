import 'package:equatable/equatable.dart';

/// One completion of a habit on a given day.
class HabitLog extends Equatable {
  const HabitLog({required this.id, required this.habitId, required this.day, required this.createdAt});

  final String id;
  final String habitId;

  /// `yyyy-MM-dd`
  final String day;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'habit_id': habitId,
    'day': day,
    'created_at': createdAt.toIso8601String(),
  };

  factory HabitLog.fromMap(Map<String, Object?> map) => HabitLog(
    id: map['id'] as String,
    habitId: map['habit_id'] as String,
    day: map['day'] as String,
    createdAt: DateTime.parse(map['created_at'] as String),
  );

  @override
  List<Object?> get props => [id, habitId, day, createdAt];
}
