import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

/// A user-editable goal category.
class Category extends Equatable {
  const Category({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.color,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String iconKey;
  final Color color;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  Category copyWith({String? name, String? iconKey, Color? color, int? sortOrder, DateTime? updatedAt}) => Category(
    id: id,
    name: name ?? this.name,
    iconKey: iconKey ?? this.iconKey,
    color: color ?? this.color,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'icon_key': iconKey,
    'color': color.toARGB32(),
    'sort_order': sortOrder,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory Category.fromMap(Map<String, Object?> map) => Category(
    id: map['id'] as String,
    name: map['name'] as String,
    iconKey: map['icon_key'] as String,
    color: Color(map['color'] as int),
    sortOrder: map['sort_order'] as int? ?? 0,
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
  );

  @override
  List<Object?> get props => [id, name, iconKey, color, sortOrder, createdAt, updatedAt];
}
