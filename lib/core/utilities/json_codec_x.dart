import 'dart:convert';

/// Helpers for storing simple lists inside SQLite TEXT columns.
List<String> decodeStringList(Object? raw) {
  if (raw == null) return const [];
  final text = raw as String;
  if (text.isEmpty) return const [];
  return (jsonDecode(text) as List).cast<String>();
}

String encodeStringList(List<String> values) => jsonEncode(values);

DateTime? parseDate(Object? raw) => raw == null ? null : DateTime.tryParse(raw as String);

String? formatDate(DateTime? date) => date?.toIso8601String();

bool parseBool(Object? raw) => raw == 1 || raw == true;

int boolToInt(bool value) => value ? 1 : 0;
