import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/router/routes.dart';
import '../../../core/services/reminder_service.dart';
import '../../../core/sync/account_service.dart';
import '../../../core/sync/sync_engine.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/feedback.dart';
import '../../goals/models/goal_status.dart';
import '../cubit/settings_cubit.dart';
import '../models/app_settings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsCubit>().state;
    final cubit = context.read<SettingsCubit>();
    final f = cubit.formatters;
    final theme = Theme.of(context);

    Future<void> editText(String title, String current, AppSettings Function(String v) apply) async {
      final value = await AppFeedback.prompt(context, title: title, initial: current);
      if (value != null) await cubit.update((_) => apply(value.trim()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          const _Header('Personal'),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Your name'),
            subtitle: Text(s.displayName.isEmpty ? 'Used in greetings and your keepsake' : s.displayName),
            onTap: () => editText('Your name', s.displayName, (v) => s.copyWith(displayName: v)),
          ),
          ListTile(
            leading: const Icon(Icons.cake_outlined),
            title: const Text('Birthday'),
            subtitle: Text(s.birthday == null ? 'Not set' : f.date(s.birthday)),
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: s.birthday ?? DateTime(now.year - 25),
                firstDate: DateTime(now.year - 60),
                lastDate: now,
              );
              if (picked != null) await cubit.update((x) => x.copyWith(birthday: () => picked));
            },
          ),
          ListTile(
            leading: const Icon(Icons.title),
            title: const Text('App name'),
            subtitle: Text(s.appName),
            onTap: () =>
                editText('App name', s.appName, (v) => s.copyWith(appName: v.isEmpty ? AppConstants.appName : v)),
          ),
          ListTile(
            leading: const Icon(Icons.short_text),
            title: const Text('Subtitle'),
            subtitle: Text(s.subtitle),
            onTap: () => editText('Subtitle', s.subtitle, (v) => s.copyWith(subtitle: v)),
          ),
          const _Header('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_outlined), label: Text('Light')),
                ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto_outlined), label: Text('Auto')),
                ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_outlined), label: Text('Dark')),
              ],
              selected: {s.themeMode},
              onSelectionChanged: (v) => cubit.update((x) => x.copyWith(themeMode: v.first)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final a in AccentPalette.values)
                  InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: () => cubit.update((x) => x.copyWith(accent: a)),
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: a.color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: s.accent == a ? theme.colorScheme.onSurface : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                          child: s.accent == a ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                        ),
                        const SizedBox(height: 4),
                        Text(a.label, style: theme.textTheme.labelSmall),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard_customize_outlined),
            title: const Text('Dashboard widgets'),
            subtitle: Text('${s.dashboardWidgets.length} shown'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.dashboardLayout),
          ),
          const _Header('Goals'),
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('Categories'),
            subtitle: const Text('Create, rename, reorder and delete'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.categories),
          ),
          ListTile(
            leading: const Icon(Icons.label_outline),
            title: const Text('Status labels'),
            subtitle: Text(GoalStatus.values.map(s.statusLabel).join(' · ')),
            onTap: () => _editStatusLabels(context, s),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard_outlined),
            title: const Text('Goal templates'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.templates),
          ),
          const _Header('Modules'),
          for (final m in AppModule.values)
            SwitchListTile(
              secondary: Icon(switch (m) {
                AppModule.journal => Icons.auto_stories_outlined,
                AppModule.habits => Icons.repeat,
                AppModule.books => Icons.menu_book_outlined,
              }),
              title: Text(m.label),
              value: s.isEnabled(m),
              onChanged: (v) => cubit.toggleModule(m, v),
            ),
          // Browsers cannot show scheduled reminders, so the web app hides them.
          if (!kIsWeb) ...[
            const _Header('Reminders'),
            SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined),
              title: const Text('Gentle reminders'),
              subtitle: const Text('Habit, journal and target-date nudges. Never nagging.'),
              value: s.remindersEnabled,
              onChanged: (v) async {
                if (v) {
                  final granted = await sl<ReminderService>().requestPermission();
                  if (!granted && context.mounted) {
                    AppFeedback.error(context, 'Notifications are blocked. You can allow them in system settings.');
                    return;
                  }
                }
                await cubit.update((x) => x.copyWith(remindersEnabled: v));
              },
            ),
            ListTile(
              enabled: s.remindersEnabled,
              leading: const Icon(Icons.edit_note_outlined),
              title: const Text('Daily journal reminder'),
              subtitle: Text(s.journalReminder ?? 'Off'),
              trailing: s.journalReminder == null
                  ? null
                  : IconButton(
                      tooltip: 'Turn off',
                      icon: const Icon(Icons.close),
                      onPressed: () => cubit.update((x) => x.copyWith(journalReminder: () => null)),
                    ),
              onTap: () async {
                final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 21, minute: 0));
                if (t == null) return;
                final value = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                await cubit.update((x) => x.copyWith(journalReminder: () => value));
              },
            ),
            ListTile(
              enabled: s.remindersEnabled,
              leading: const Icon(Icons.flag_outlined),
              title: const Text('Target date reminder'),
              trailing: DropdownButton<int>(
                value: s.deadlineReminderDays,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Off')),
                  DropdownMenuItem(value: 1, child: Text('1 day before')),
                  DropdownMenuItem(value: 3, child: Text('3 days before')),
                  DropdownMenuItem(value: 7, child: Text('1 week before')),
                  DropdownMenuItem(value: 14, child: Text('2 weeks before')),
                ],
                onChanged: s.remindersEnabled ? (v) => cubit.update((x) => x.copyWith(deadlineReminderDays: v)) : null,
              ),
            ),
          ],
          const _Header('Formats'),
          ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: const Text('Currency'),
            trailing: DropdownButton<String>(
              value: s.currencyCode,
              underline: const SizedBox.shrink(),
              items: [
                for (final c in AppConstants.currencies)
                  DropdownMenuItem(value: c.code, child: Text('${c.symbol} ${c.code}')),
              ],
              onChanged: (v) => cubit.update((x) => x.copyWith(currencyCode: v)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.calendar_today_outlined),
            title: const Text('Date format'),
            subtitle: Text(f.date(DateTime.now())),
            trailing: DropdownButton<String>(
              value: s.datePattern,
              underline: const SizedBox.shrink(),
              items: [for (final p in AppConstants.dateFormats) DropdownMenuItem(value: p, child: Text(p))],
              onChanged: (v) => cubit.update((x) => x.copyWith(datePattern: v)),
            ),
          ),
          const _Header('Your data'),
          const _SyncTile(),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Backup & restore'),
            subtitle: Text(
              sl<SyncEngine>().enabled
                  ? 'Download a copy of everything, or restore one'
                  : 'Everything stays on this device unless you export it',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.backup),
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: const Text('Export My Journey (PDF)'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.export),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              '30 Before 30 · v1.0 · local-first, works offline',
              style: theme.textTheme.labelSmall?.copyWith(color: AppColors.inkSoft),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editStatusLabels(BuildContext context, AppSettings s) async {
    final controllers = {for (final st in GoalStatus.values) st: TextEditingController(text: s.statusLabel(st))};
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Status labels'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final st in GoalStatus.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: controllers[st],
                  decoration: InputDecoration(
                    labelText: st.defaultLabel,
                    prefixIcon: Icon(st.icon, color: st.color),
                  ),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved == true && context.mounted) {
      final labels = {
        for (final e in controllers.entries)
          if (e.value.text.trim().isNotEmpty && e.value.text.trim() != e.key.defaultLabel) e.key: e.value.text.trim(),
      };
      await context.read<SettingsCubit>().update((x) => x.copyWith(statusLabels: labels));
    }
    for (final c in controllers.values) {
      c.dispose();
    }
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
    child: Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: Theme.of(context).colorScheme.primary, letterSpacing: 1.2),
    ),
  );
}

