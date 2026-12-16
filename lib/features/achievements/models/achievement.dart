import 'package:equatable/equatable.dart';

import '../../../core/utilities/json_codec_x.dart';

/// An unplanned achievement: something meaningful that was never on the list.
class Achievement extends Equatable {
  const Achievement({
    required this.id,
    required this.title,
    this.description = '',
    this.categoryId,
    required this.achievedOn,
    this.photos = const [],
    this.reflection = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final String? categoryId;
  final DateTime achievedOn;
  final List<String> photos;
  final String reflection;
  final DateTime createdAt;
  final DateTime updatedAt;

  Achievement copyWith({
    String? title,
    String? description,
    String? Function()? categoryId,
    DateTime? achievedOn,
    List<String>? photos,
    String? reflection,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Achievement(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    categoryId: categoryId != null ? categoryId() : this.categoryId,
    achievedOn: achievedOn ?? this.achievedOn,
    photos: photos ?? this.photos,
    reflection: reflection ?? this.reflection,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'description': description,
    'category_id': categoryId,
    'achieved_on': achievedOn.toIso8601String(),
    'photos': encodeStringList(photos),
    'reflection': reflection,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory Achievement.fromMap(Map<String, Object?> map) => Achievement(
    id: map['id'] as String,
    title: map['title'] as String,
    description: map['description'] as String? ?? '',
    categoryId: map['category_id'] as String?,
    achievedOn: DateTime.parse(map['achieved_on'] as String),
    photos: decodeStringList(map['photos']),
    reflection: map['reflection'] as String? ?? '',
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
  );

  @override
  List<Object?> get props => [id, title, description, categoryId, achievedOn, photos, reflection, createdAt, updatedAt];
}
