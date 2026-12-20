import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../features/settings/models/app_settings.dart';
import '../../features/settings/repository/settings_repository.dart';
import '../database/app_database.dart';
import '../database/data_change_bus.dart';
import '../database/db_tables.dart';
import '../services/image_storage_service.dart';
import '../utilities/id_generator.dart';
import 'cloud_store.dart';

enum SyncStatus { off, connecting, syncing, synced, error }

/// Keeps the local SQLite database, settings and photos in step with a
/// [CloudStore], so the same journal opens on a phone and a tablet.
///
/// It is a row-level, three-way sync: a `sync_base` table remembers the last
/// state both sides agreed on, so a row changed on this device is pushed, a row
/// changed elsewhere is pulled, and a row deleted on either side is deleted on
/// the other. When both changed the same row, this device's edit wins.
/// The local database stays the app's source of truth, so repositories and
/// cubits do not know sync exists: they just see [DataChangeBus] events.
class SyncEngine {
  SyncEngine({required this._database, required this._settings, required this._images, this._store});

  static const photosCollection = 'photos';
  static const _settingsKey = '_settings';
  static const _photosKey = '_photos';
  static const _chunkSize = 180000;

  final AppDatabase _database;
  final SettingsRepository _settings;
  final ImageStorageService _images;
  CloudStore? _store;

  final status = ValueNotifier(SyncStatus.off);

  /// A short, readable reason for the last failure (shown in Settings).
  String? lastError;

  static String describeError(Object e) {
    final text = e.toString();
    if (text.contains('PGRST205') || text.contains('Could not find the table') || text.contains('does not exist')) {
      return 'The "docs" table is missing in Supabase (step 2 of the setup guide).';
    }
    if (text.contains('row-level security') || text.contains('42501')) {
      return 'Supabase refused the save: check the table policy from step 2 of the setup guide.';
    }
    if (text.contains('Invalid API key') || text.contains('401')) return 'Supabase did not accept the app key.';
    return text.length > 160 ? '${text.substring(0, 160)}…' : text;
  }

  final Map<String, Map<int, Map<String, Object?>>> _photoChunks = {};
  StreamSubscription<Set<DataScope>>? _busSub;
  Timer? _debounce;
  Future<void> _queue = Future.value();
  bool _started = false;

  Database get _db => _database.db;
  DataChangeBus get _bus => _database.bus;
  bool get enabled => _store != null;
  CloudStore? get store => _store;

  /// Prepares sync and connects (if [connect] is given and finds a store).
  /// Safe to call once; without a store the app simply stays local.
  Future<void> start({Future<CloudStore?> Function()? connect}) async {
    if (_started) return;
    _started = true;
    await _db.execute(
      'CREATE TABLE IF NOT EXISTS sync_base (tbl TEXT NOT NULL, id TEXT NOT NULL, h TEXT NOT NULL, PRIMARY KEY (tbl, id))',
    );
    var store = _store;
    _store = null;
    if (store == null && connect != null) {
      status.value = SyncStatus.connecting;
      store = await connect();
    }
    if (store == null) {
      status.value = SyncStatus.off;
      return;
    }
    await attach(store);
  }

  /// Starts syncing with [store] (for example right after signing in).
  Future<void> attach(CloudStore store) async {
    if (!_started) {
      _store = store;
      return start();
    }
    if (_store != null) return;
    _store = store;
    status.value = SyncStatus.syncing;
    await _serial(_initialSync);
    _busSub ??= _bus.stream.listen((_) => _schedulePush());
    for (final table in DbTables.all) {
      store.watch(table, (changes) => _serial(() => _applyRemoteRows(table, changes)));
    }
    store.watch(photosCollection, (changes) => _serial(() => _applyRemotePhotos(changes)));
  }

  /// Stops syncing (signing out). Entries stay on this device; the next
  /// sign-in merges them into that account.
  Future<void> detach() async {
    if (_store == null) return;
    _store = null;
    await _queue;
    await _db.delete('sync_base');
    _photoChunks.clear();
    status.value = SyncStatus.off;
  }

  Future<void> dispose() async {
    _debounce?.cancel();
    await _busSub?.cancel();
  }

