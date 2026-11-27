import 'package:flutter_test/flutter_test.dart';
import 'package:neuradix_cassar_ops/src/data/ops_database.dart';
import 'package:neuradix_cassar_ops/src/domain/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late OpsDatabase database;

  setUp(() async {
    sqfliteFfiInit();
    database = OpsDatabase(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    await database.open();
  });

  tearDown(() => database.close());

  test('schema persists and restores authenticated session', () async {
    const session = OpsSession(
      baseUrl: 'http://10.0.2.2:8008',
      username: 'picker@example.com',
      apiKey: 'key',
      apiSecret: 'secret',
    );
    await database.saveSession(session);

    final restored = await database.loadSession();
    expect(restored?.baseUrl, session.baseUrl);
    expect(restored?.apiKey, session.apiKey);
  });

  test(
    'pick queue replacement is transactional and readable offline',
    () async {
      const row = PickListSummary(
        name: 'PICK-001',
        customer: 'CUSTOMER-001',
        route: 'TR-001',
        status: 'In Progress',
        picker: 'picker@example.com',
        lineCount: 3,
        totalQty: 12,
        pickedQty: 4,
      );
      await database.cachePickLists('mine', const <PickListSummary>[row]);

      final cached = await database.loadCachedPickLists('mine');
      expect(cached, hasLength(1));
      expect(cached.single.name, 'PICK-001');
      expect(cached.single.pickedQty, 4);
    },
  );

  test(
    'offline events use unique idempotency keys and pending index',
    () async {
      final first = await database.enqueueEvent(
        eventId: 'stable-event-001',
        eventType: 'pick_scan',
        aggregateId: 'PICK-001',
        payload: <String, Object?>{'scanned_code': 'ITEM-001'},
      );
      await Future<void>.delayed(const Duration(microseconds: 1));
      final second = await database.enqueueEvent(
        eventType: 'pick_scan',
        aggregateId: 'PICK-001',
        payload: <String, Object?>{'scanned_code': 'ITEM-002'},
      );

      expect(first, isNot(second));
      expect(await database.pendingEventCount(), 2);

      final pending = await database.loadPendingEvents();
      expect(pending.first.eventId, 'stable-event-001');
      expect(pending.first.toApiPayload()['event_type'], 'pick_scan');

      await database.markEventSynced(first);
      await database.markEventRejected(second, 'Unknown barcode');
      expect(await database.pendingEventCount(), 0);
    },
  );
}
