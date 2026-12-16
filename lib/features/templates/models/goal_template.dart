import 'dart:convert';

import 'package:equatable/equatable.dart';

import '../../goals/models/goal_status.dart';

/// A milestone blueprint inside a template. [offsetDays] is relative to the
/// goal's start date, so templates can be reused at any time.
class TemplateMilestone extends Equatable {
  const TemplateMilestone({required this.title, this.description = '', this.offsetDays});

  final String title;
  final String description;
  final int? offsetDays;

  Map<String, Object?> toJson() => {'title': title, 'description': description, 'offsetDays': offsetDays};

  factory TemplateMilestone.fromJson(Map<String, Object?> json) => TemplateMilestone(
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    offsetDays: json['offsetDays'] as int?,
  );

  @override
  List<Object?> get props => [title, description, offsetDays];
}

/// A reusable goal format.
class GoalTemplate extends Equatable {
  const GoalTemplate({
    required this.id,
    required this.name,
    required this.title,
    this.description = '',
    this.categoryId,
    this.iconKey = 'flag',
    this.priority = GoalPriority.medium,
    this.milestones = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String title;
  final String description;
  final String? categoryId;
  final String iconKey;
  final GoalPriority priority;
  final List<TemplateMilestone> milestones;
  final DateTime createdAt;
  final DateTime updatedAt;

  GoalTemplate copyWith({
    String? name,
    String? title,
    String? description,
    String? Function()? categoryId,
    String? iconKey,
    GoalPriority? priority,
    List<TemplateMilestone>? milestones,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => GoalTemplate(
    id: id,
    name: name ?? this.name,
    title: title ?? this.title,
    description: description ?? this.description,
    categoryId: categoryId != null ? categoryId() : this.categoryId,
    iconKey: iconKey ?? this.iconKey,
    priority: priority ?? this.priority,
    milestones: milestones ?? this.milestones,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'title': title,
    'description': description,
    'category_id': categoryId,
    'icon_key': iconKey,
    'priority': priority.index,
    'milestones': jsonEncode(milestones.map((m) => m.toJson()).toList()),
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory GoalTemplate.fromMap(Map<String, Object?> map) => GoalTemplate(
    id: map['id'] as String,
    name: map['name'] as String,
    title: map['title'] as String,
    description: map['description'] as String? ?? '',
    categoryId: map['category_id'] as String?,
    iconKey: map['icon_key'] as String? ?? 'flag',
    priority: GoalPriority.fromIndex(map['priority'] as int?),
    milestones: (jsonDecode(map['milestones'] as String? ?? '[]') as List)
        .map((e) => TemplateMilestone.fromJson((e as Map).cast<String, Object?>()))
        .toList(),
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
  );

  @override
  List<Object?> get props => [
    id,
    name,
    title,
    description,
    categoryId,
    iconKey,
    priority,
    milestones,
    createdAt,
    updatedAt,
  ];
}
