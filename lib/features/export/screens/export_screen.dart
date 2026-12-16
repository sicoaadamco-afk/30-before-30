import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';
import '../cubit/export_cubit.dart';
import '../services/journey_pdf_builder.dart';

/// Export My Journey: create a PDF keepsake.
class ExportScreen extends StatelessWidget {
  const ExportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocConsumer<ExportCubit, ExportState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == ExportStatus.done) AppFeedback.success(context, state.message ?? 'Done');
        if (state.status == ExportStatus.failure) AppFeedback.error(context, state.message ?? 'Export failed');
      },
      builder: (context, state) {
        final cubit = context.read<ExportCubit>();
        final o = state.options;
        final busy = state.status == ExportStatus.working;
        ExportOptions copy({bool? photos, bool? journal, bool? books, bool? unfolding}) => ExportOptions(
          includePhotos: photos ?? o.includePhotos,
          includeJournal: journal ?? o.includeJournal,
          includeBooks: books ?? o.includeBooks,
          includeInProgress: unfolding ?? o.includeInProgress,
        );
        return Scaffold(
          appBar: AppBar(title: const Text('Export my journey')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AppCard(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_stories_outlined, color: theme.colorScheme.primary, size: 32),
                    const SizedBox(height: 8),
                    Text('A keepsake of your twenties', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    const Text(
                      'Creates a beautiful PDF with the things you did, unplanned moments, photos, reflections, books and '
                      'journal pages. Made entirely on your phone, no internet needed.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Include photos'),
                value: o.includePhotos,
                onChanged: (v) => cubit.setOptions(copy(photos: v)),
              ),
              SwitchListTile(
                title: const Text('Include journal entries'),
                value: o.includeJournal,
                onChanged: (v) => cubit.setOptions(copy(journal: v)),
              ),
              SwitchListTile(
                title: const Text('Include books'),
                value: o.includeBooks,
                onChanged: (v) => cubit.setOptions(copy(books: v)),
              ),
              SwitchListTile(
                title: const Text('Include goals still unfolding'),
                value: o.includeInProgress,
                onChanged: (v) => cubit.setOptions(copy(unfolding: v)),
              ),
              const SizedBox(height: 16),
              if (busy) const Padding(padding: EdgeInsets.only(bottom: 12), child: LinearProgressIndicator()),
              FilledButton.icon(
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(busy ? 'Creating…' : 'Create PDF keepsake'),
                onPressed: busy ? null : cubit.export,
              ),
            ],
          ),
        );
      },
    );
  }
}
