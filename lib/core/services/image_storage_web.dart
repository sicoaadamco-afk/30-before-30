import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../utilities/id_generator.dart';
import 'image_storage_service.dart';

Future<ImageStorageService> createImageStorage() async {
  final service = WebImageStorageService();
  await service.init();
  return service;
}

/// Browser storage: photos live in a small separate SQLite database (kept in
/// IndexedDB) and are cached in memory so widgets can show them synchronously.
class WebImageStorageService implements ImageStorageService {
  WebImageStorageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  final Map<String, Uint8List> _cache = {};
  late Database _db;

  static const _table = 'photos';

  Future<void> init() async {
    try {
      await _open('thirty_before_thirty_photos.db');
    } catch (_) {
      await _open(inMemoryDatabasePath); // storage blocked: keep photos for this visit
    }
  }

  Future<void> _open(String path) async {
    _db = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => db.execute('CREATE TABLE $_table (name TEXT PRIMARY KEY, bytes BLOB NOT NULL)'),
      ),
    );
    for (final row in await _db.query(_table)) {
      _cache[row['name']! as String] = row['bytes']! as Uint8List;
    }
  }

  Future<String> _store(XFile file) async {
    final ext = p.extension(file.name).isEmpty ? '.jpg' : p.extension(file.name);
    final name = '${IdGenerator.next()}$ext';
    await writeBytes(name, await file.readAsBytes());
    return name;
  }

  @override
  Future<String?> pick(PhotoSource source) async {
    final file = await _picker.pickImage(
      source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    return file == null ? null : _store(file);
  }

  @override
  Future<List<String>> pickMultiple() async {
    final files = await _picker.pickMultiImage(maxWidth: 1600, imageQuality: 80);
    return [for (final f in files) await _store(f)];
  }

  @override
  ImageProvider image(String name) {
    final bytes = _cache[p.basename(name)];
    // Empty bytes fail to decode, which shows the widget's 'missing photo' placeholder.
    return MemoryImage(bytes ?? _missing);
  }

  static final _missing = Uint8List(0);

  @override
  Future<void> delete(String name) async {
    _cache.remove(name);
    await _db.delete(_table, where: 'name = ?', whereArgs: [name]);
  }

  @override
  Future<Uint8List?> readBytes(String name) async => _cache[p.basename(name)];

  @override
  Future<void> writeBytes(String name, List<int> bytes) async {
    final data = Uint8List.fromList(bytes);
    _cache[name] = data;
    await _db.insert(_table, {'name': name, 'bytes': data}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<String>> listAll() async => _cache.keys.toList();
}
