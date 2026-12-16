import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../features/settings/models/app_settings.dart';
import '../../features/settings/repository/settings_repository.dart';
import '../database/app_database.dart';
import '../database/db_tables.dart';
import '../utilities/result.dart';
import 'image_storage_service.dart';

/// Exports and restores *everything* (database rows, settings, photos) as a
/// single JSON document. The format is versioned so future app versions can
/// still read old backups.
class BackupService {
  BackupService(this._database, this._settings, this._images);

  static const formatVersion = 1;
  static const appId = 'thirty_before_thirty';

  final AppDatabase _database;
  final SettingsRepository _settings;
  final ImageStorageService _images;

  Database get _db => _database.db;

  Future<Map<String, Object?>> createBackup({bool includePhotos = true}) async {
    final tables = <String, Object?>{};
    final photoNames = <String>{};
    for (final table in DbTables.all) {
      final rows = await _db.query(table);
      tables[table] = rows;
      for (final row in rows) {
        for (final column in ['cover_photo', 'photos']) {
          final value = row[column];
          if (value is! String || value.isEmpty) continue;
          if (column == 'photos') {
            photoNames.addAll((jsonDecode(value) as List).cast<String>());
          } else {
            photoNames.add(value);
          }
        }
      }
    }
    final photos = <String, String>{};
    if (includePhotos) {
      for (final name in photoNames) {
        final bytes = await _images.readBytes(name);
        if (bytes != null) photos[name] = base64Encode(bytes);
      }
    }
    return {
      'app': appId,
      'formatVersion': formatVersion,
      'schemaVersion': AppDatabase.schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': _settings.load().toJson(),
      'tables': tables,
      'photos': photos,
    };
  }

  Future<String> createBackupJson({bool includePhotos = true}) async =>
      jsonEncode(await createBackup(includePhotos: includePhotos));

  /// Validates and restores [json]. Existing data is replaced atomically:
  /// if anything fails, the database is left untouched.
  Future<BackupSummary> restore(String json) async {
    final Map<String, Object?> data;
    try {
      data = (jsonDecode(json) as Map).cast<String, Object?>();
    } catch (_) {
      throw const AppException('This file is not a valid backup.');
    }
    if (data['app'] != appId) throw const AppException('This backup was not created by 30 Before 30.');
    final version = data['formatVersion'];
    if (version is! int || version > formatVersion) {
      throw const AppException('This backup was made by a newer version of the app. Please update first.');
    }
    final tables = (data['tables'] as Map?)?.cast<String, Object?>() ?? const {};

    var rowCount = 0;
    await _db.transaction((txn) async {
      for (final table in DbTables.all.reversed) {
        await txn.delete(table);
      }
      for (final table in DbTables.all) {
        final columns = (await txn.rawQuery('PRAGMA table_info($table)')).map((c) => c['name'] as String).toSet();
        final rows = (tables[table] as List?) ?? const [];
        for (final raw in rows) {
          final row = (raw as Map).cast<String, Object?>()..removeWhere((key, _) => !columns.contains(key));
          await txn.insert(table, row, conflictAlgorithm: ConflictAlgorithm.replace);
          rowCount++;
        }
      }
    });

    final photos = (data['photos'] as Map?)?.cast<String, Object?>() ?? const {};
    for (final entry in photos.entries) {
      await _images.writeBytes(entry.key, base64Decode(entry.value as String));
    }

    final settings = data['settings'];
    if (settings is Map) {
      await _settings.save(AppSettings.fromJson(settings.cast<String, Object?>()));
    }
    _database.bus.notifyAll();
    return BackupSummary(rows: rowCount, photos: photos.length);
  }
}

class BackupSummary {
  const BackupSummary({required this.rows, required this.photos});
  final int rows;
  final int photos;
}
