import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'cloud_store.dart';

/// Saves a signed-in person's journal in one Supabase table:
///
///   docs(user_id, collection, id, data jsonb, updated_at)
///
/// Row level security limits every person to their own rows (see
/// docs/SUPABASE.md), so friends sharing the same website never see each
/// other's entries.
class SupabaseCloudStore implements CloudStore {
  SupabaseCloudStore(this._client, this._userId);

  static const table = 'docs';

  /// Every collection is stored as `t30/<name>`, so other apps that share
  /// the same Supabase project and table never mix with this one.
  static const prefix = 't30/';
  static const _metaCollection = '_meta';
  static const _pageSize = 500;

  final SupabaseClient _client;
  final String _userId;

  @override
  String get identity => 'supabase:$prefix$_userId';

  String _c(String collection) => '$prefix$collection';
  RealtimeChannel? _channel;
  final Map<String, List<void Function(List<CloudChange>)>> _watchers = {};

  @override
  Future<List<CloudDoc>> list(String collection) async {
    final out = <CloudDoc>[];
    for (var from = 0; ; from += _pageSize) {
      final rows = await _client
          .from(table)
          .select('id, data')
          .eq('user_id', _userId)
          .eq('collection', _c(collection))
          .order('id')
          .range(from, from + _pageSize - 1);
      for (final r in rows) {
        out.add(CloudDoc(r['id'] as String, (r['data'] as Map).cast<String, Object?>()));
      }
      if (rows.length < _pageSize) break;
    }
    return out;
  }

  @override
  Future<void> put(String collection, String id, Map<String, Object?> data) => _client.from(table).upsert({
    'user_id': _userId,
    'collection': _c(collection),
    'id': id,
    'data': data,
    'updated_at': DateTime.now().toUtc().toIso8601String(),
  }, onConflict: 'user_id,collection,id');

  @override
  Future<void> remove(String collection, String id) =>
      _client.from(table).delete().eq('user_id', _userId).eq('collection', _c(collection)).eq('id', id);

  @override
  Future<Map<String, Object?>?> getMeta() async {
    final row = await _client
        .from(table)
        .select('data')
        .eq('user_id', _userId)
        .eq('collection', _c(_metaCollection))
        .eq('id', 'meta')
        .maybeSingle();
    return (row?['data'] as Map?)?.cast<String, Object?>();
  }

  @override
  Future<void> setMeta(Map<String, Object?> data) => put(_metaCollection, 'meta', data);

  @override
  void watch(String collection, void Function(List<CloudChange> changes) onChange) {
    _watchers.putIfAbsent(collection, () => []).add(onChange);
    _channel ??= _client
        .channel('docs-$_userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: _userId),
          callback: _onChange,
        )
        .subscribe();
  }

  void _onChange(PostgresChangePayload payload) {
    final removed = payload.eventType == PostgresChangeEvent.delete;
    final record = removed ? payload.oldRecord : payload.newRecord;
    // Delete events are not filtered by the server, so check the owner here.
    if (record['user_id'] != null && record['user_id'] != _userId) return;
    final stored = record['collection'] as String?;
    final id = record['id'] as String?;
    if (stored == null || id == null || !stored.startsWith(prefix)) return;
    final collection = stored.substring(prefix.length);
    final change = CloudChange(
      id: id,
      removed: removed,
      data: removed ? null : (record['data'] as Map?)?.cast<String, Object?>(),
    );
    for (final w in _watchers[collection] ?? const <void Function(List<CloudChange>)>[]) {
      w([change]);
    }
  }

  Future<void> close() async {
    final channel = _channel;
    _channel = null;
    _watchers.clear();
    if (channel != null) await _client.removeChannel(channel);
  }

  @override
  bool get canDownload => false;

  @override
  Future<bool> download(Uint8List bytes, String fileName, String mimeType) async => false;
}
