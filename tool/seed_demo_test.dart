// Seeds realistic demo data for screenshots / manual testing.
// Usage: SEED_DB=/path/to/thirty_before_thirty.db flutter test tool/seed_demo_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:thirty_before_thirty/core/constants/app_constants.dart';
import 'package:thirty_before_thirty/core/database/app_database.dart';
import 'package:thirty_before_thirty/features/achievements/models/achievement.dart';
import 'package:thirty_before_thirty/features/achievements/repository/sqlite_achievement_repository.dart';
import 'package:thirty_before_thirty/features/books/models/book.dart';
import 'package:thirty_before_thirty/features/books/repository/sqlite_book_repository.dart';
import 'package:thirty_before_thirty/features/goals/models/goal.dart';
import 'package:thirty_before_thirty/features/goals/models/goal_status.dart';
import 'package:thirty_before_thirty/features/goals/models/milestone.dart';
import 'package:thirty_before_thirty/features/goals/repository/sqlite_category_repository.dart';
import 'package:thirty_before_thirty/features/goals/repository/sqlite_goal_repository.dart';
import 'package:thirty_before_thirty/features/habits/models/habit.dart';
import 'package:thirty_before_thirty/features/habits/repository/sqlite_habit_repository.dart';
import 'package:thirty_before_thirty/features/journal/models/journal_entry.dart';
import 'package:thirty_before_thirty/features/journal/repository/sqlite_journal_repository.dart';

