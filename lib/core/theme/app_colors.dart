import 'package:material_ui/material_ui.dart';

/// Japandi-inspired neutral palette.
class AppColors {
  AppColors._();

  // Light surfaces
  static const cream = Color(0xFFF5F0E6);
  static const warmWhite = Color(0xFFFBF8F3);
  static const beige = Color(0xFFE8DFD0);
  static const sand = Color(0xFFD9CBB5);
  static const ink = Color(0xFF2F2A25);
  static const inkSoft = Color(0xFF6B6259);

  // Dark surfaces
  static const night = Color(0xFF1B1916);
  static const nightSurface = Color(0xFF25221E);
  static const nightHigh = Color(0xFF302C27);
  static const paper = Color(0xFFEDE6DA);
  static const paperSoft = Color(0xFFB5AB9E);

  // Status colours (muted)
  static const notStarted = Color(0xFFB9AE9F);
  static const inProgress = Color(0xFFC9A66B);
  static const completed = Color(0xFF7D8F69);
  static const onHold = Color(0xFF9C8AA5);
  static const danger = Color(0xFFB5655A);
}

/// User-selectable accent colours.
enum AccentPalette {
  sage('Sage', Color(0xFF7D8F69)),
  clay('Clay', Color(0xFFB08968)),
  moss('Moss', Color(0xFF5F6F52)),
  stone('Stone', Color(0xFF6F7F8C)),
  terracotta('Terracotta', Color(0xFFB5735A)),
  plum('Dusk', Color(0xFF8C7A99));

  const AccentPalette(this.label, this.color);
  final String label;
  final Color color;

  static AccentPalette fromName(String? name) =>
      AccentPalette.values.firstWhere((a) => a.name == name, orElse: () => AccentPalette.sage);
}
