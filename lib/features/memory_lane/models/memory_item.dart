import 'package:equatable/equatable.dart';

import '../../books/models/book.dart';
import '../../statistics/models/journey_snapshot.dart';

enum MemoryKind { goal, achievement, book }

/// One moment in Memory Lane: a completed goal, unplanned achievement or
/// finished book, with its photos and reflection.
class MemoryItem extends Equatable {
  const MemoryItem({
    required this.kind,
    required this.refId,
    required this.title,
    required this.date,
    this.subtitle = '',
    this.photos = const [],
    this.reflection = '',
    this.categoryId,
  });

  final MemoryKind kind;
  final String refId;
  final String title;
  final DateTime date;
  final String subtitle;
  final List<String> photos;
  final String reflection;
  final String? categoryId;

  /// Newest first.
  static List<MemoryItem> fromSnapshot(JourneySnapshot s, {bool includeBooks = true}) {
    final items = <MemoryItem>[
      for (final g in s.goals)
        if (g.isCompleted && g.completedAt != null)
          MemoryItem(
            kind: MemoryKind.goal,
            refId: g.id,
            title: g.title,
            date: g.completedAt!,
            subtitle: g.description,
            photos: [if (g.coverPhoto != null) g.coverPhoto!, ...g.photos],
            reflection: g.reflection,
            categoryId: g.categoryId,
          ),
      for (final a in s.achievements)
        MemoryItem(
          kind: MemoryKind.achievement,
          refId: a.id,
          title: a.title,
          date: a.achievedOn,
          subtitle: a.description,
          photos: a.photos,
          reflection: a.reflection,
          categoryId: a.categoryId,
        ),
      if (includeBooks)
        for (final b in s.books)
          if (b.status == ReadingStatus.finished && b.finishedAt != null)
            MemoryItem(
              kind: MemoryKind.book,
              refId: b.id,
              title: b.title,
              date: b.finishedAt!,
              subtitle: b.author.isEmpty ? 'Finished reading' : 'by ${b.author}',
              photos: [if (b.coverPhoto != null) b.coverPhoto!],
              reflection: b.reflection,
            ),
    ];
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  @override
  List<Object?> get props => [kind, refId, title, date, subtitle, photos, reflection, categoryId];
}
