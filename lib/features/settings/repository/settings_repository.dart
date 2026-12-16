import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/data_change_bus.dart';
import '../models/app_settings.dart';

abstract class SettingsRepository {
  AppSettings load();
  Future<void> save(AppSettings settings);
}

/// Stores [AppSettings] as a single versioned JSON value.
class PrefsSettingsRepository implements SettingsRepository {
  PrefsSettingsRepository(this._prefs, this._bus);

  static const key = 'app_settings_v1';
  final SharedPreferences _prefs;
  final DataChangeBus _bus;

  @override
  AppSettings load() {
    final raw = _prefs.getString(key);
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
    } catch (_) {
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    await _prefs.setString(key, jsonEncode(settings.toJson()));
    _bus.notify({DataScope.settings});
  }
}
