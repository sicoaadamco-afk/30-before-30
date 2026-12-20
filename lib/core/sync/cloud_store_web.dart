import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'cloud_store.dart';

@JS('t30')
external _Bridge? get _bridge;

extension type _Bridge(JSObject _) implements JSObject {
  external JSPromise<JSString?> init();
  external JSPromise<JSString> list(JSString name);
  external JSPromise<JSString> put(JSString name, JSString id, JSString json);
  external JSPromise<JSString> remove(JSString name, JSString id);
  external JSPromise<JSString?> getMeta();
  external JSPromise<JSString> setMeta(JSString json);
  external void watch(JSString name, JSFunction callback);
  external JSBoolean canDownload();
  external JSPromise<JSString> download(JSString fileName, JSString base64, JSString mime);
}

Future<CloudStore?> connectCloudStore() async {
  final bridge = _bridge;
  if (bridge == null) return null;
  try {
    final id = (await bridge.init().toDart)?.toDart;
    return id == null ? null : _WebCloudStore(bridge, id);
  } catch (_) {
    return null;
  }
}

class _WebCloudStore implements CloudStore {
  _WebCloudStore(this._b, this._viewer);
  final _Bridge _b;
  final String _viewer;

  @override
  String get identity => 'claude:$_viewer';

  @override
  Future<List<CloudDoc>> list(String collection) async {
    final raw = (await _b.list(collection.toJS).toDart).toDart;
    return [
      for (final item in (jsonDecode(raw) as List).cast<Map<String, Object?>>())
        CloudDoc(item['id']! as String, (item['data'] as Map).cast<String, Object?>()),
    ];
  }

  @override
  Future<void> put(String collection, String id, Map<String, Object?> data) =>
      _b.put(collection.toJS, id.toJS, jsonEncode(data).toJS).toDart;

  @override
  Future<void> remove(String collection, String id) => _b.remove(collection.toJS, id.toJS).toDart;

  @override
  Future<Map<String, Object?>?> getMeta() async {
    final raw = (await _b.getMeta().toDart)?.toDart;
    return raw == null ? null : (jsonDecode(raw) as Map).cast<String, Object?>();
  }

  @override
  Future<void> setMeta(Map<String, Object?> data) => _b.setMeta(jsonEncode(data).toJS).toDart;

  @override
  void watch(String collection, void Function(List<CloudChange> changes) onChange) {
    void handle(JSString raw) {
      final list = (jsonDecode(raw.toDart) as List).cast<Map<String, Object?>>();
      onChange([
        for (final c in list)
          CloudChange(
            id: c['id']! as String,
            removed: c['type'] == 'removed',
            data: (c['data'] as Map?)?.cast<String, Object?>(),
          ),
      ]);
    }

    _b.watch(collection.toJS, handle.toJS);
  }

  @override
  bool get canDownload => _b.canDownload().toDart;

  @override
  Future<bool> download(Uint8List bytes, String fileName, String mimeType) async {
    final result = await _b.download(fileName.toJS, base64Encode(bytes).toJS, mimeType.toJS).toDart;
    return result.toDart == 'ok';
  }
}
