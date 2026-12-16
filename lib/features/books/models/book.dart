import 'package:equatable/equatable.dart';

import '../../../core/utilities/json_codec_x.dart';

enum ReadingStatus {
  wantToRead('Want to read'),
  reading('Reading'),
  finished('Finished'),
  paused('Paused');

  const ReadingStatus(this.label);
  final String label;

  static ReadingStatus fromName(String? name) =>
      ReadingStatus.values.firstWhere((s) => s.name == name, orElse: () => ReadingStatus.wantToRead);
}

class Book extends Equatable {
  const Book({
    required this.id,
    required this.title,
    this.author = '',
    this.coverPhoto,
    this.genre = '',
    this.status = ReadingStatus.wantToRead,
    this.startDate,
    this.finishedAt,
    this.rating = 0,
    this.quotes = const [],
    this.notes = '',
    this.reflection = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String author;
  final String? coverPhoto;
  final String genre;
  final ReadingStatus status;
  final DateTime? startDate;
  final DateTime? finishedAt;

  /// 0 (unrated) .. 5
  final int rating;
  final List<String> quotes;
  final String notes;
  final String reflection;
  final DateTime createdAt;
  final DateTime updatedAt;

  Book copyWith({
    String? title,
    String? author,
    String? Function()? coverPhoto,
    String? genre,
    ReadingStatus? status,
    DateTime? Function()? startDate,
    DateTime? Function()? finishedAt,
    int? rating,
    List<String>? quotes,
    String? notes,
    String? reflection,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Book(
    id: id,
    title: title ?? this.title,
    author: author ?? this.author,
    coverPhoto: coverPhoto != null ? coverPhoto() : this.coverPhoto,
    genre: genre ?? this.genre,
    status: status ?? this.status,
    startDate: startDate != null ? startDate() : this.startDate,
    finishedAt: finishedAt != null ? finishedAt() : this.finishedAt,
    rating: rating ?? this.rating,
    quotes: quotes ?? this.quotes,
    notes: notes ?? this.notes,
    reflection: reflection ?? this.reflection,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'author': author,
    'cover_photo': coverPhoto,
    'genre': genre,
    'status': status.name,
    'start_date': formatDate(startDate),
    'finished_at': formatDate(finishedAt),
    'rating': rating,
    'quotes': encodeStringList(quotes),
    'notes': notes,
    'reflection': reflection,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory Book.fromMap(Map<String, Object?> map) => Book(
    id: map['id'] as String,
    title: map['title'] as String,
    author: map['author'] as String? ?? '',
    coverPhoto: map['cover_photo'] as String?,
    genre: map['genre'] as String? ?? '',
    status: ReadingStatus.fromName(map['status'] as String?),
    startDate: parseDate(map['start_date']),
    finishedAt: parseDate(map['finished_at']),
    rating: map['rating'] as int? ?? 0,
    quotes: decodeStringList(map['quotes']),
    notes: map['notes'] as String? ?? '',
    reflection: map['reflection'] as String? ?? '',
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
  );

  @override
  List<Object?> get props => [
    id,
    title,
    author,
    coverPhoto,
    genre,
    status,
    startDate,
    finishedAt,
    rating,
    quotes,
    notes,
    reflection,
    createdAt,
    updatedAt,
  ];
}
