import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../goals/models/goal_status.dart';

/// Dashboard sections the user can show, hide and reorder.
enum DashboardWidgetType {
  summary('Progress summary'),
  countdown('Countdown to 30'),
  tracker('30-item tracker'),
  motivation('Daily message'),
  habitsToday('Today\'s habits'),
  upcoming('Upcoming dates'),
  recent('Recently updated');

  const DashboardWidgetType(this.label);
  final String label;
}

/// Optional modules that can be switched off.
enum AppModule {
  journal('Journal'),
  habits('Habit tracker'),
  books('Book tracker');

  const AppModule(this.label);
  final String label;
}

/// Immutable user preferences, persisted as JSON in SharedPreferences.
class AppSettings extends Equatable {
  const AppSettings({
    this.appName = AppConstants.appName,
    this.subtitle = AppConstants.defaultSubtitle,
    this.themeMode = ThemeMode.system,
    this.accent = AccentPalette.sage,
    this.birthday,
    this.remindersEnabled = false,
    this.journalReminder,
    this.deadlineReminderDays = 3,
    this.statusLabels = const {},
    this.dashboardWidgets = DashboardWidgetType.values,
    this.currencyCode = 'PHP',
    this.datePattern = 'MMM d, yyyy',
    this.disabledModules = const {},
    this.monthlyReadingTarget = 1,
    this.displayName = '',
  });

  final String appName;
  final String subtitle;
  final ThemeMode themeMode;
  final AccentPalette accent;
  final DateTime? birthday;
  final bool remindersEnabled;

  /// `HH:mm` for a gentle daily journal nudge, or null.
  final String? journalReminder;

  /// Remind this many days before a goal's target date (0 = off).
  final int deadlineReminderDays;
  final Map<GoalStatus, String> statusLabels;

  /// Ordered list of visible dashboard widgets.
  final List<DashboardWidgetType> dashboardWidgets;
  final String currencyCode;
  final String datePattern;
  final Set<AppModule> disabledModules;
  final int monthlyReadingTarget;
  final String displayName;

  bool isEnabled(AppModule module) => !disabledModules.contains(module);

  String statusLabel(GoalStatus status) {
    final custom = statusLabels[status];
    return (custom == null || custom.trim().isEmpty) ? status.defaultLabel : custom;
  }

  AppSettings copyWith({
    String? appName,
    String? subtitle,
    ThemeMode? themeMode,
    AccentPalette? accent,
    DateTime? Function()? birthday,
    bool? remindersEnabled,
    String? Function()? journalReminder,
    int? deadlineReminderDays,
    Map<GoalStatus, String>? statusLabels,
    List<DashboardWidgetType>? dashboardWidgets,
    String? currencyCode,
    String? datePattern,
    Set<AppModule>? disabledModules,
    int? monthlyReadingTarget,
    String? displayName,
  }) => AppSettings(
    appName: appName ?? this.appName,
    subtitle: subtitle ?? this.subtitle,
    themeMode: themeMode ?? this.themeMode,
    accent: accent ?? this.accent,
    birthday: birthday != null ? birthday() : this.birthday,
    remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    journalReminder: journalReminder != null ? journalReminder() : this.journalReminder,
    deadlineReminderDays: deadlineReminderDays ?? this.deadlineReminderDays,
    statusLabels: statusLabels ?? this.statusLabels,
    dashboardWidgets: dashboardWidgets ?? this.dashboardWidgets,
    currencyCode: currencyCode ?? this.currencyCode,
    datePattern: datePattern ?? this.datePattern,
    disabledModules: disabledModules ?? this.disabledModules,
    monthlyReadingTarget: monthlyReadingTarget ?? this.monthlyReadingTarget,
    displayName: displayName ?? this.displayName,
  );

  Map<String, Object?> toJson() => {
    'appName': appName,
    'subtitle': subtitle,
    'themeMode': themeMode.name,
    'accent': accent.name,
    'birthday': birthday?.toIso8601String(),
    'remindersEnabled': remindersEnabled,
    'journalReminder': journalReminder,
    'deadlineReminderDays': deadlineReminderDays,
    'statusLabels': statusLabels.map((k, v) => MapEntry(k.name, v)),
    'dashboardWidgets': dashboardWidgets.map((w) => w.name).toList(),
    'currencyCode': currencyCode,
    'datePattern': datePattern,
    'disabledModules': disabledModules.map((m) => m.name).toList(),
    'monthlyReadingTarget': monthlyReadingTarget,
    'displayName': displayName,
  };

  /// Tolerant parsing: unknown or missing keys fall back to defaults so old
  /// backups and future versions keep working.
  factory AppSettings.fromJson(Map<String, Object?> json) {
    const d = AppSettings();
    T? pick<T>(String key) => json[key] is T ? json[key] as T : null;
    final widgets = (pick<List>('dashboardWidgets') ?? [])
        .map((n) => DashboardWidgetType.values.where((w) => w.name == n))
        .expand((e) => e)
        .toList();
    return AppSettings(
      appName: pick<String>('appName') ?? d.appName,
      subtitle: pick<String>('subtitle') ?? d.subtitle,
      themeMode: ThemeMode.values.firstWhere((m) => m.name == json['themeMode'], orElse: () => d.themeMode),
      accent: AccentPalette.fromName(pick<String>('accent')),
      birthday: DateTime.tryParse(pick<String>('birthday') ?? ''),
      remindersEnabled: pick<bool>('remindersEnabled') ?? d.remindersEnabled,
      journalReminder: pick<String>('journalReminder'),
      deadlineReminderDays: pick<int>('deadlineReminderDays') ?? d.deadlineReminderDays,
      statusLabels: {
        for (final e in (pick<Map>('statusLabels') ?? {}).entries)
          if (GoalStatus.values.any((s) => s.name == e.key)) GoalStatus.fromName(e.key as String): e.value as String,
      },
      dashboardWidgets: json.containsKey('dashboardWidgets') ? widgets : d.dashboardWidgets,
      currencyCode: pick<String>('currencyCode') ?? d.currencyCode,
      datePattern: pick<String>('datePattern') ?? d.datePattern,
      disabledModules: (pick<List>('disabledModules') ?? [])
          .map((n) => AppModule.values.where((m) => m.name == n))
          .expand((e) => e)
          .toSet(),
      monthlyReadingTarget: pick<int>('monthlyReadingTarget') ?? d.monthlyReadingTarget,
      displayName: pick<String>('displayName') ?? d.displayName,
    );
  }

  @override
  List<Object?> get props => [
    appName,
    subtitle,
    themeMode,
    accent,
    birthday,
    remindersEnabled,
    journalReminder,
    deadlineReminderDays,
    statusLabels,
    dashboardWidgets,
    currencyCode,
    datePattern,
    disabledModules,
    monthlyReadingTarget,
    displayName,
  ];
}
