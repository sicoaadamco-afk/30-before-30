import 'package:equatable/equatable.dart';

import '../../../core/utilities/json_codec_x.dart';

/// A smaller step that belongs to a [Goal].
class Milestone extends Equatable {
  const Milestone({
    required this.id,
    required this.goalId,
    required this.title,
    this.description = '',
    this.targetDate,
    this.completed = false,
    this.completedAt,
    this.notes = '',
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String goalId;
  final String title;
  final String description;
  final DateTime? targetDate;
  final bool completed;
  final DateTime? completedAt;
  final String notes;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  Milestone copyWith({
    String? id,
    String? goalId,
    String? title,
    String? description,
    DateTime? Function()? targetDate,
    bool? completed,
    DateTime? Function()? completedAt,
    String? notes,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Milestone(
    id: id ?? this.id,
    goalId: goalId ?? this.goalId,
    title: title ?? this.title,
    description: description ?? this.description,
    targetDate: targetDate != null ? targetDate() : this.targetDate,
    completed: completed ?? this.completed,
    completedAt: completedAt != null ? completedAt() : this.completedAt,
    notes: notes ?? this.notes,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'goal_id': goalId,
    'title': title,
    'description': description,
    'target_date': formatDate(targetDate),
    'completed': boolToInt(completed),
    'completed_at': formatDate(completedAt),
    'notes': notes,
    'sort_order': sortOrder,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory Milestone.fromMap(Map<String, Object?> map) => Milestone(
    id: map['id'] as String,
    goalId: map['goal_id'] as String,
    title: map['title'] as String,
    description: map['description'] as String? ?? '',
    targetDate: parseDate(map['target_date']),
    completed: parseBool(map['completed']),
    completedAt: parseDate(map['completed_at']),
    notes: map['notes'] as String? ?? '',
    sortOrder: map['sort_order'] as int? ?? 0,
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
  );

  @override
  List<Object?> get props => [
    id,
    goalId,
    title,
    description,
    targetDate,
    completed,
    completedAt,
    notes,
    sortOrder,
    createdAt,
    updatedAt,
  ];
}
