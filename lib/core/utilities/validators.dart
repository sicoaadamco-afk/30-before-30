import 'result.dart';

/// Input validation used by forms (UI) and repositories (data integrity).
class Validators {
  Validators._();

  static String? requiredText(String? value, {String field = 'This field', int max = 120}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '$field is required';
    if (text.length > max) return '$field must be $max characters or less';
    return null;
  }

  static String? optionalNumber(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text.replaceAll(',', ''));
    if (parsed == null) return 'Enter a valid number';
    if (parsed < 0) return 'Must be zero or more';
    return null;
  }

  static String? positiveInt(String? value, {String field = 'Value'}) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed < 1) return '$field must be at least 1';
    return null;
  }

  /// Throws a [ValidationException] when [error] is non-null.
  static void ensure(String? error) {
    if (error != null) throw ValidationException(error);
  }

  static void ensureDateOrder(
    DateTime? start,
    DateTime? end, {
    String message = 'Target date must be after the start date',
  }) {
    if (start != null && end != null && end.isBefore(start)) {
      throw ValidationException(message);
    }
  }
}
