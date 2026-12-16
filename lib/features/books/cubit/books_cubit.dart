import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/database/sqlite_repository.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/view_status.dart';
import '../models/book.dart';
import '../repository/book_repository.dart';

class BooksState extends Equatable {
  const BooksState({
    this.status = ViewStatus.initial,
    this.books = const [],
    this.filter,
    required this.today,
    this.error,
  });

  final ViewStatus status;
  final List<Book> books;
  final ReadingStatus? filter;
  final DateTime today;
  final String? error;

  List<Book> get visible => filter == null ? books : books.where((b) => b.status == filter).toList();

  List<Book> finishedIn(int year, [int? month]) => books
      .where(
        (b) =>
            b.status == ReadingStatus.finished &&
            b.finishedAt != null &&
            b.finishedAt!.year == year &&
            (month == null || b.finishedAt!.month == month),
      )
      .toList();

  /// Books finished per month (index 0 = January) for [year].
  List<int> monthlyCounts(int year) => List.generate(12, (i) => finishedIn(year, i + 1).length);

  /// Years with at least one finished book, newest first.
  List<int> get years {
    final set = books.where((b) => b.finishedAt != null).map((b) => b.finishedAt!.year).toSet()..add(today.year);
    return set.toList()..sort((a, b) => b.compareTo(a));
  }

  BooksState copyWith({
    ViewStatus? status,
    List<Book>? books,
    ReadingStatus? Function()? filter,
    DateTime? today,
    String? error,
  }) => BooksState(
    status: status ?? this.status,
    books: books ?? this.books,
    filter: filter != null ? filter() : this.filter,
    today: today ?? this.today,
    error: error,
  );

  @override
  List<Object?> get props => [status, books, filter, today, error];
}

class BooksCubit extends Cubit<BooksState> with BusRefresh<BooksState> {
  BooksCubit(this._repository, DataChangeBus bus, {Clock? clock})
    : _now = clock ?? DateTime.now,
      super(BooksState(today: (clock ?? DateTime.now)())) {
    refreshOn(bus, {DataScope.books}, load);
  }

  final BookRepository _repository;
  final Clock _now;

  Future<void> load() async {
    if (state.books.isEmpty) emit(state.copyWith(status: ViewStatus.loading));
    try {
      emit(state.copyWith(status: ViewStatus.ready, books: await _repository.getBooks(), today: _now()));
    } catch (_) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Could not load your books'));
    }
  }

  void setFilter(ReadingStatus? status) => emit(state.copyWith(filter: () => status));

  Future<Result<Book>> save(Book book) => guard(() => _repository.saveBook(book));
  Future<Result<void>> delete(String id) => guard(() => _repository.deleteBook(id));

  Future<Result<Book>> update(String id, Book Function(Book book) change) => guard(() async {
    final book = await _repository.getBook(id);
    if (book == null) throw const AppException('That book no longer exists.');
    return _repository.saveBook(change(book));
  });
}
