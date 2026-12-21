import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Offline foundation (full sync arrives in stage 17).
///
/// Outbox: mutations made while offline, replayed in order with their original
/// Idempotency-Key so the server applies each exactly once.
class OutboxEntries extends Table {
  TextColumn get id => text()();
  TextColumn get method => text().withLength(min: 3, max: 6)();
  TextColumn get path => text()();
  TextColumn get body => text().nullable()();
  TextColumn get idempotencyKey => text()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Small key/value store for sync cursors (last seen revision per resource).
class SyncState extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(tables: [OutboxEntries, SyncState])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  factory AppDatabase.open() => AppDatabase(
    driftDatabase(
      name: 'nova',
      web: DriftWebOptions(sqlite3Wasm: Uri.parse('sqlite3.wasm'), driftWorker: Uri.parse('drift_worker.js')),
    ),
  );

  @override
  int get schemaVersion => 1;

  Future<List<OutboxEntry>> pendingOutbox() => (select(outboxEntries)..orderBy([(t) => OrderingTerm(expression: t.createdAt)])).get();

  Future<void> enqueue(OutboxEntriesCompanion entry) => into(outboxEntries).insert(entry);

  Future<String?> syncValue(String key) async => (await (select(syncState)..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setSyncValue(String key, String value) =>
      into(syncState).insertOnConflictUpdate(SyncStateCompanion.insert(key: key, value: value));
}
