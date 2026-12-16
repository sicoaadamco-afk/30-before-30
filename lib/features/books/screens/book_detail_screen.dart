import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/books_cubit.dart';
import '../models/book.dart';
import '../widgets/book_widgets.dart';

class BookDetailScreen extends StatelessWidget {
  const BookDetailScreen({super.key, required this.bookId});
  final String bookId;

  @override
  Widget build(BuildContext context) {
    final book = context.select<BooksCubit, Book?>((c) => c.state.books.where((b) => b.id == bookId).firstOrNull);
    if (book == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.menu_book_outlined,
          title: 'Book not found',
          message: 'It may have been deleted.',
        ),
      );
    }
    final theme = Theme.of(context);
    final f = context.read<SettingsCubit>().formatters;
    final cubit = context.read<BooksCubit>();
    Future<void> update(Book Function(Book b) change, [String? message]) async {
      final result = await cubit.update(book.id, change);
      if (context.mounted) AppFeedback.result(context, result, successMessage: message);
    }

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(Routes.bookEdit(book.id)),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final ok = await AppFeedback.confirm(
                context,
                title: 'Delete this book?',
                message: 'Notes and quotes will be removed too.',
              );
              if (!ok || !context.mounted) return;
              final result = await cubit.delete(book.id);
              if (context.mounted && AppFeedback.result(context, result, successMessage: 'Book deleted')) context.pop();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(book: book, width: 96),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(book.title, style: theme.textTheme.headlineSmall),
                    if (book.author.isNotEmpty) Text('by ${book.author}', style: theme.textTheme.bodyLarge),
                    if (book.genre.isNotEmpty) Text(book.genre, style: theme.textTheme.labelMedium),
                    const SizedBox(height: 10),
                    RatingStars(
                      rating: book.rating,
                      size: 28,
                      onChanged: (r) => update((b) => b.copyWith(rating: r)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SegmentedButton<ReadingStatus>(
            showSelectedIcon: false,
            segments: [
              for (final s in ReadingStatus.values)
                ButtonSegment(
                  value: s,
                  label: Text(s.label, style: const TextStyle(fontSize: 12)),
                ),
            ],
            selected: {book.status},
            onSelectionChanged: (s) => update(
              (b) => b.copyWith(status: s.first),
              s.first == ReadingStatus.finished ? 'Another book finished' : null,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            children: [
              if (book.startDate != null) Text('Started ${f.date(book.startDate)}', style: theme.textTheme.bodySmall),
              if (book.finishedAt != null)
                Text('Finished ${f.date(book.finishedAt)}', style: theme.textTheme.bodySmall),
            ],
          ),
          SectionHeader(
            'Favorite quotes',
            actionLabel: 'Add',
            onAction: () async {
              final quote = await AppFeedback.prompt(context, title: 'Add a quote', maxLines: 4, confirmLabel: 'Add');
              if (quote == null || quote.trim().isEmpty) return;
              await update((b) => b.copyWith(quotes: [...b.quotes, quote.trim()]), 'Quote saved');
            },
          ),
          if (book.quotes.isEmpty)
            Text('Lines that stayed with you will live here.', style: theme.textTheme.bodySmall)
          else
            for (final q in book.quotes)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '"$q"',
                          style: theme.textTheme.bodyLarge?.copyWith(fontFamily: 'Lora', fontStyle: FontStyle.italic),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove quote',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => update((b) => b.copyWith(quotes: [...b.quotes]..remove(q))),
                      ),
                    ],
                  ),
                ),
              ),
          if (book.notes.isNotEmpty) ...[const SectionHeader('Notes'), AppCard(child: Text(book.notes))],
          if (book.reflection.isNotEmpty) ...[const SectionHeader('Reflection'), AppCard(child: Text(book.reflection))],
        ],
      ),
    );
  }
}
