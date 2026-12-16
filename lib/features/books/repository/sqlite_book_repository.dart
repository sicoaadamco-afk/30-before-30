import '../../../core/database/data_change_bus.dart';
import '../../../core/database/db_tables.dart';
import '../../../core/database/sqlite_repository.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/validators.dart';
import '../models/book.dart';
import 'book_repository.dart';

class SqliteBookRepository extends SqliteRepository implements BookRepository {
  SqliteBookRepository(super.database, {super.clock});

  @override
  Future<List<Book>> getBooks() async {
    final rows = await db.query(DbTables.books, orderBy: 'updated_at DESC');
    return rows.map(Book.fromMap).toList();
  }

  @override
  Future<Book?> getBook(String id) async {
    final rows = await db.query(DbTables.books, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Book.fromMap(rows.first);
  }

  @override
  Future<Book> saveBook(Book book) async {
    Validators.ensure(Validators.requiredText(book.title, field: 'Book title', max: 160));
    if (book.rating < 0 || book.rating > 5) throw const ValidationException('Rating must be 0 to 5');
    Validators.ensureDateOrder(book.startDate, book.finishedAt, message: 'Finish date must be after the start date');
    final timestamp = now();
    var stored = book.copyWith(updatedAt: timestamp);
    // Keep the finish date consistent with the status.
    if (stored.status == ReadingStatus.finished && stored.finishedAt == null) {
      stored = stored.copyWith(finishedAt: () => timestamp);
    }
    if (stored.status != ReadingStatus.finished && stored.finishedAt != null) {
      stored = stored.copyWith(finishedAt: () => null);
    }
    if (stored.status == ReadingStatus.reading && stored.startDate == null) {
      stored = stored.copyWith(startDate: () => timestamp);
    }
    final existing = await getBook(book.id);
    if (existing == null) {
      stored = stored.copyWith(createdAt: timestamp);
      await db.insert(DbTables.books, stored.toMap());
    } else {
      await db.update(DbTables.books, stored.toMap(), where: 'id = ?', whereArgs: [book.id]);
    }
    notify({DataScope.books});
    return stored;
  }

  @override
  Future<void> deleteBook(String id) async {
    await db.delete(DbTables.books, where: 'id = ?', whereArgs: [id]);
    notify({DataScope.books});
  }
}
