import 'package:equatable/equatable.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utilities/json_codec_x.dart';

/// A daily journal entry or a goal-specific reflection.
class JournalEntry extends Equatable {
  const JournalEntry({
    required this.id,
    this.title = '',
    this.body = '',
    this.mood,
    this.goalId,
    this.prompt,
    required this.entryDate,
    this.photos = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String body;
  final Mood? mood;
  final String? goalId;
  final String? prompt;
  final DateTime entryDate;
  final List<String> photos;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isReflection => goalId != null;

  String get displayTitle {
    if (title.trim().isNotEmpty) return title.trim();
    if (prompt != null && prompt!.isNotEmpty) return prompt!;
    final firstLine = body.trim().split('\n').first;
    return firstLine.isEmpty ? 'Untitled entry' : firstLine;
  }

  JournalEntry copyWith({
    String? title,
    String? body,
    Mood? Function()? mood,
    String? Function()? goalId,
    String? Function()? prompt,
    DateTime? entryDate,
    List<String>? photos,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => JournalEntry(
    id: id,
    title: title ?? this.title,
    body: body ?? this.body,
    mood: mood != null ? mood() : this.mood,
    goalId: goalId != null ? goalId() : this.goalId,
    prompt: prompt != null ? prompt() : this.prompt,
    entryDate: entryDate ?? this.entryDate,
    photos: photos ?? this.photos,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'body': body,
    'mood': mood?.score,
    'goal_id': goalId,
    'prompt': prompt,
    'entry_date': entryDate.toIso8601String(),
    'photos': encodeStringList(photos),
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory JournalEntry.fromMap(Map<String, Object?> map) => JournalEntry(
    id: map['id'] as String,
    title: map['title'] as String? ?? '',
    body: map['body'] as String? ?? '',
    mood: Mood.fromScore(map['mood'] as int?),
    goalId: map['goal_id'] as String?,
    prompt: map['prompt'] as String?,
    entryDate: DateTime.parse(map['entry_date'] as String),
    photos: decodeStringList(map['photos']),
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
  );

  @override
  List<Object?> get props => [id, title, body, mood, goalId, prompt, entryDate, photos, createdAt, updatedAt];
}
