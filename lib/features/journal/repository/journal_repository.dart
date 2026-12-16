import '../models/journal_entry.dart';

abstract class JournalRepository {
  /// Newest first.
  Future<List<JournalEntry>> getEntries();
  Future<List<JournalEntry>> getEntriesForGoal(String goalId);
  Future<JournalEntry?> getEntry(String id);
  Future<JournalEntry> saveEntry(JournalEntry entry);
  Future<void> deleteEntry(String id);
}
