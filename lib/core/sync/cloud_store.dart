import 'dart:typed_data';

import 'cloud_store_io.dart' if (dart.library.js_interop) 'cloud_store_web.dart' as platform;

/// One stored document.
class CloudDoc {
  const CloudDoc(this.id, this.data);
  final String id;
  final Map<String, Object?> data;
}

/// A change made to a collection elsewhere (another device).
class CloudChange {
  const CloudChange({required this.id, required this.removed, this.data});
  final String id;
  final bool removed;
  final Map<String, Object?>? data;
}

/// A remote document store the app can sync to. On the web build hosted as a
/// Claude artifact this is the viewer's private artifact database; elsewhere
/// there is none and the app stays fully local.
abstract class CloudStore {
  /// Identifies where data goes (which service, which account). When it
  /// changes on a device, the sync starts fresh and merges.
  String get identity;

  Future<List<CloudDoc>> list(String collection);
  Future<void> put(String collection, String id, Map<String, Object?> data);
  Future<void> remove(String collection, String id);
  Future<Map<String, Object?>?> getMeta();
  Future<void> setMeta(Map<String, Object?> data);
  void watch(String collection, void Function(List<CloudChange> changes) onChange);

  /// Offers a file to the viewer. Returns false if not possible or declined.
  Future<bool> download(Uint8List bytes, String fileName, String mimeType);
  bool get canDownload;
}

/// Connects to the host's store, or resolves null when there is none.
Future<CloudStore?> connectCloudStore() => platform.connectCloudStore();
