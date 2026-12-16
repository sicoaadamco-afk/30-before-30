import 'dart:typed_data';

import 'package:flutter/painting.dart';

import 'image_storage_io.dart' if (dart.library.js_interop) 'image_storage_web.dart' as platform;

enum PhotoSource { camera, gallery }

/// Copies picked photos into the app's private storage so they stay available
/// offline and survive the original being deleted from the gallery.
/// Records store only the photo *name*; the storage location is resolved at runtime.
/// Phones and desktop keep photos as files; the web build keeps them in IndexedDB.
abstract class ImageStorageService {
  Future<String?> pick(PhotoSource source);
  Future<List<String>> pickMultiple();

  /// An image provider for a stored photo (synchronous, for widgets).
  ImageProvider image(String name);
  Future<void> delete(String name);
  Future<Uint8List?> readBytes(String name);
  Future<void> writeBytes(String name, List<int> bytes);
  Future<List<String>> listAll();
}

/// Creates and initialises the right storage for the current platform.
Future<ImageStorageService> createPlatformImageStorage() => platform.createImageStorage();
