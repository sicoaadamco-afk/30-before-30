import '../models/book.dart';

abstract class BookRepository {
  Future<List<Book>> getBooks();
  Future<Book?> getBook(String id);
  Future<Book> saveBook(Book book);
  Future<void> deleteBook(String id);
}