void main() {
  test('seed demo data', () async {
    final path = Platform.environment['SEED_DB']!;
    final photos = (Platform.environment['SEED_PHOTOS'] ?? '').split(',').where((p) => p.isNotEmpty).toList();
    sqfliteFfiInit();
    final db = AppDatabase(factory: databaseFactoryFfiNoIsolate, path: path);
    await db.open();
    final now = DateTime.now();
    DateTime ago(int days) => now.subtract(Duration(days: days));
    final cats = {for (final c in await SqliteCategoryRepository(db).getCategories()) c.name: c.id};
    final goals = SqliteGoalRepository(db);
    var n = 0;
    Future<Goal> g(String title, String cat, String icon,
        {GoalStatus status = GoalStatus.notStarted, int progress = 0, int? doneDaysAgo, int? targetIn, String reflection = '', List<String> pics = const []}) async {
      n++;
      return goals.saveGoal(Goal(
        id: 'g$n',
        title: title,
        categoryId: cats[cat],
        iconKey: icon,
        status: status,
        progress: status == GoalStatus.completed ? 100 : progress,
        autoProgress: false,
        completedAt: doneDaysAgo == null ? null : ago(doneDaysAgo),
        targetDate: targetIn == null ? null : now.add(Duration(days: targetIn)),
        reflection: reflection,
        photos: pics,
        startDate: ago(200),
        createdAt: now,
        updatedAt: now,
      ));
    }

    await g('See the rice terraces of Batad', 'Travel & Adventure', 'hiking', status: GoalStatus.completed, doneDaysAgo: 40,
        reflection: 'I learned that slowing down is a gift. The climb was hard but the view made me cry a little.', pics: photos.take(1).toList());
    await g('Build a 3-month emergency fund', 'Financial Goals', 'savings', status: GoalStatus.completed, doneDaysAgo: 95,
        reflection: 'Small, boring transfers every payday added up to real peace of mind.');
    await g('Learn to swim', 'Health & Wellness', 'water', status: GoalStatus.completed, doneDaysAgo: 160, reflection: 'Being a beginner at 26 is brave.');
    final read = await g('Read 12 books in one year', 'Personal Growth', 'book', status: GoalStatus.inProgress, progress: 58);
    await g('Run a 10K', 'Health & Wellness', 'run', status: GoalStatus.inProgress, progress: 40, targetIn: 21);
    await g('Hold a conversation in Japanese', 'Career & Learning', 'language', status: GoalStatus.inProgress, progress: 25, targetIn: 120);
    await g('Host a dinner for my barkada', 'Relationships', 'restaurant', status: GoalStatus.completed, doneDaysAgo: 12,
        reflection: 'The best nights are the simple ones.', pics: photos.skip(1).take(1).toList());
    await g('Paint with watercolors every month', 'Creativity & Hobbies', 'palette', status: GoalStatus.onHold, progress: 30);
    await g('Watch the sunrise at Mt. Pulag', 'Experiences', 'sun', targetIn: 9);
    await g('Volunteer at an animal shelter', 'Experiences', 'pets');
    await g('Get my driver\'s license', 'Personal Growth', 'car', status: GoalStatus.inProgress, progress: 70, targetIn: 30);
    await g('Visit Japan in cherry blossom season', 'Travel & Adventure', 'flight', targetIn: 100);
    await g('Learn to play a song on piano', 'Creativity & Hobbies', 'piano');
    await g('Start investing in index funds', 'Financial Goals', 'savings');

    for (var i = 0; i < 12; i++) {
      final m = await goals.saveMilestone(Milestone(
        id: 'm$i',
        goalId: read.id,
        title: 'Book ${i + 1}',
        targetDate: DateTime(now.year, i + 1, 28),
        createdAt: now,
        updatedAt: now,
      ));
      if (i < 7) await goals.toggleMilestone(m.id, true);
    }

    final journal = SqliteJournalRepository(db);
    final entries = [
      ('A slow Sunday', 'Coffee, a long walk, and finally finished my book. I did not open my laptop once.', Mood.great, 1, null),
      ('', 'Tired but proud. Ran 6km without stopping for the first time.', Mood.good, 3, AppConstants.reflectionPrompts[2]),
      ('Work was a lot', 'Too many meetings. I need to protect my mornings.', Mood.low, 6, null),
      ('', 'That it is okay to rest without earning it.', Mood.okay, 9, AppConstants.reflectionPrompts[0]),
      ('Dinner with the barkada', 'We laughed until 1am. Adobo was a hit!', Mood.great, 12, null),
    ];
    var j = 0;
    for (final (title, body, mood, days, prompt) in entries) {
      await journal.saveEntry(JournalEntry(id: 'j${j++}', title: title, body: body, mood: mood, prompt: prompt, entryDate: ago(days), createdAt: now, updatedAt: now));
    }

    final habits = SqliteHabitRepository(db);
    final defs = [
      ('Read for 20 minutes', 'book', const Color(0xFF7D8F69), <int>[], 0.9),
      ('Pilates', 'self_improvement', const Color(0xFFC08C84), [1, 3, 5], 0.8),
      ('Journal before sleeping', 'edit', const Color(0xFF9C8AA5), <int>[], 0.6),
    ];
    var h = 0;
    for (final (title, icon, color, days, rate) in defs) {
      final habit = await habits.saveHabit(Habit(id: 'h${h++}', title: title, iconKey: icon, color: color, weekdays: days, createdAt: ago(60), updatedAt: now));
      for (var d = 1; d < 60; d++) {
        final day = ago(d);
        if (!habit.isScheduledOn(day)) continue;
        if ((d * 7 + h * 3) % 10 < rate * 10 || d < 6) await habits.setDone(habit.id, day, true);
      }
    }

    final books = SqliteBookRepository(db);
    final bookDefs = [
      ('Atomic Habits', 'James Clear', ReadingStatus.finished, 5, 20),
      ('Noli Me Tangere', 'José Rizal', ReadingStatus.finished, 4, 70),
      ('The Midnight Library', 'Matt Haig', ReadingStatus.finished, 5, 130),
      ('Educated', 'Tara Westover', ReadingStatus.reading, 0, 0),
      ('Ikigai', 'Héctor García', ReadingStatus.wantToRead, 0, 0),
    ];
    var b = 0;
    for (final (title, author, status, rating, days) in bookDefs) {
      final saved = await books.saveBook(Book(id: 'b${b++}', title: title, author: author, status: status, rating: rating, createdAt: now, updatedAt: now));
      if (status == ReadingStatus.finished) await books.saveBook(saved.copyWith(finishedAt: () => ago(days), startDate: () => ago(days + 20)));
    }

    final moments = SqliteAchievementRepository(db);
    await moments.saveAchievement(Achievement(
      id: 'a1',
      title: 'Spontaneous weekend in Siargao',
      description: 'Booked it on a Thursday night. No regrets.',
      categoryId: cats['Travel & Adventure'],
      achievedOn: ago(25),
      reflection: 'Saying yes can be its own kind of goal.',
      photos: photos.skip(2).take(1).toList(),
      createdAt: now,
      updatedAt: now,
    ));
    await moments.saveAchievement(Achievement(id: 'a2', title: 'Spoke up in a big meeting', achievedOn: ago(50), createdAt: now, updatedAt: now));
    await db.close();
  });
}
