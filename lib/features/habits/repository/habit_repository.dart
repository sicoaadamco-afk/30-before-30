import '../models/habit.dart';
import '../models/habit_log.dart';

abstract class HabitRepository {
  Future<List<Habit>> getHabits({bool includeArchived = false});
  Future<Habit?> getHabit(String id);
  Future<Habit> saveHabit(Habit habit);
  Future<void> deleteHabit(String id);
  Future<void> setArchived(String id, bool archived);
  Future<void> reorderHabits(List<String> orderedIds);

  Future<List<HabitLog>> getLogs({String? habitId});

  /// Marks [habitId] done (or not) on [day].
  Future<void> setDone(String habitId, DateTime day, bool done);
}
