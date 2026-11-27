import 'dart:convert';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../domain/models.dart';
import 'database_factory.dart';

class OpsDatabase {
  OpsDatabase({DatabaseFactory? factory, this.databasePath})
    : _factory = factory;

  static const databaseName = 'neuradix_cassar_ops.db';
  static const schemaVersion = 1;

  final DatabaseFactory? _factory;
  final String? databasePath;
  Database? _database;

  Future<Database> open() async {
    if (_database != null) return _database!;
    final factory = _factory ?? resolveDatabaseFactory();
    final resolvedPath =
        databasePath ??
        path.join(await factory.getDatabasesPath(), databaseName);
    _database = await factory.openDatabase(
      resolvedPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (Database db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _createSchema,
      ),
    );
    return _database!;
  }

  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE app_config (
        config_key TEXT PRIMARY KEY,
        config_value TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE pick_list_cache (
        name TEXT PRIMARY KEY,
        queue_name TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        synced_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_pick_list_cache_queue
      ON pick_list_cache(queue_name, synced_at)
    ''');
    await db.execute('''
      CREATE TABLE route_cache (
        name TEXT PRIMARY KEY,
        payload_json TEXT NOT NULL,
        synced_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE offline_events (
        event_id TEXT PRIMARY KEY,
        event_type TEXT NOT NULL,
        aggregate_id TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        attempts INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        last_error TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_offline_events_status_created
      ON offline_events(status, created_at)
    ''');
  }

  Future<void> saveSession(OpsSession session) async {
    final db = await open();
    await db.transaction((Transaction txn) async {
      for (final entry in session.toMap().entries) {
        await txn.insert('app_config', <String, Object?>{
          'config_key': entry.key,
          'config_value': entry.value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<OpsSession?> loadSession() async {
    final db = await open();
    final rows = await db.query('app_config');
    final map = <String, String>{
      for (final row in rows) '${row['config_key']}': '${row['config_value']}',
    };
    if ((map['base_url'] ?? '').isEmpty || (map['api_key'] ?? '').isEmpty) {
      return null;
    }
    return OpsSession.fromMap(map);
  }

  Future<void> clearSession() async {
    final db = await open();
    await db.delete('app_config');
  }

  Future<void> cachePickLists(String queue, List<PickListSummary> rows) async {
    final db = await open();
    final syncedAt = DateTime.now().toUtc().toIso8601String();
    await db.transaction((Transaction txn) async {
      await txn.delete(
        'pick_list_cache',
        where: 'queue_name = ?',
        whereArgs: <Object?>[queue],
      );
      for (final row in rows) {
        await txn.insert('pick_list_cache', <String, Object?>{
          'name': row.name,
          'queue_name': queue,
          'payload_json': jsonEncode(<String, Object?>{
            'name': row.name,
            'customer': row.customer,
            'transport_route': row.route,
            'picking_status': row.status,
            'picker': row.picker,
            'line_count': row.lineCount,
            'total_qty': row.totalQty,
            'picked_qty': row.pickedQty,
            'checking_status': row.checkingStatus,
            'checker': row.checker,
            'docstatus': row.docstatus,
          }),
          'synced_at': syncedAt,
        });
      }
    });
  }

  Future<List<PickListSummary>> loadCachedPickLists(String queue) async {
    final db = await open();
    final rows = await db.query(
      'pick_list_cache',
      columns: <String>['payload_json'],
      where: 'queue_name = ?',
      whereArgs: <Object?>[queue],
      orderBy: 'synced_at DESC, name ASC',
    );
    return rows
        .map(
          (row) => PickListSummary.fromJson(
            Map<String, dynamic>.from(
              jsonDecode('${row['payload_json']}') as Map,
            ),
          ),
        )
        .toList(growable: false);
  }

  Future<void> cacheRoutes(List<RouteSummary> rows) async {
    final db = await open();
    final syncedAt = DateTime.now().toUtc().toIso8601String();
    await db.transaction((Transaction txn) async {
      await txn.delete('route_cache');
      for (final row in rows) {
        await txn.insert('route_cache', <String, Object?>{
          'name': row.name,
          'payload_json': jsonEncode(<String, Object?>{
            'name': row.name,
            'transport_plan': row.plan,
            'delivery_date': row.deliveryDate,
            'status': row.status,
            'vehicle': row.vehicle,
            'driver': row.driver,
            'stop_count': row.stopCount,
            'delivered_stops': row.deliveredStops,
          }),
          'synced_at': syncedAt,
        });
      }
    });
  }

  Future<List<RouteSummary>> loadCachedRoutes() async {
    final db = await open();
    final rows = await db.query(
      'route_cache',
      columns: <String>['payload_json'],
      orderBy: 'synced_at DESC, name ASC',
    );
    return rows
        .map(
          (row) => RouteSummary.fromJson(
            Map<String, dynamic>.from(
              jsonDecode('${row['payload_json']}') as Map,
            ),
          ),
        )
        .toList(growable: false);
  }

  Future<String> enqueueEvent({
    String? eventId,
    required String eventType,
    required String aggregateId,
    required Map<String, Object?> payload,
  }) async {
    final db = await open();
    final now = DateTime.now().toUtc();
    final resolvedEventId =
        eventId ?? '$eventType:$aggregateId:${now.microsecondsSinceEpoch}';
    await db.insert('offline_events', <String, Object?>{
      'event_id': resolvedEventId,
      'event_type': eventType,
      'aggregate_id': aggregateId,
      'payload_json': jsonEncode(payload),
      'status': 'pending',
      'attempts': 0,
      'created_at': now.toIso8601String(),
      'last_error': '',
    });
    return resolvedEventId;
  }

  Future<List<PendingOpsEvent>> loadPendingEvents({int limit = 100}) async {
    final db = await open();
    final rows = await db.query(
      'offline_events',
      where: "status = 'pending'",
      orderBy: 'created_at ASC',
      limit: limit.clamp(1, 100),
    );
    return rows
        .map(
          (Map<String, Object?> row) => PendingOpsEvent(
            eventId: '${row['event_id']}',
            eventType: '${row['event_type']}',
            aggregateId: '${row['aggregate_id']}',
            payload: Map<String, dynamic>.from(
              jsonDecode('${row['payload_json']}') as Map,
            ),
            createdAt: '${row['created_at']}',
          ),
        )
        .toList(growable: false);
  }

  Future<void> markEventSynced(String eventId) async {
    final db = await open();
    await db.update(
      'offline_events',
      <String, Object?>{'status': 'synced', 'last_error': ''},
      where: 'event_id = ?',
      whereArgs: <Object?>[eventId],
    );
  }

  Future<void> markEventRejected(String eventId, String error) async {
    final db = await open();
    await db.rawUpdate(
      '''
      UPDATE offline_events
      SET status = 'rejected', attempts = attempts + 1, last_error = ?
      WHERE event_id = ?
      ''',
      <Object?>[error, eventId],
    );
  }

  Future<void> recordReplayFailure(String eventId, String error) async {
    final db = await open();
    await db.rawUpdate(
      '''
      UPDATE offline_events
      SET attempts = attempts + 1, last_error = ?
      WHERE event_id = ? AND status = 'pending'
      ''',
      <Object?>[error, eventId],
    );
  }

  Future<int> pendingEventCount() async {
    final db = await open();
    final rows = await db.rawQuery(
      "SELECT COUNT(*) AS count FROM offline_events WHERE status = 'pending'",
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