  /// Pushes local changes now (used by tests and before the page closes).
  Future<void> flush() => _serial(_pushLocalChanges);

  void _schedulePush() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () => _serial(_pushLocalChanges));
  }

  Future<void> _serial(Future<void> Function() task) {
    final next = _queue.then((_) async {
      try {
        await task();
        if (_store != null) {
          lastError = null;
          status.value = SyncStatus.synced;
        }
      } catch (e) {
        debugPrint('sync: $e');
        lastError = describeError(e);
        status.value = SyncStatus.error;
      }
    });
    _queue = next;
    return next;
  }

  // ---------------------------------------------------------------- helpers

  static String hashOf(String value) => '${value.length}:${stableHash(value)}';

  Future<Map<String, String>> _base(String table) async {
    final rows = await _db.query('sync_base', where: 'tbl = ?', whereArgs: [table]);
    return {for (final r in rows) r['id']! as String: r['h']! as String};
  }

  Future<void> _setBase(String table, String id, String? hash) async {
    if (hash == null) {
      await _db.delete('sync_base', where: 'tbl = ? AND id = ?', whereArgs: [table, id]);
    } else {
      await _db.insert('sync_base', {'tbl': table, 'id': id, 'h': hash}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<Map<String, String>> _localRows(String table) async {
    final rows = await _db.query(table);
    return {for (final r in rows) r['id']! as String: jsonEncode(r)};
  }

  /// Insert or update without REPLACE (which would cascade-delete children).
  Future<void> _upsert(String table, String rowJson) async {
    final row = (jsonDecode(rowJson) as Map).cast<String, Object?>();
    final id = row['id'];
    try {
      final updated = await _db.update(table, row, where: 'id = ?', whereArgs: [id]);
      if (updated == 0) await _db.insert(table, row);
    } catch (e) {
      debugPrint('sync: skipped $table/$id: $e');
    }
  }

  Future<void> _deleteLocal(String table, String id) => _db.delete(table, where: 'id = ?', whereArgs: [id]);

  Map<String, Object?> _doc(String id, String rowJson) => {'k': id, 'row': rowJson};

  // ------------------------------------------------------------ first sync

  Future<void> _initialSync() async {
    final store = _store!;
    status.value = SyncStatus.syncing;
    // Sync state belongs to one destination (service + account). When it
    // changes, start fresh: the first sync then merges both sides.
    final marker = (await _base('_store'))['identity'];
    if (marker != store.identity) {
      await _db.delete('sync_base');
      await _setBase('_store', 'identity', store.identity);
    }
    final remote = <String, Map<String, String>>{};
    for (final table in DbTables.all) {
      remote[table] = {
        for (final d in await store.list(table))
          if (d.data['row'] is String) d.id: d.data['row']! as String,
      };
    }
    final remoteEmpty = remote.values.every((m) => m.isEmpty);
    var changedLocally = false;

    // Parents first for inserts/updates, children first for deletes.
    final deletes = <MapEntry<String, String>>[];
    for (final table in DbTables.all) {
      final base = await _base(table);
      final local = await _localRows(table);
      final rem = remote[table]!;
      final firstSync = base.isEmpty;
      final ids = {...base.keys, ...local.keys, ...rem.keys};
      for (final id in ids) {
        final l = local[id], r = rem[id], b = base[id];
        final lh = l == null ? null : hashOf(l);
        final rh = r == null ? null : hashOf(r);
        if (firstSync) {
          if (r != null) {
            if (lh != rh) {
              await _upsert(table, r);
              changedLocally = true;
            }
            await _setBase(table, id, rh);
          } else if (l != null) {
            // Built-in starter categories only travel when the cloud is empty,
            // so a second device does not bring back ones you removed.
            if (!remoteEmpty && id.startsWith('seed-')) {
              deletes.add(MapEntry(table, id));
            } else {
              await store.put(table, id, _doc(id, l));
              await _setBase(table, id, lh);
            }
          }
          continue;
        }
        if (lh != b) {
          // Changed here since the last sync: this device wins.
          if (l == null) {
            await store.remove(table, id);
          } else {
            await store.put(table, id, _doc(id, l));
          }
          await _setBase(table, id, lh);
        } else if (rh != b) {
          if (r == null) {
            deletes.add(MapEntry(table, id));
          } else {
            await _upsert(table, r);
            changedLocally = true;
          }
          await _setBase(table, id, rh);
        }
      }
    }
    for (final entry in deletes.reversed) {
      await _deleteLocal(entry.key, entry.value);
      await _setBase(entry.key, entry.value, null);
      changedLocally = true;
    }

    changedLocally = await _syncSettingsInitial(store) || changedLocally;
    changedLocally = await _syncPhotosInitial(store) || changedLocally;
    if (changedLocally) _bus.notifyAll();
  }

  Future<bool> _syncSettingsInitial(CloudStore store) async {
    final meta = await store.getMeta();
    final remote = meta?['settings'] as String?;
    final local = jsonEncode(_settings.load().toJson());
    final base = (await _base(_settingsKey))['app'];
    final localChanged = base != null && hashOf(local) != base;
    if (remote != null && !localChanged && hashOf(remote) != hashOf(local)) {
      await _setBase(_settingsKey, 'app', hashOf(remote));
      await _settings.save(AppSettings.fromJson((jsonDecode(remote) as Map).cast<String, Object?>()));
      return true;
    }
    if (remote == null || localChanged) {
      await store.setMeta({'settings': local, 'updatedAt': DateTime.now().toIso8601String()});
    }
    await _setBase(_settingsKey, 'app', hashOf(local));
    return false;
  }

  Future<bool> _syncPhotosInitial(CloudStore store) async {
    final docs = await store.list(photosCollection);
    final complete = _assemble(docs.map((d) => CloudChange(id: d.id, removed: false, data: d.data)));
    final remoteNames = {
      for (final d in docs)
        if (d.data['name'] is String) d.data['name']! as String,
    };
    final local = (await _images.listAll()).toSet();
    final base = await _base(_photosKey);
    var changed = false;
    for (final entry in complete.entries) {
      if (!local.contains(entry.key) && !(base.containsKey(entry.key))) {
        await _images.writeBytes(entry.key, entry.value);
        await _setBase(_photosKey, entry.key, _chunkCount(entry.value.length).toString());
        changed = true;
      } else if (local.contains(entry.key)) {
        await _setBase(_photosKey, entry.key, _chunkCount(entry.value.length).toString());
      }
    }
    for (final name in local) {
      if (remoteNames.contains(name)) continue;
      if (base.containsKey(name)) {
        await _images.delete(name); // removed on another device
        await _setBase(_photosKey, name, null);
        changed = true;
      } else {
        await _pushPhoto(store, name);
      }
    }
    for (final name in base.keys) {
      if (!local.contains(name) && remoteNames.contains(name)) {
        await _removePhoto(store, name, int.tryParse(base[name]!) ?? 1); // removed here
      }
    }
    return changed;
  }

  // ------------------------------------------------------- ongoing pushes

  Future<void> _pushLocalChanges() async {
    final store = _store;
    if (store == null) return;
    for (final table in DbTables.all) {
      final base = await _base(table);
      final local = await _localRows(table);
      for (final entry in local.entries) {
        final h = hashOf(entry.value);
        if (base[entry.key] != h) {
          await store.put(table, entry.key, _doc(entry.key, entry.value));
          await _setBase(table, entry.key, h);
        }
      }
      for (final id in base.keys) {
        if (!local.containsKey(id)) {
          await store.remove(table, id);
          await _setBase(table, id, null);
        }
      }
    }
    final settings = jsonEncode(_settings.load().toJson());
    final settingsBase = (await _base(_settingsKey))['app'];
    if (settingsBase != hashOf(settings)) {
      await store.setMeta({'settings': settings, 'updatedAt': DateTime.now().toIso8601String()});
      await _setBase(_settingsKey, 'app', hashOf(settings));
    }
    final photoBase = await _base(_photosKey);
    final photos = (await _images.listAll()).toSet();
    for (final name in photos.difference(photoBase.keys.toSet())) {
      await _pushPhoto(store, name);
    }
    for (final name in photoBase.keys.toSet().difference(photos)) {
      await _removePhoto(store, name, int.tryParse(photoBase[name]!) ?? 1);
    }
  }

  int _chunkCount(int byteLength) => ((4 * ((byteLength + 2) ~/ 3)) / _chunkSize).ceil().clamp(1, 1 << 20);

  Future<void> _pushPhoto(CloudStore store, String name) async {
    final bytes = await _images.readBytes(name);
    if (bytes == null) return;
    final b64 = base64Encode(bytes);
    final n = (b64.length / _chunkSize).ceil().clamp(1, 1 << 20);
    for (var i = 0; i < n; i++) {
      final id = '$name~$i';
      final end = (i + 1) * _chunkSize;
      await store.put(photosCollection, id, {
        'k': id,
        'name': name,
        'i': i,
        'n': n,
        'b64': b64.substring(i * _chunkSize, end > b64.length ? b64.length : end),
      });
    }
    await _setBase(_photosKey, name, n.toString());
  }

  Future<void> _removePhoto(CloudStore store, String name, int chunks) async {
    for (var i = 0; i < chunks; i++) {
      await store.remove(photosCollection, '$name~$i');
    }
    await _setBase(_photosKey, name, null);
  }

  /// Joins chunk documents into whole photos (only complete ones).
  Map<String, Uint8List> _assemble(Iterable<CloudChange> docs) {
    for (final d in docs) {
      final data = d.data;
      if (data == null || data['name'] is! String) continue;
      final name = data['name']! as String;
      _photoChunks.putIfAbsent(name, () => {})[(data['i'] as num).toInt()] = data;
    }
    final out = <String, Uint8List>{};
    for (final entry in _photoChunks.entries.toList()) {
      final parts = entry.value;
      final n = (parts.values.first['n'] as num).toInt();
      if (parts.length < n) continue;
      try {
        final b64 = [for (var i = 0; i < n; i++) parts[i]!['b64']! as String].join();
        out[entry.key] = base64Decode(b64);
      } catch (_) {
        continue;
      }
      _photoChunks.remove(entry.key);
    }
    return out;
  }

  // ---------------------------------------------- changes from elsewhere

  Future<void> _applyRemoteRows(String table, List<CloudChange> changes) async {
    if (_store == null) return;
    final base = await _base(table);
    final local = await _localRows(table);
    var changed = false;
    for (final c in changes) {
      final b = base[c.id];
      final l = local[c.id];
      final localUnchanged = (l == null ? null : hashOf(l)) == b;
      if (c.removed) {
        if (b != null && localUnchanged && l != null) {
          await _deleteLocal(table, c.id);
          changed = true;
        }
        if (localUnchanged) await _setBase(table, c.id, null);
        continue;
      }
      final r = c.data?['row'];
      if (r is! String) continue;
      final rh = hashOf(r);
      if (rh == b) continue; // our own write coming back
      if (!localUnchanged && b != null) continue; // edited here too: ours is on its way
      await _upsert(table, r);
      await _setBase(table, c.id, rh);
      changed = true;
    }
    if (changed) _bus.notifyAll();
  }

  Future<void> _applyRemotePhotos(List<CloudChange> changes) async {
    if (_store == null) return;
    final base = await _base(_photosKey);
    final local = (await _images.listAll()).toSet();
    var changed = false;
    for (final c in changes.where((c) => c.removed)) {
      final name = c.id.contains('~') ? c.id.substring(0, c.id.lastIndexOf('~')) : c.id;
      if (local.contains(name) && base.containsKey(name)) {
        await _images.delete(name);
        await _setBase(_photosKey, name, null);
        local.remove(name);
        changed = true;
      }
    }
    final complete = _assemble(changes.where((c) => !c.removed));
    for (final entry in complete.entries) {
      if (local.contains(entry.key)) continue;
      await _images.writeBytes(entry.key, entry.value);
      await _setBase(_photosKey, entry.key, _chunkCount(entry.value.length).toString());
      changed = true;
    }
    if (changed) _bus.notifyAll();
  }
}
