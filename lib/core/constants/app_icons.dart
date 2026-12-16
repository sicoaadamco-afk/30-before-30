import 'package:material_ui/material_ui.dart';

/// Registry of selectable icons, stored in the database by key.
///
/// Storing keys (instead of raw code points) keeps icon tree-shaking working
/// in release builds and lets us change the visual later without migrations.
class AppIcons {
  AppIcons._();

  static const Map<String, IconData> all = {
    'spa': Icons.spa_outlined,
    'favorite': Icons.favorite_outline,
    'flight': Icons.flight_takeoff_outlined,
    'savings': Icons.savings_outlined,
    'school': Icons.school_outlined,
    'people': Icons.people_outline,
    'star': Icons.star_outline,
    'palette': Icons.palette_outlined,
    'book': Icons.menu_book_outlined,
    'fitness': Icons.fitness_center_outlined,
    'self_improvement': Icons.self_improvement_outlined,
    'hiking': Icons.hiking_outlined,
    'beach': Icons.beach_access_outlined,
    'camera': Icons.photo_camera_outlined,
    'music': Icons.music_note_outlined,
    'restaurant': Icons.restaurant_outlined,
    'home': Icons.home_outlined,
    'work': Icons.work_outline,
    'language': Icons.translate_outlined,
    'code': Icons.code_outlined,
    'pets': Icons.pets_outlined,
    'park': Icons.park_outlined,
    'water': Icons.water_drop_outlined,
    'bed': Icons.bedtime_outlined,
    'run': Icons.directions_run_outlined,
    'bike': Icons.directions_bike_outlined,
    'brush': Icons.brush_outlined,
    'edit': Icons.edit_note_outlined,
    'volunteer': Icons.volunteer_activism_outlined,
    'celebration': Icons.celebration_outlined,
    'map': Icons.map_outlined,
    'lightbulb': Icons.lightbulb_outline,
    'eco': Icons.eco_outlined,
    'coffee': Icons.local_cafe_outlined,
    'flag': Icons.flag_outlined,
    'trophy': Icons.emoji_events_outlined,
    'sun': Icons.wb_sunny_outlined,
    'heart_hand': Icons.handshake_outlined,
    'piano': Icons.piano_outlined,
    'car': Icons.directions_car_outlined,
  };

  static const String fallbackKey = 'flag';

  static IconData of(String? key) => all[key] ?? all[fallbackKey]!;
}
