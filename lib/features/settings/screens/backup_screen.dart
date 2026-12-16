import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';
import '../cubit/backup_cubit.dart';

class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocConsumer<BackupCubit, BackupState>(
      listenWhen: (a, b) => a.status != b.status && b.message != null,
      listener: (context, state) {
        if (state.status == BackupStatus.success) AppFeedback.success(context, state.message!);
        if (state.status == BackupStatus.failure) AppFeedback.error(context, state.message!);
      },
      builder: (context, state) {
        final cubit = context.read<BackupCubit>();
        final busy = state.status == BackupStatus.working;
        return Scaffold(
          appBar: AppBar(title: const Text('Backup & restore')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AppCard(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                child: const Row(
                  children: [
                    Icon(Icons.lock_outline),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Your goals, journal and photos live only on this phone. '
                        'Make a backup now and then and keep it somewhere safe (Google Drive, email to yourself, a laptop).',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (busy) const LinearProgressIndicator(),
              SwitchListTile(
                title: const Text('Include photos'),
                subtitle: const Text('Bigger file, but a complete copy'),
                value: state.includePhotos,
                onChanged: busy ? null : cubit.setIncludePhotos,
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                icon: const Icon(Icons.ios_share),
                label: const Text('Create backup and share'),
                onPressed: busy ? null : () => cubit.export(),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.save_alt),
                label: const Text('Save backup to device'),
                onPressed: busy ? null : () => cubit.export(share: false),
              ),
              const SizedBox(height: 32),
              Text('Restore', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              const Text('Pick a 30 Before 30 backup file (.json). This replaces everything currently in the app.'),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
                icon: const Icon(Icons.restore),
                label: const Text('Restore from backup'),
                onPressed: busy
                    ? null
                    : () async {
                        final ok = await AppFeedback.confirm(
                          context,
                          title: 'Replace all data?',
                          message:
                              'Restoring will replace your current goals, journal, habits, books and settings with the backup. '
                              'Consider making a backup of the current data first.',
                          confirmLabel: 'Restore',
                        );
                        if (ok) await cubit.restore();
                      },
              ),
            ],
          ),
        );
      },
    );
  }
}
