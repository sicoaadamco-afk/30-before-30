import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thirty_before_thirty/core/database/app_database.dart';
import 'package:thirty_before_thirty/core/utilities/result.dart';
import 'package:thirty_before_thirty/features/books/models/book.dart';
import 'package:thirty_before_thirty/features/books/repository/sqlite_book_repository.dart';
import 'package:thirty_before_thirty/features/habits/models/habit.dart';
import 'package:thirty_before_thirty/features/habits/repository/sqlite_habit_repository.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase database;
  final now = DateTime(2026, 4, 2, 9);

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  test('habit logs are unique per day and toggle cleanly', () async {
    final repo = SqliteHabitRepository(database, clock: () => now);
    await repo.saveHabit(Habit(id: 'h', title: 'Pilates', color: Colors.green, createdAt: now, updatedAt: now));
    await repo.setDone('h', now, true);
    await repo.setDone('h', now, true); // duplicate is ignored
    expect(await repo.getLogs(habitId: 'h'), hasLength(1));
    await repo.setDone('h', now, false);
    expect(await repo.getLogs(habitId: 'h'), isEmpty);
  });

  test('deleting a habit removes its history', () async {
    final repo = SqliteHabitRepository(database, clock: () => now);
    await repo.saveHabit(Habit(id: 'h', title: 'Save money', color: Colors.green, createdAt: now, updatedAt: now));
    await repo.setDone('h', now, true);
    await repo.deleteHabit('h');
    expect(await repo.getLogs(), isEmpty);
  });

  test('rejects invalid habits', () async {
    final repo = SqliteHabitRepository(database, clock: () => now);
    expect(
      () => repo.saveHabit(Habit(id: 'x', title: '', color: Colors.green, createdAt: now, updatedAt: now)),
      throwsA(isA<ValidationException>()),
    );
  });

  test('finishing a book stamps the finish date; un-finishing clears it', () async {
    final repo = SqliteBookRepository(database, clock: () => now);
    final saved = await repo.saveBook(Book(id: 'b', title: 'Atomic Habits', status: ReadingStatus.finished, createdAt: now, updatedAt: now));
    expect(saved.finishedAt, now);
    final reopened = await repo.saveBook(saved.copyWith(status: ReadingStatus.reading));
    expect(reopened.finishedAt, isNull);
    expect((await repo.getBook('b'))!.status, ReadingStatus.reading);
  });

  test('rating must be between 0 and 5', () async {
    final repo = SqliteBookRepository(database, clock: () => now);
    expect(
      () => repo.saveBook(Book(id: 'b', title: 'X', rating: 6, createdAt: now, updatedAt: now)),
      throwsA(isA<ValidationException>()),
    );
  });
}
