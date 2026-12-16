import 'package:material_ui/material_ui.dart';

import '../utilities/result.dart';

/// Consistent success / error feedback and confirmation dialogs.
class AppFeedback {
  AppFeedback._();

  static void success(BuildContext context, String message) => _show(context, message, isError: false);

  static void error(BuildContext context, String message) => _show(context, message, isError: true);

  /// Shows [successMessage] on success or the failure's message on error.
  /// Returns true on success.
  static bool result(BuildContext context, Result<Object?> result, {String? successMessage}) {
    if (!context.mounted) return result.isSuccess;
    switch (result) {
      case Success():
        if (successMessage != null) success(context, successMessage);
        return true;
      case Failure(:final message):
        error(context, message);
        return false;
    }
  }

  static void _show(BuildContext context, String message, {required bool isError}) {
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError ? Icons.error_outline : Icons.check_circle_outline,
                color: isError ? scheme.onError : scheme.onInverseSurface,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: isError ? scheme.error : null,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  /// Asks the user to confirm an action. Returns true if confirmed.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Delete',
    bool destructive = true,
  }) async {
    final scheme = Theme.of(context).colorScheme;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError)
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Simple single-field text prompt.
  static Future<String?> prompt(
    BuildContext context, {
    required String title,
    String initial = '',
    String label = '',
    String confirmLabel = 'Save',
    int maxLines = 1,
  }) {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: maxLines,
          minLines: 1,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: label.isEmpty ? null : label),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text), child: Text(confirmLabel)),
        ],
      ),
    ).whenComplete(controller.dispose);
  }
}
