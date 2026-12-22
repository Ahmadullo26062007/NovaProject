import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  OutboxEntriesCompanion entry(String id, int minute) => OutboxEntriesCompanion.insert(
    mutationId: id,
    entity: 'tasks',
    op: 'create',
    recordId: 'r-$id',
    clientUpdatedAt: DateTime.utc(2026, 12, 21, 10, minute),
    createdAt: DateTime.utc(2026, 12, 21, 10, minute),
  );

  test('outbox keeps insertion order and counts', () async {
    for (final (i, id) in ['a', 'b', 'c'].indexed) {
      await db.enqueue(entry(id, i));
    }
    expect((await db.pendingOutbox()).map((e) => e.mutationId), ['a', 'b', 'c']);
    expect((await db.pendingOutbox(limit: 2)).length, 2);
    await db.removeOutbox(['a']);
    expect(await db.watchOutboxCount().first, 2);
  });

  test('cache upserts by entity and id', () async {
    await db.putRecords('tasks', [
      {'id': '1', 'title': 'A', 'revision': 3},
    ], (r) => '${r['title']}');
    await db.putRecords('tasks', [
      {'id': '1', 'title': 'B', 'revision': 4},
    ], (r) => '${r['title']}');
    await db.putRecords('goals', [
      {'id': '1', 'title': 'G', 'revision': 1},
    ], (r) => '${r['title']}');
    final tasks = await db.records('tasks');
    expect(tasks.single.json, 'B');
    expect(tasks.single.revision, 4);
    await db.removeRecords('tasks', ['1']);
    expect(await db.records('tasks'), isEmpty);
    expect(await db.records('goals'), hasLength(1));
  });

  test('sync state upserts and clearAll wipes everything', () async {
    expect(await db.syncValue('feed_cursor'), isNull);
    await db.setSyncValue('feed_cursor', '10.1');
    await db.setSyncValue('feed_cursor', '12.5');
    expect(await db.syncValue('feed_cursor'), '12.5');
    await db.enqueue(entry('x', 0));
    await db.addConflict(
      SyncConflictsCompanion.insert(
        mutationId: 'm',
        entity: 'tasks',
        op: 'update',
        recordId: 'r',
        status: 'conflict',
        reason: const Value('changed'),
        createdAt: DateTime.utc(2026),
      ),
    );
    await db.clearAll();
    expect(await db.syncValue('feed_cursor'), isNull);
    expect(await db.pendingOutbox(), isEmpty);
    expect(await db.watchConflicts().first, isEmpty);
  });
}
