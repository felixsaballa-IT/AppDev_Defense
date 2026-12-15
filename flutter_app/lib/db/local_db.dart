import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalDb {
  LocalDb._();

  static final LocalDb instance = LocalDb._();
  static const databaseName = 'org_tracker_local.db';
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final path = p.join(await getDatabasesPath(), databaseName);
    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''CREATE TABLE users_cache (
          id INTEGER PRIMARY KEY, name TEXT, email TEXT NOT NULL UNIQUE,
          student_id TEXT, system_role TEXT, password_salt TEXT NOT NULL,
          password_hash TEXT NOT NULL)''');
        await db.execute(
          '''CREATE TABLE organizations (
          id INTEGER PRIMARY KEY, name TEXT, description TEXT, my_role TEXT)''',
        );
        await db.execute('''CREATE TABLE events (
          id INTEGER PRIMARY KEY, org_id INTEGER, org_name TEXT, title TEXT,
          description TEXT, location TEXT, start_at TEXT, end_at TEXT,
          status TEXT, proposed_by_name TEXT, my_rsvp TEXT)''');
        await db.execute('''CREATE TABLE proposals (
          id INTEGER PRIMARY KEY, org_id INTEGER, org_name TEXT, title TEXT,
          description TEXT, location TEXT, start_at TEXT, end_at TEXT,
          status TEXT, proposer_name TEXT, my_rsvp TEXT)''');
        await db.execute('''CREATE TABLE notifications (
          id INTEGER PRIMARY KEY, message TEXT, is_read INTEGER DEFAULT 0,
          created_at TEXT)''');
        await db.execute('''CREATE TABLE outbox (
          id INTEGER PRIMARY KEY AUTOINCREMENT, op_json TEXT NOT NULL,
          created_at TEXT NOT NULL)''');
        await db.execute('''CREATE TABLE app_meta (
          key TEXT PRIMARY KEY, value TEXT)''');
      },
    );
    return _database!;
  }

  Future<void> cacheUser(Map<String, Object?> user) async {
    final db = await database;
    final columns = <String>[
      'id',
      'name',
      'email',
      'student_id',
      'system_role',
      'password_salt',
      'password_hash',
    ];
    final safeUser = <String, Object?>{
      for (final column in columns)
        if (user.containsKey(column)) column: user[column],
    };
    await db.insert(
      'users_cache',
      safeUser,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> cachedUser(String email) async {
    final db = await database;
    final rows = await db.query(
      'users_cache',
      where: 'LOWER(email) = LOWER(?)',
      whereArgs: [email],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, Object?>>> rows(
    String table, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
  }) async {
    final db = await database;
    return db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
    );
  }

  Future<int> outboxCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS count FROM outbox');
    return (result.first['count'] as int?) ?? 0;
  }

  Future<String?> meta(String key) async {
    final db = await database;
    final result = await db.query(
      'app_meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return result.isEmpty ? null : result.first['value'] as String?;
  }

  Future<void> setMeta(String key, String value) async {
    final db = await database;
    await db.insert('app_meta', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> applyLocalOperation(Map<String, Object?> operation) async {
    final db = await database;
    final op = operation['op'];
    await db.transaction((txn) async {
      if (op == 'join' || op == 'leave') {
        final orgId = operation['org_id'] as int;
        final found = await txn.query(
          'organizations',
          where: 'id = ?',
          whereArgs: [orgId],
          limit: 1,
        );
        if (found.isNotEmpty) {
          await txn.update(
            'organizations',
            {'my_role': op == 'join' ? 'member' : null},
            where: 'id = ?',
            whereArgs: [orgId],
          );
        } else if (op == 'join') {
          await txn.insert('organizations', {
            'id': orgId,
            'name': 'Organization #$orgId',
            'description': 'Waiting to sync',
            'my_role': 'member',
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      } else if (op == 'rsvp') {
        await txn.update(
          'events',
          {'my_rsvp': operation['status']},
          where: 'id = ?',
          whereArgs: [operation['event_id']],
        );
      } else if (op == 'propose') {
        final row = <String, Object?>{
          'id': operation['local_id'],
          'org_id': operation['org_id'],
          'org_name': operation['org_name'],
          'title': operation['title'],
          'description': operation['description'],
          'location': operation['location'],
          'start_at': operation['start_at'],
          'end_at': operation['end_at'],
          'status': 'Proposed',
          'proposer_name': operation['proposer_name'],
          'my_rsvp': null,
        };
        await txn.insert(
          'proposals',
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await txn.insert('outbox', {
        'op_json': _jsonEncode(operation),
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<List<Map<String, Object?>>> outbox() async {
    final db = await database;
    return db.query('outbox', orderBy: 'id ASC');
  }

  Future<void> deleteOutboxIds(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await database;
    await db.delete(
      'outbox',
      where: 'id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
    );
  }

  Future<void> deleteLocalProposal(int localId) async {
    final db = await database;
    await db.delete('proposals', where: 'id = ?', whereArgs: [localId]);
  }

  Future<void> replaceServerData(Map<String, dynamic> payload) async {
    final db = await database;
    await db.transaction((txn) async {
      final pendingOps = await txn.query('outbox', orderBy: 'id ASC');
      for (final table in [
        'organizations',
        'events',
        'proposals',
        'notifications',
      ]) {
        final pending = table == 'proposals'
            ? await txn.query(table, where: 'id < 0')
            : <Map<String, Object?>>[];
        await txn.delete(table);
        for (final item in _asRows(payload[table])) {
          final row = <String, Object?>{};
          for (final column in _columns[table]!) {
            if (item.containsKey(column)) {
              final value = item[column];
              row[column] = value is bool ? (value ? 1 : 0) : value;
            }
          }
          if (row['id'] != null) {
            await txn.insert(
              table,
              row,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
        for (final row in pending) {
          await txn.insert(
            table,
            row,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
      for (final entry in pendingOps) {
        final decoded = jsonDecode(entry['op_json']! as String);
        if (decoded is! Map) continue;
        final operation = Map<String, dynamic>.from(decoded);
        final op = operation['op'];
        if (op == 'join' || op == 'leave') {
          final orgId = operation['org_id'];
          final found = await txn.query(
            'organizations',
            where: 'id = ?',
            whereArgs: [orgId],
            limit: 1,
          );
          if (found.isNotEmpty) {
            await txn.update(
              'organizations',
              {'my_role': op == 'join' ? 'member' : null},
              where: 'id = ?',
              whereArgs: [orgId],
            );
          } else if (op == 'join') {
            await txn.insert('organizations', {
              'id': orgId,
              'name': operation['org_name'] ?? 'Organization #$orgId',
              'description': 'Waiting to sync',
              'my_role': 'member',
            }, conflictAlgorithm: ConflictAlgorithm.replace);
          }
        } else if (op == 'rsvp') {
          await txn.update(
            'events',
            {'my_rsvp': operation['status']},
            where: 'id = ?',
            whereArgs: [operation['event_id']],
          );
        }
      }
    });
  }

  static const Map<String, List<String>> _columns = {
    'organizations': ['id', 'name', 'description', 'my_role'],
    'events': [
      'id',
      'org_id',
      'org_name',
      'title',
      'description',
      'location',
      'start_at',
      'end_at',
      'status',
      'proposed_by_name',
      'my_rsvp',
    ],
    'proposals': [
      'id',
      'org_id',
      'org_name',
      'title',
      'description',
      'location',
      'start_at',
      'end_at',
      'status',
      'proposer_name',
      'my_rsvp',
    ],
    'notifications': ['id', 'message', 'is_read', 'created_at'],
  };

  static List<Map<String, dynamic>> _asRows(dynamic value) {
    if (value is! List) return [];
    return value
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  static String _jsonEncode(Map<String, Object?> value) => jsonEncode(value);
}
