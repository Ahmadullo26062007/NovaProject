import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../network/api_client.dart';
import '../network/api_exception.dart';

/// Thrown by a repository write that could not reach the server and was put in the outbox
/// instead. Screens treat it as success ("saved, will sync").
class SavedOffline implements Exception {
  const SavedOffline(this.mutationId);

  final String mutationId;
}

/// Result of one sync run.
class SyncReport {
  const SyncReport({this.applied = 0, this.conflicts = 0, this.pulled = 0, this.offline = false});

  final int applied;
  final int conflicts;
  final int pulled;

  /// The server could not be reached: everything stays queued.
  final bool offline;

  bool get changedData => applied > 0 || pulled > 0;
}

/// Offline sync (docs/DEVELOPMENT.md §8): push the outbox in order, then pull the change feed.
class SyncEngine {
  SyncEngine(this._db, this._api);

  final AppDatabase _db;
  final ApiClient _api;
  static const _uuid = Uuid();
  static const cursorKey = 'feed_cursor';
  static const lastSyncKey = 'last_synced_at';
  static const batchSize = 100;

  Future<SyncReport>? _running;

  /// Records a change made while offline.
  Future<String> enqueue({
    required String entity,
    required String op,
    required String recordId,
    Map<String, Object?> data = const {},
    int? baseRevision,
    Map<String, Object?>? base,
  }) async {
    final id = _uuid.v7();
    final now = clock.now().toUtc();
    await _db.enqueue(
      OutboxEntriesCompanion.insert(
        mutationId: id,
        entity: entity,
        op: op,
        recordId: recordId,
        baseRevision: Value(baseRevision),
        data: Value(jsonEncode(data)),
        base: Value(base == null ? null : jsonEncode(base)),
        clientUpdatedAt: now,
        createdAt: now,
      ),
    );
    return id;
  }

  /// One run at a time; a second caller waits for the running one.
  Future<SyncReport> run() => _running ??= _run().whenComplete(() => _running = null);

  Future<SyncReport> _run() async {
    var applied = 0;
    var conflicts = 0;
    var pulled = 0;
    try {
      while (true) {
        final batch = await _db.pendingOutbox(limit: batchSize);
        if (batch.isEmpty) break;
        final (a, c, stop) = await _push(batch);
        applied += a;
        conflicts += c;
        if (stop) return SyncReport(applied: applied, conflicts: conflicts);
      }
      pulled = await _pull();
      await _db.setSyncValue(lastSyncKey, clock.now().toUtc().toIso8601String());
      return SyncReport(applied: applied, conflicts: conflicts, pulled: pulled);
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.network || e.kind == ApiErrorKind.server || e.kind == ApiErrorKind.rateLimited) {
        return SyncReport(applied: applied, conflicts: conflicts, pulled: pulled, offline: true);
      }
      rethrow;
    }
  }

  /// Returns (applied, conflicts, stop). A temporary server error stops the run so that
  /// later mutations never overtake an earlier one.
  Future<(int, int, bool)> _push(List<OutboxEntry> batch) async {
    final r = await _api.post(
      '/sync/push',
      body: {
        'mutations': [
          for (final e in batch)
            {
              'id': e.mutationId,
              'entity': e.entity,
              'op': e.op,
              'record_id': e.recordId,
              'base_revision': ?e.baseRevision,
              'data': jsonDecode(e.data),
              if (e.base != null) 'base': jsonDecode(e.base!),
              'client_updated_at': e.clientUpdatedAt.toUtc().toIso8601String(),
            },
        ],
      },
    );
    final byId = {for (final e in batch) e.mutationId: e};
    final results = ((r.map['results'] as List?) ?? const []).cast<Map<Object?, Object?>>();
    var applied = 0;
    var conflicts = 0;
    final done = <String>[];
    for (final raw in results) {
      final res = raw.cast<String, Object?>();
      final entry = byId[res['id']];
      if (entry == null) continue;
      switch (res['status']) {
        case 'applied' || 'duplicate':
          applied++;
          final record = res['record'];
          if (record is Map) {
            await _db.putRecords(entry.entity, [record.cast<String, Object?>()], jsonEncode);
          } else if (entry.op == 'delete') {
            await _db.removeRecords(entry.entity, [entry.recordId]);
          }
          done.add(entry.mutationId);
        case 'conflict' || 'rejected':
          conflicts++;
          final error = res['error'] is Map ? (res['error']! as Map).cast<String, Object?>() : const <String, Object?>{};
          await _db.addConflict(
            SyncConflictsCompanion.insert(
              mutationId: entry.mutationId,
              entity: entry.entity,
              op: entry.op,
              recordId: entry.recordId,
              status: res['status']! as String,
              reason: Value((res['reason'] ?? error['code']) as String?),
              message: Value(error['message'] as String?),
              fields: Value(jsonEncode(res['fields'] ?? (error['fields'] is Map ? (error['fields']! as Map).keys.toList() : const []))),
              localData: Value(entry.data),
              serverRecord: Value(res['server_record'] == null ? null : jsonEncode(res['server_record'])),
              createdAt: clock.now().toUtc(),
            ),
          );
          done.add(entry.mutationId);
        default: // 'error': keep it and everything after it for the next run
          await _db.removeOutbox(done);
          return (applied, conflicts, true);
      }
    }
    await _db.removeOutbox(done);
    return (applied, conflicts, false);
  }

  Future<int> _pull() async {
    var since = await _db.syncValue(cursorKey) ?? '0';
    var count = 0;
    while (true) {
      final data = (await _api.get('/sync/changes', query: {'since': since, 'limit': 500})).map;
      final changes = (data['changes'] as Map?)?.cast<String, Object?>() ?? const {};
      final deleted = (data['deleted'] as Map?)?.cast<String, Object?>() ?? const {};
      for (final MapEntry(:key, :value) in changes.entries) {
        final records = (value! as List).cast<Map<Object?, Object?>>().map((m) => m.cast<String, Object?>()).toList();
        await _db.putRecords(key, records, jsonEncode);
        count += records.length;
      }
      for (final MapEntry(:key, :value) in deleted.entries) {
        final ids = (value! as List).cast<String>();
        await _db.removeRecords(key, ids);
        count += ids.length;
      }
      since = data['next_since']! as String;
      await _db.setSyncValue(cursorKey, since);
      if (data['has_more'] != true) return count;
    }
  }

  /// Conflict resolution: keep the server's version (drop mine).
  Future<void> discard(SyncConflict conflict) => _db.removeConflict(conflict.mutationId);

  /// Conflict resolution: write my version over the server's current one.
  Future<void> keepMine(SyncConflict conflict) async {
    final server = conflict.serverRecord == null ? null : (jsonDecode(conflict.serverRecord!) as Map).cast<String, Object?>();
    await enqueue(
      entity: conflict.entity,
      op: conflict.op,
      recordId: conflict.recordId,
      data: (jsonDecode(conflict.localData) as Map).cast<String, Object?>(),
      // Based on the version the user has now seen: applies unless it changes yet again.
      baseRevision: (server?['revision'] as num?)?.toInt(),
      base: server,
    );
    await _db.removeConflict(conflict.mutationId);
  }
}

/// Runs [online]; when the server can't be reached and offline sync is available, records the
/// change with [queue] instead and throws [SavedOffline].
Future<T> onlineOrQueue<T>(SyncEngine? sync, Future<T> Function() online, Future<String> Function(SyncEngine sync) queue) async {
  try {
    return await online();
  } on ApiException catch (e) {
    if (e.kind != ApiErrorKind.network || sync == null) rethrow;
    throw SavedOffline(await queue(sync));
  }
}