/// Shows where entries are saved, and on the website lets a person sign in
/// so their phone, tablet and computer share one journal.
class _SyncTile extends StatelessWidget {
  const _SyncTile();

  @override
  Widget build(BuildContext context) {
    final engine = sl<SyncEngine>();
    final account = sl<AccountService>();
    return ListenableBuilder(
      listenable: Listenable.merge([engine.status, account.signedIn]),
      builder: (context, _) {
        final status = engine.status.value;
        final email = account.signedIn.value;
        if (status == SyncStatus.off && account.available && email == null) {
          return ListTile(
            leading: const Icon(Icons.devices_outlined),
            title: const Text('Use on all your devices'),
            subtitle: const Text(
              'Sign in with your email and a password to keep your phone and tablet in step. Optional.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _signIn(context, account),
          );
        }
        final (icon, title, subtitle) = switch (status) {
          SyncStatus.synced => (
            Icons.cloud_done_outlined,
            'Saved to your account',
            email == null ? 'Open the same link on your phone or tablet to see everything' : 'Signed in as $email',
          ),
          SyncStatus.syncing ||
          SyncStatus.connecting => (Icons.cloud_sync_outlined, 'Saving…', 'Bringing your devices up to date'),
          SyncStatus.error => (
            Icons.cloud_off_outlined,
            'Could not save to your account just now',
            '${engine.lastError ?? 'Unknown problem'}\nYour entries are safe on this device. Tap to try again.',
          ),
          SyncStatus.off => (Icons.phone_android_outlined, 'Saved on this device', 'Entries live on this device only'),
        };
        return ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(subtitle),
          onTap: status == SyncStatus.error ? engine.flush : null,
          trailing: email == null
              ? null
              : TextButton(
                  onPressed: () async {
                    final ok = await AppFeedback.confirm(
                      context,
                      title: 'Sign out?',
                      message: 'Your entries stay on this device and in your account.',
                      confirmLabel: 'Sign out',
                    );
                    if (ok) await account.signOut();
                  },
                  child: const Text('Sign out'),
                ),
        );
      },
    );
  }

