import 'package:equatable/equatable.dart';

import '../../../core/utilities/json_codec_x.dart';
import 'goal_status.dart';

/// One of "my 30 things".
class Goal extends Equatable {
  const Goal({
    required this.id,
    required this.title,
    this.description = '',
    this.categoryId,
    this.iconKey = 'flag',
    this.coverPhoto,
    this.priority = GoalPriority.medium,
    this.startDate,
    this.targetDate,
    this.status = GoalStatus.notStarted,
    this.progress = 0,
    this.autoProgress = true,
    this.notes = '',
    this.completedAt,
    this.reflection = '',
    this.photos = const [],
    this.targetAmount,
    this.currentAmount,
    this.sortOrder = 0,
    this.archived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final String? categoryId;
  final String iconKey;
  final String? coverPhoto;
  final GoalPriority priority;
  final DateTime? startDate;
  final DateTime? targetDate;
  final GoalStatus status;

  /// 0..100
  final int progress;

  /// When true and the goal has milestones, progress is derived from them.
  final bool autoProgress;
  final String notes;
  final DateTime? completedAt;
  final String reflection;
  final List<String> photos;

  /// Optional money target, e.g. for financial goals (in the user's currency).
  final double? targetAmount;
  final double? currentAmount;
  final int sortOrder;
  final bool archived;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCompleted => status == GoalStatus.completed;
  bool get hasMoneyTarget => targetAmount != null && targetAmount! > 0;

  Goal copyWith({
    String? title,
    String? description,
    String? Function()? categoryId,
    String? iconKey,
    String? Function()? coverPhoto,
    GoalPriority? priority,
    DateTime? Function()? startDate,
    DateTime? Function()? targetDate,
    GoalStatus? status,
    int? progress,
    bool? autoProgress,
    String? notes,
    DateTime? Function()? completedAt,
    String? reflection,
    List<String>? photos,
    double? Function()? targetAmount,
    double? Function()? currentAmount,
    int? sortOrder,
    bool? archived,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? id,
  }) => Goal(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    categoryId: categoryId != null ? categoryId() : this.categoryId,
    iconKey: iconKey ?? this.iconKey,
    coverPhoto: coverPhoto != null ? coverPhoto() : this.coverPhoto,
    priority: priority ?? this.priority,
    startDate: startDate != null ? startDate() : this.startDate,
    targetDate: targetDate != null ? targetDate() : this.targetDate,
    status: status ?? this.status,
    progress: progress ?? this.progress,
    autoProgress: autoProgress ?? this.autoProgress,
    notes: notes ?? this.notes,
    completedAt: completedAt != null ? completedAt() : this.completedAt,
    reflection: reflection ?? this.reflection,
    photos: photos ?? this.photos,
    targetAmount: targetAmount != null ? targetAmount() : this.targetAmount,
    currentAmount: currentAmount != null ? currentAmount() : this.currentAmount,
    sortOrder: sortOrder ?? this.sortOrder,
    archived: archived ?? this.archived,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'description': description,
    'category_id': categoryId,
    'icon_key': iconKey,
    'cover_photo': coverPhoto,
    'priority': priority.index,
    'start_date': formatDate(startDate),
    'target_date': formatDate(targetDate),
    'status': status.name,
    'progress': progress,
    'auto_progress': boolToInt(autoProgress),
    'notes': notes,
    'completed_at': formatDate(completedAt),
    'reflection': reflection,
    'photos': encodeStringList(photos),
    'target_amount': targetAmount,
    'current_amount': currentAmount,
    'sort_order': sortOrder,
    'archived': boolToInt(archived),
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory Goal.fromMap(Map<String, Object?> map) => Goal(
    id: map['id'] as String,
    title: map['title'] as String,
    description: map['description'] as String? ?? '',
    categoryId: map['category_id'] as String?,
    iconKey: map['icon_key'] as String? ?? 'flag',
    coverPhoto: map['cover_photo'] as String?,
    priority: GoalPriority.fromIndex(map['priority'] as int?),
    startDate: parseDate(map['start_date']),
    targetDate: parseDate(map['target_date']),
    status: GoalStatus.fromName(map['status'] as String?),
    progress: map['progress'] as int? ?? 0,
    autoProgress: parseBool(map['auto_progress']),
    notes: map['notes'] as String? ?? '',
    completedAt: parseDate(map['completed_at']),
    reflection: map['reflection'] as String? ?? '',
    photos: decodeStringList(map['photos']),
    targetAmount: (map['target_amount'] as num?)?.toDouble(),
    currentAmount: (map['current_amount'] as num?)?.toDouble(),
    sortOrder: map['sort_order'] as int? ?? 0,
    archived: parseBool(map['archived']),
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
  );

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    categoryId,
    iconKey,
    coverPhoto,
    priority,
    startDate,
    targetDate,
    status,
    progress,
    autoProgress,
    notes,
    completedAt,
    reflection,
    photos,
    targetAmount,
    currentAmount,
    sortOrder,
    archived,
    createdAt,
    updatedAt,
  ];
}
