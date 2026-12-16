import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/settings/cubit/settings_cubit.dart';
import '../constants/app_constants.dart';
import '../constants/app_icons.dart';

/// Tappable date field that opens a date picker.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.icon = Icons.event_outlined,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final formatters = context.read<SettingsCubit>().formatters;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? now,
          firstDate: firstDate ?? DateTime(now.year - 40),
          lastDate: lastDate ?? DateTime(now.year + 30),
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: value == null
              ? null
              : IconButton(icon: const Icon(Icons.close), tooltip: 'Clear', onPressed: () => onChanged(null)),
        ),
        child: Text(value == null ? 'Not set' : formatters.date(value), maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

/// Grid of selectable icons from [AppIcons].
class IconPicker extends StatelessWidget {
  const IconPicker({super.key, required this.selected, required this.onSelected, this.color});

  final String selected;
  final ValueChanged<String> onSelected;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final entry in AppIcons.all.entries)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onSelected(entry.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: entry.key == selected
                    ? (color ?? scheme.primary).withValues(alpha: 0.18)
                    : scheme.surfaceContainerLow,
                border: Border.all(color: entry.key == selected ? (color ?? scheme.primary) : scheme.outlineVariant),
              ),
              child: Icon(
                entry.value,
                size: 22,
                color: entry.key == selected ? (color ?? scheme.primary) : scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

/// Muted colour swatches.
class ColorChoice extends StatelessWidget {
  const ColorChoice({super.key, required this.selected, required this.onSelected});

  static const palette = [
    Color(0xFF7D8F69),
    Color(0xFF8FA89B),
    Color(0xFFB08968),
    Color(0xFFA3966A),
    Color(0xFF6F7F8C),
    Color(0xFFC08C84),
    Color(0xFFC9A66B),
    Color(0xFF9C8AA5),
    Color(0xFFB5735A),
    Color(0xFF5F6F52),
  ];

  final Color selected;
  final ValueChanged<Color> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final c in palette)
          GestureDetector(
            onTap: () => onSelected(c),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: Border.all(
                  color: c.toARGB32() == selected.toARGB32()
                      ? Theme.of(context).colorScheme.onSurface
                      : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: c.toARGB32() == selected.toARGB32()
                  ? const Icon(Icons.check, size: 18, color: Colors.white)
                  : null,
            ),
          ),
      ],
    );
  }
}

/// Row of mood choices.
class MoodPicker extends StatelessWidget {
  const MoodPicker({super.key, required this.selected, required this.onChanged});
  final Mood? selected;
  final ValueChanged<Mood?> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final mood in Mood.values)
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onChanged(selected == mood ? null : mood),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: selected == mood ? scheme.primary.withValues(alpha: 0.16) : Colors.transparent,
                ),
                child: Column(
                  children: [
                    Icon(mood.icon, color: selected == mood ? scheme.primary : scheme.onSurfaceVariant),
                    const SizedBox(height: 4),
                    Text(mood.label, style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Small rounded square icon used for goals, categories and habits.
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.iconKey, required this.color, this.size = 40});
  final String iconKey;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(size * 0.32)),
    child: Icon(AppIcons.of(iconKey), color: color, size: size * 0.52),
  );
}