  Future<void> _signIn(BuildContext context, AccountService account) async {
    final message = await showDialog<String>(
      context: context,
      builder: (_) => _SignInDialog(account: account),
    );
    if (message != null && context.mounted) AppFeedback.success(context, message);
  }
}

/// Email + password sign-in. Works in any browser, including home-screen apps,
/// because nothing depends on opening a link in the same browser.
class _SignInDialog extends StatefulWidget {
  const _SignInDialog({required this.account});
  final AccountService account;

  @override
  State<_SignInDialog> createState() => _SignInDialogState();
}

class _SignInDialogState extends State<_SignInDialog> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (!email.contains('@')) return setState(() => _error = 'Please enter your email.');
    if (password.length < 6) return setState(() => _error = 'Please use a password with at least 6 characters.');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_creating) {
        final signedIn = await widget.account.createAccount(email, password);
        if (!mounted) return;
        Navigator.pop(
          context,
          signedIn
              ? 'Account created. Your journal now follows you.'
              : 'Almost there: open the email we sent to confirm, then sign in here with your password.',
        );
      } else {
        await widget.account.signInWithPassword(email, password);
        if (mounted) Navigator.pop(context, 'Signed in. Your journal now follows you.');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = AccountService.describe(e);
        });
      }
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (!email.contains('@')) return setState(() => _error = 'Type your email first.');
    try {
      await widget.account.resetPassword(email);
      if (mounted) setState(() => _error = 'We emailed you a link to set a new password.');
    } catch (e) {
      if (mounted) setState(() => _error = AccountService.describe(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(_creating ? 'Create your account' : 'Sign in'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Use the same email and password on your phone, tablet and computer to see one journal everywhere.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              autofillHints: [_creating ? AutofillHints.newPassword : AutofillHints.password],
              decoration: const InputDecoration(labelText: 'Password (6+ characters)'),
              onSubmitted: (_) => _busy ? null : _submit(),
            ),
            if (_error != null) ...[const SizedBox(height: 12), Text(_error!, style: TextStyle(color: scheme.error))],
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                TextButton(
                  onPressed: _busy ? null : () => setState(() => _creating = !_creating),
                  child: Text(_creating ? 'I already have an account' : 'New here? Create an account'),
                ),
                if (!_creating) TextButton(onPressed: _busy ? null : _forgot, child: const Text('Forgot password?')),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(_creating ? 'Create account' : 'Sign in'),
        ),
      ],
    );
  }
}
