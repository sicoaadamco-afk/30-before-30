import 'dart:async';

/// Logical data areas that can change.
enum DataScope { categories, goals, milestones, journal, habits, habitLogs, books, achievements, templates, settings }

/// Broadcasts which data areas changed after every write.
///
/// Cubits subscribe to the scopes they care about and reload, which keeps all
/// screens in sync immediately (e.g. the dashboard refreshes when a goal's
/// status changes on another screen). A future sync engine can listen here too.
class DataChangeBus {
  final _controller = StreamController<Set<DataScope>>.broadcast();

  Stream<Set<DataScope>> get stream => _controller.stream;

  void notify(Set<DataScope> scopes) {
    if (!_controller.isClosed && scopes.isNotEmpty) _controller.add(scopes);
  }

  void notifyAll() => notify(DataScope.values.toSet());

  /// Emits whenever any of [scopes] changes.
  Stream<void> on(Set<DataScope> scopes) => stream.where((changed) => changed.any(scopes.contains));

  Future<void> dispose() => _controller.close();
}
