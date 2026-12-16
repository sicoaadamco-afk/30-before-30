import 'package:material_ui/material_ui.dart';

/// Seed data and option lists. Nothing here is hard-wired into features:
/// default categories are only *seeded* into the database once and are fully
/// editable afterwards.
class AppConstants {
  AppConstants._();

  static const String appName = '30 Before 30';
  static const String defaultSubtitle = 'A gentle record of how I lived, learned and grew';
  static const int goalSlots = 30;
  static const int milestoneAge = 30;

  static const List<SeedCategory> defaultCategories = [
    SeedCategory('Personal Growth', 'self_improvement', Color(0xFF7D8F69)),
    SeedCategory('Health & Wellness', 'spa', Color(0xFF8FA89B)),
    SeedCategory('Travel & Adventure', 'flight', Color(0xFFB08968)),
    SeedCategory('Financial Goals', 'savings', Color(0xFFA3966A)),
    SeedCategory('Career & Learning', 'school', Color(0xFF6F7F8C)),
    SeedCategory('Relationships', 'people', Color(0xFFC08C84)),
    SeedCategory('Experiences', 'star', Color(0xFFC9A66B)),
    SeedCategory('Creativity & Hobbies', 'palette', Color(0xFF9C8AA5)),
  ];

  static const List<String> reflectionPrompts = [
    'What did I learn?',
    'What challenged me?',
    'What am I proud of?',
    'What would I do differently?',
    'How did this experience change my perspective?',
  ];

  /// Gentle, non-pressuring daily messages. One is picked per day.
  static const List<String> motivationalMessages = [
    'There is no deadline on becoming yourself.',
    'Small steps still move you forward.',
    'Rest is part of the journey, not a detour from it.',
    'You are allowed to change the list. You are allowed to change.',
    'Notice one good thing about today.',
    'Progress is not always visible. Growth still counts.',
    'The goal is a life well lived, not a list fully checked.',
    'Be as patient with yourself as you would be with a friend.',
    'Some seasons are for planting, others for harvest.',
    'What would make today feel meaningful?',
    'You have already done so many things you once thought you could not.',
    'Slow is still a speed.',
    'Write down a moment you want to remember.',
    'Curiosity is a wonderful compass.',
    'You do not need to earn rest.',
    'Your twenties are a story, not a scoreboard.',
    'Celebrate the tiny wins too.',
    'Courage can be quiet.',
    'It is okay to put a goal on hold. It will wait for you.',
    'Look how far you have come.',
    'Make room for the unplanned. Those are often the best parts.',
    'Do one kind thing for future you.',
    'Every chapter teaches something.',
    'Joy is a valid reason.',
    'You are growing, even on the ordinary days.',
    'Gratitude turns what we have into enough.',
    'Begin where you are. Use what you have.',
    'The best time to start was yesterday. The next best is whenever you are ready.',
    'Let today be simple.',
    'Breathe. You are doing better than you think.',
  ];

  static const List<CurrencyOption> currencies = [
    CurrencyOption('PHP', '₱', 'Philippine Peso'),
    CurrencyOption('USD', r'$', 'US Dollar'),
    CurrencyOption('EUR', '€', 'Euro'),
    CurrencyOption('JPY', '¥', 'Japanese Yen', decimals: 0),
    CurrencyOption('KRW', '₩', 'Korean Won', decimals: 0),
    CurrencyOption('SGD', r'S$', 'Singapore Dollar'),
    CurrencyOption('AUD', r'A$', 'Australian Dollar'),
    CurrencyOption('GBP', '£', 'British Pound'),
  ];

  static const List<String> dateFormats = [
    'MMM d, yyyy', // Dec 16, 2026 (common in the Philippines)
    'MM/dd/yyyy',
    'dd/MM/yyyy',
    'd MMM yyyy',
    'yyyy-MM-dd',
  ];

  static const List<String> bookGenres = [
    'Fiction',
    'Non-fiction',
    'Self-help',
    'Biography',
    'Fantasy',
    'Romance',
    'Mystery',
    'Science',
    'History',
    'Poetry',
    'Business',
    'Other',
  ];
}

class SeedCategory {
  const SeedCategory(this.name, this.iconKey, this.color);
  final String name;
  final String iconKey;
  final Color color;
}

class CurrencyOption {
  const CurrencyOption(this.code, this.symbol, this.name, {this.decimals = 2});
  final String code;
  final String symbol;
  final String name;
  final int decimals;
}

/// Mood scale for journal entries (1 = low, 5 = great).
enum Mood {
  rough(1, 'Rough', Icons.sentiment_very_dissatisfied_outlined),
  low(2, 'Low', Icons.sentiment_dissatisfied_outlined),
  okay(3, 'Okay', Icons.sentiment_neutral_outlined),
  good(4, 'Good', Icons.sentiment_satisfied_outlined),
  great(5, 'Great', Icons.sentiment_very_satisfied_outlined);

  const Mood(this.score, this.label, this.icon);
  final int score;
  final String label;
  final IconData icon;

  static Mood? fromScore(int? score) {
    for (final m in Mood.values) {
      if (m.score == score) return m;
    }
    return null;
  }
}
