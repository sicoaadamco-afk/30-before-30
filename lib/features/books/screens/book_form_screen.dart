import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utilities/id_generator.dart';
import '../../../core/utilities/validators.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../cubit/books_cubit.dart';
import '../models/book.dart';
import '../widgets/book_widgets.dart';

class BookFormScreen extends StatefulWidget {
  const BookFormScreen({super.key, this.bookId});
  final String? bookId;

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late Book _book;
  late final _title = TextEditingController(text: _book.title);
  late final _author = TextEditingController(text: _book.author);
  late final _notes = TextEditingController(text: _book.notes);
  late final _reflection = TextEditingController(text: _book.reflection);
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final existing = widget.bookId == null
        ? null
        : context.read<BooksCubit>().state.books.where((b) => b.id == widget.bookId).firstOrNull;
    _book = existing ?? Book(id: IdGenerator.next(), title: '', createdAt: now, updatedAt: now);
  }

  @override
  void dispose() {
    for (final c in [_title, _author, _notes, _reflection]) {
      c.dispose();
    }
    super.dispose();
  }

  void _update(Book Function(Book b) change) => setState(() => _book = change(_book));

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final result = await context.read<BooksCubit>().save(
      _book.copyWith(
        title: _title.text.trim(),
        author: _author.text.trim(),
        notes: _notes.text.trim(),
        reflection: _reflection.text.trim(),
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (AppFeedback.result(context, result, successMessage: widget.bookId == null ? 'Book added' : 'Book updated')) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.bookId == null ? 'Add book' : 'Edit book'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(onPressed: _saving ? null : _save, child: const Text('Save')),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            Row(
              children: [
                BookCover(book: _book.copyWith(title: _title.text), width: 72),
                const SizedBox(width: 16),
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.image_outlined),
                        label: const Text('Cover'),
                        onPressed: () async {
                          final picked = await pickPhotos(context, multiple: false);
                          if (picked.isNotEmpty) _update((b) => b.copyWith(coverPhoto: () => picked.first));
                        },
                      ),
                      if (_book.coverPhoto != null)
                        TextButton(
                          onPressed: () => _update((b) => b.copyWith(coverPhoto: () => null)),
                          child: const Text('Remove'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              autofocus: widget.bookId == null,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (v) => Validators.requiredText(v, field: 'Book title', max: 160),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _author,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Author'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: AppConstants.bookGenres.contains(_book.genre) ? _book.genre : null,
              decoration: const InputDecoration(labelText: 'Genre'),
              items: [for (final g in AppConstants.bookGenres) DropdownMenuItem(value: g, child: Text(g))],
              onChanged: (g) => _update((b) => b.copyWith(genre: g ?? '')),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ReadingStatus>(
              isExpanded: true,
              initialValue: _book.status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: [for (final s in ReadingStatus.values) DropdownMenuItem(value: s, child: Text(s.label))],
              onChanged: (s) => _update((b) => b.copyWith(status: s)),
            ),
            const SizedBox(height: 12),
            Column(
              children: [
                DateField(
                  label: 'Started',
                  value: _book.startDate,
                  onChanged: (d) => _update((b) => b.copyWith(startDate: () => d)),
                ),
                const SizedBox(height: 12),
                DateField(
                  label: 'Finished',
                  icon: Icons.check_circle_outline,
                  value: _book.finishedAt,
                  onChanged: (d) => _update(
                    (b) => b.copyWith(finishedAt: () => d, status: d != null ? ReadingStatus.finished : b.status),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Rating'),
                const SizedBox(width: 12),
                RatingStars(
                  rating: _book.rating,
                  size: 30,
                  onChanged: (r) => _update((b) => b.copyWith(rating: r)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notes,
              minLines: 3,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Notes', alignLabelWithHint: true),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _reflection,
              minLines: 3,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Reflection: what will you take with you?',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
