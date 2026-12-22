import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Offline outbox (docs/DEVELOPMENT.md §8): every change made without a connection, replayed in
/// order through `POST /sync/push`. [mutationId] makes a replay harmless (the server remembers it).
@DataClassName('OutboxEntry')
class OutboxEntries extends Table {
  TextColumn get mutationId => text()();
  TextColumn get entity => text()();
  TextColumn get op => text()();
  TextColumn get recordId => text()();
  IntColumn get baseRevision => integer().nullable()();

  /// JSON: the fields being written (REST shape).
  TextColumn get data => text().withDefault(const Constant('{}'))();

  /// JSON: the values the edit started from, for field-level merge on the server.
  TextColumn get base => text().nullable()();
  DateTimeColumn get clientUpdatedAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {mutationId};
}

/// Local copy of the server's records (REST JSON) from the change feed: shown when offline.
@DataClassName('CachedRecord')
class CachedRecords extends Table {
  TextColumn get entity => text()();
  TextColumn get id => text()();
  TextColumn get json => text()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {entity, id};
}

/// Mutations the server did not apply (conflict / rejected): kept until the user decides,
/// so nothing is ever lost silently.
@DataClassName('SyncConflict')
class SyncConflicts extends Table {
  TextColumn get mutationId => text()();
  TextColumn get entity => text()();
  TextColumn get op => text()();
  TextColumn get recordId => text()();

  /// conflict | rejected
  TextColumn get status => text()();
  TextColumn get reason => text().nullable()();
  TextColumn get message => text().nullable()();

  /// JSON list of field names both sides changed.
  TextColumn get fields => text().withDefault(const Constant('[]'))();
  TextColumn get localData => text().withDefault(const Constant('{}'))();
  TextColumn get serverRecord => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {mutationId};
}

/// Small key/value store (change-feed cursor, last sync time).
class SyncState extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(tables: [OutboxEntries, CachedRecords, SyncConflicts, SyncState])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  factory AppDatabase.open() => AppDatabase(
    driftDatabase(
      name: 'nova',
      web: DriftWebOptions(sqlite3Wasm: Uri.parse('sqlite3.wasm'), driftWorker: Uri.parse('drift_worker.js')),
    ),
  );

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // v1 only had an unused request-level outbox skeleton: replace it.
        await customStatement('DROP TABLE IF EXISTS outbox_entries');
        await m.createTable(outboxEntries);
        await m.createTable(cachedRecords);
        await m.createTable(syncConflicts);
      }
    },
  );

  // ---- outbox
  Future<List<OutboxEntry>> pendingOutbox({int limit = 100}) =>
      (select(outboxEntries)
            ..orderBy([(t) => OrderingTerm(expression: t.createdAt), (t) => OrderingTerm(expression: t.mutationId)])
            ..limit(limit))
          .get();

  Future<void> enqueue(OutboxEntriesCompanion entry) => into(outboxEntries).insert(entry);

  Future<void> removeOutbox(Iterable<String> ids) => (delete(outboxEntries)..where((t) => t.mutationId.isIn(ids))).go();

  Stream<int> watchOutboxCount() => (selectOnly(
    outboxEntries,
  )..addColumns([outboxEntries.mutationId.count()])).map((r) => r.read(outboxEntries.mutationId.count()) ?? 0).watchSingle();

  // ---- cache
  Future<void> putRecords(String entity, Iterable<Map<String, Object?>> records, String Function(Map<String, Object?>) encode) =>
      batch((b) {
        for (final r in records) {
          b.insert(
            cachedRecords,
            CachedRecordsCompanion.insert(
              entity: entity,
              id: r['id']! as String,
              json: encode(r),
              revision: Value((r['revision'] as num?)?.toInt() ?? 0),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }
      });

  Future<void> removeRecords(String entity, Iterable<String> ids) =>
      (delete(cachedRecords)..where((t) => t.entity.equals(entity) & t.id.isIn(ids))).go();

  Future<List<CachedRecord>> records(String entity) => (select(cachedRecords)..where((t) => t.entity.equals(entity))).get();

  // ---- conflicts
  Future<void> addConflict(SyncConflictsCompanion conflict) => into(syncConflicts).insertOnConflictUpdate(conflict);

  Future<void> removeConflict(String mutationId) => (delete(syncConflicts)..where((t) => t.mutationId.equals(mutationId))).go();

  Stream<List<SyncConflict>> watchConflicts() => (select(syncConflicts)..orderBy([(t) => OrderingTerm(expression: t.createdAt)])).watch();

  // ---- key/value
  Future<String?> syncValue(String key) async => (await (select(syncState)..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setSyncValue(String key, String value) =>
      into(syncState).insertOnConflictUpdate(SyncStateCompanion.insert(key: key, value: value));

  /// Sign-out: nothing of the previous user may stay on the device.
  Future<void> clearAll() => transaction(() async {
    for (final table in allTables) {
      await delete(table).go();
    }
  });
}
