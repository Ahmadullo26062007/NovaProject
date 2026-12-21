import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('outbox keeps insertion order', () async {
    for (final (i, id) in ['a', 'b', 'c'].indexed) {
      await db.enqueue(
        OutboxEntriesCompanion.insert(
          id: id,
          method: 'POST',
          path: '/transactions',
          idempotencyKey: 'key-$id',
          createdAt: DateTime.utc(2026, 12, 21, 10, i),
        ),
      );
    }
    expect((await db.pendingOutbox()).map((e) => e.id), ['a', 'b', 'c']);
  });

  test('sync state upserts', () async {
    expect(await db.syncValue('wallets'), isNull);
    await db.setSyncValue('wallets', '10');
    await db.setSyncValue('wallets', '12');
    expect(await db.syncValue('wallets'), '12');
  });
}
