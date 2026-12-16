import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Centralised theme configuration (Material 3).
class AppTheme {
  AppTheme._();

  static const _radius = 20.0;
  static const headingFamily = 'Lora';
  static const bodyFamily = 'NunitoSans';

  static ThemeData light(AccentPalette accent) => _build(
    ColorScheme.fromSeed(seedColor: accent.color, brightness: Brightness.light).copyWith(
      primary: accent.color,
      surface: AppColors.warmWhite,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.inkSoft,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: AppColors.cream,
      surfaceContainer: AppColors.cream,
      surfaceContainerHigh: AppColors.beige,
      surfaceContainerHighest: AppColors.sand,
      outlineVariant: AppColors.beige,
      error: AppColors.danger,
    ),
    scaffold: AppColors.cream,
  );

  static ThemeData dark(AccentPalette accent) {
    final lifted = Color.lerp(accent.color, Colors.white, 0.25)!;
    return _build(
      ColorScheme.fromSeed(seedColor: accent.color, brightness: Brightness.dark).copyWith(
        primary: lifted,
        surface: AppColors.nightSurface,
        onSurface: AppColors.paper,
        onSurfaceVariant: AppColors.paperSoft,
        surfaceContainerLowest: AppColors.night,
        surfaceContainerLow: AppColors.nightSurface,
        surfaceContainer: AppColors.nightSurface,
        surfaceContainerHigh: AppColors.nightHigh,
        surfaceContainerHighest: const Color(0xFF3A352F),
        outlineVariant: const Color(0xFF3A352F),
        error: const Color(0xFFD98A7E),
      ),
      scaffold: AppColors.night,
    );
  }

  static ThemeData _build(ColorScheme scheme, {required Color scaffold}) {
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: bodyFamily);
    final text = base.textTheme
        .copyWith(
          displaySmall: base.textTheme.displaySmall?.copyWith(fontFamily: headingFamily, fontWeight: FontWeight.w600),
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
            fontFamily: headingFamily,
            fontWeight: FontWeight.w600,
          ),
          headlineSmall: base.textTheme.headlineSmall?.copyWith(fontFamily: headingFamily, fontWeight: FontWeight.w600),
          titleLarge: base.textTheme.titleLarge?.copyWith(fontFamily: headingFamily, fontWeight: FontWeight.w600),
          titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.45),
          bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.5),
        )
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(_radius));
    return base.copyWith(
      scaffoldBackgroundColor: scaffold,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radius),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStatePropertyAll(text.labelSmall),
        height: 68,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      dialogTheme: DialogThemeData(shape: shape, backgroundColor: scheme.surface),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      listTileTheme: ListTileThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    );
  }
}
