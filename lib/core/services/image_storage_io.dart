import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../utilities/id_generator.dart';
import 'image_storage_service.dart';

Future<ImageStorageService> createImageStorage() async {
  final service = LocalImageStorageService();
  await service.init();
  return service;
}

/// Phone and desktop storage: photos are files in the app support folder.
class LocalImageStorageService implements ImageStorageService {
  LocalImageStorageService({ImagePicker? picker, Directory? directory})
    : _picker = picker ?? ImagePicker(),
      _dir = directory;

  final ImagePicker _picker;
  Directory? _dir;

  Future<void> init() async {
    _dir ??= Directory(p.join((await getApplicationSupportDirectory()).path, 'photos'));
    if (!await _dir!.exists()) await _dir!.create(recursive: true);
  }

  Directory get _folder {
    final dir = _dir;
    if (dir == null) throw StateError('LocalImageStorageService.init() was not called');
    return dir;
  }

  Future<String> _store(XFile file) async {
    final ext = p.extension(file.path).isEmpty ? '.jpg' : p.extension(file.path);
    final name = '${IdGenerator.next()}$ext';
    await File(file.path).copy(p.join(_folder.path, name));
    return name;
  }

  @override
  Future<String?> pick(PhotoSource source) async {
    final file = await _picker.pickImage(
      source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2000,
      imageQuality: 85,
    );
    return file == null ? null : _store(file);
  }

  @override
  Future<List<String>> pickMultiple() async {
    final files = await _picker.pickMultiImage(maxWidth: 2000, imageQuality: 85);
    return [for (final f in files) await _store(f)];
  }

  File resolve(String name) => File(p.join(_folder.path, p.basename(name)));

  @override
  ImageProvider image(String name) => FileImage(resolve(name));

  @override
  Future<void> delete(String name) async {
    final file = resolve(name);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<Uint8List?> readBytes(String name) async {
    final file = resolve(name);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> writeBytes(String name, List<int> bytes) async {
    await resolve(name).writeAsBytes(bytes, flush: true);
  }

  @override
  Future<List<String>> listAll() async => _folder.listSync().whereType<File>().map((f) => p.basename(f.path)).toList();
}
