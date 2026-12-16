import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../models/book.dart';

class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.onChanged, this.size = 22});
  final int rating;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          GestureDetector(
            onTap: onChanged == null ? null : () => onChanged!(i == rating ? 0 : i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Icon(i <= rating ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: color),
            ),
          ),
      ],
    );
  }
}

class BookCover extends StatelessWidget {
  const BookCover({super.key, required this.book, this.width = 56});
  final Book book;
  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * 1.45;
    if (book.coverPhoto != null) return AppImage(book.coverPhoto!, width: width, height: height, radius: 8);
    const spines = [
      Color(0xFF7D8F69),
      Color(0xFFB08968),
      Color(0xFF6F7F8C),
      Color(0xFFC08C84),
      Color(0xFF9C8AA5),
      Color(0xFFA3966A),
    ];
    final color = spines[book.title.codeUnits.fold<int>(0, (a, b) => a + b) % spines.length];
    final initials = book.title
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: color.withValues(alpha: 0.2),
        border: Border(left: BorderSide(color: color, width: 5)),
      ),
      alignment: Alignment.center,
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: TextStyle(fontFamily: 'Lora', fontSize: width * 0.34, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class BookCard extends StatelessWidget {
  const BookCard({super.key, required this.book});
  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: () => context.push(Routes.book(book.id)),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          BookCover(book: book),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(book.title, style: theme.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (book.author.isNotEmpty) Text(book.author, style: theme.textTheme.bodySmall),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Chip(label: Text(book.status.label), visualDensity: VisualDensity.compact),
                    const SizedBox(width: 8),
                    if (book.rating > 0) RatingStars(rating: book.rating, size: 16),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
