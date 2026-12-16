import 'dart:typed_data';

import 'package:flutter/painting.dart';

import 'package:thirty_before_thirty/core/services/file_gateway.dart';
import 'package:thirty_before_thirty/core/services/image_storage_service.dart';

/// In-memory photo storage for tests.
class FakeImageStorage implements ImageStorageService {
  final Map<String, List<int>> files = {};

  @override
  Future<void> delete(String name) async => files.remove(name);
  @override
  Future<List<String>> listAll() async => files.keys.toList();
  @override
  Future<String?> pick(PhotoSource source) async => null;
  @override
  Future<List<String>> pickMultiple() async => const [];
  @override
  Future<Uint8List?> readBytes(String name) async => files[name] == null ? null : Uint8List.fromList(files[name]!);
  @override
  ImageProvider image(String name) => MemoryImage(Uint8List.fromList(files[name] ?? const []));
  @override
  Future<void> writeBytes(String name, List<int> bytes) async => files[name] = bytes;
}

class FakeFileGateway implements FileGateway {
  Uint8List? lastShared;
  String? lastName;
  Uint8List? toPick;

  @override
  Future<Uint8List?> pick({List<String> extensions = const []}) async => toPick;
  @override
  Future<bool> saveAs(Uint8List bytes, String fileName, {String mimeType = ''}) async {
    lastShared = bytes;
    lastName = fileName;
    return true;
  }

  @override
  Future<bool> share(Uint8List bytes, String fileName, {String mimeType = ''}) async {
    lastShared = bytes;
    lastName = fileName;
    return true;
  }
}
