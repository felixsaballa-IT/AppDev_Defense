import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalStoreException implements Exception {
  const LocalStoreException(this.message);
  final String message;
  @override
  String toString() => message;
}

class LocalStore {
  LocalStore._();
  static final LocalStore instance = LocalStore._();
  static const databaseName = 'org_tracker_offline.db';
  Database? _database;

  /// Tests can assign an in-memory database opened with sqflite_common_ffi.
  Database? testDatabase;

  Future<Database> get database async {
    if (testDatabase != null) return testDatabase!;
    if (_database != null) return _database!;
    final path = p.join(await getDatabasesPath(), databaseName);
    _database = await openDatabase(
      path,
      version: 3,
      onCreate: _create,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''CREATE TABLE IF NOT EXISTS event_roles (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            event_id INTEGER NOT NULL,
            user_id INTEGER,
            role TEXT NOT NULL,
            assigned_name TEXT,
            FOREIGN KEY(event_id) REFERENCES events(id),
            FOREIGN KEY(user_id) REFERENCES users(id)
          )''');
        }
        if (oldVersion < 3) {
          await db.execute(
            "ALTER TABLE organizations ADD COLUMN status TEXT NOT NULL DEFAULT 'approved'",
          );
        }
      },
    );
    return _database!;
  }

  Future<void> close() async {
    await _database?.close();
    await testDatabase?.close();
    _database = null;
    testDatabase = null;
  }

  Future<void> _create(Database db, int version) async {
    await db.execute('''CREATE TABLE users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      student_id TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      password_salt TEXT NOT NULL,
      password_hash TEXT NOT NULL,
      system_role TEXT NOT NULL DEFAULT 'student',
      created_at TEXT NOT NULL
    )''');
    await db.execute('''CREATE TABLE organizations (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL UNIQUE,
      description TEXT,
      created_by INTEGER,
      created_at TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'approved',
      FOREIGN KEY(created_by) REFERENCES users(id)
    )''');
    await db.execute('''CREATE TABLE memberships (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      org_id INTEGER NOT NULL,
      role TEXT NOT NULL DEFAULT 'member',
      position TEXT,
      joined_at TEXT NOT NULL,
      UNIQUE(user_id, org_id),
      FOREIGN KEY(user_id) REFERENCES users(id),
      FOREIGN KEY(org_id) REFERENCES organizations(id)
    )''');
    await db.execute('''CREATE TABLE events (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      org_id INTEGER NOT NULL,
      title TEXT NOT NULL,
      description TEXT,
      location TEXT,
      start_at TEXT,
      end_at TEXT,
      status TEXT NOT NULL DEFAULT 'proposed',
      proposed_by INTEGER,
      reviewed_by INTEGER,
      review_notes TEXT,
      created_at TEXT NOT NULL,
      FOREIGN KEY(org_id) REFERENCES organizations(id),
      FOREIGN KEY(proposed_by) REFERENCES users(id),
      FOREIGN KEY(reviewed_by) REFERENCES users(id)
    )''');
    await db.execute('''CREATE TABLE participation (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      event_id INTEGER NOT NULL,
      user_id INTEGER NOT NULL,
      rsvp_status TEXT NOT NULL DEFAULT 'going',
      attended INTEGER NOT NULL DEFAULT 0,
      updated_at TEXT NOT NULL,
      UNIQUE(event_id, user_id),
      FOREIGN KEY(event_id) REFERENCES events(id),
      FOREIGN KEY(user_id) REFERENCES users(id)
    )''');
    await db.execute('''CREATE TABLE notifications (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      message TEXT NOT NULL,
      is_read INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      FOREIGN KEY(user_id) REFERENCES users(id)
    )''');
    await db.execute('''CREATE TABLE event_roles (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      event_id INTEGER NOT NULL,
      user_id INTEGER,
      role TEXT NOT NULL,
      assigned_name TEXT,
      FOREIGN KEY(event_id) REFERENCES events(id),
      FOREIGN KEY(user_id) REFERENCES users(id)
    )''');

    await db.insert('organizations', {
      'name': 'University Calendar',
      'description': 'Official campus holidays and university calendar.',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Uint8List randomSalt() {
    final random = Random.secure();
    return Uint8List.fromList(List.generate(16, (_) => random.nextInt(256)));
  }

  static String hashPassword(List<int> salt, String password) =>
      sha256.convert([...salt, ...utf8.encode(password)]).toString();

  static String roleForNewRegistration({required int adminCount}) =>
      adminCount == 0 ? 'admin' : 'student';

  static String saltHex(List<int> salt) =>
      salt.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  static Uint8List saltFromHex(String value) => Uint8List.fromList([
    for (var i = 0; i < value.length; i += 2)
      int.parse(value.substring(i, i + 2), radix: 16),
  ]);

  Future<Map<String, Object?>> register({
    required String name,
    required String studentId,
    required String email,
    required String password,
  }) async {
    name = name.trim();
    studentId = studentId.trim();
    email = email.trim().toLowerCase();
    if (name.length < 2 || name.length > 100) {
      throw const LocalStoreException('Name must be 2 to 100 characters.');
    }
    if (!RegExp(r'^[A-Za-z0-9-]{3,30}$').hasMatch(studentId)) {
      throw const LocalStoreException(
        'Use 3 to 30 letters, numbers, or dashes for Student ID.',
      );
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      throw const LocalStoreException('Enter a valid email address.');
    }
    if (password.length < 8) {
      throw const LocalStoreException(
        'Use at least 8 characters for password.',
      );
    }

    final db = await database;
    final salt = randomSalt();
    final id = await db.transaction((txn) async {
      final duplicate = await txn.rawQuery(
        'SELECT id FROM users WHERE LOWER(email) = LOWER(?) OR student_id = ? LIMIT 1',
        [email, studentId],
      );
      if (duplicate.isNotEmpty) {
        throw const LocalStoreException('Email or Student ID already exists.');
      }
      final adminCount =
          Sqflite.firstIntValue(
            await txn.rawQuery(
              "SELECT COUNT(*) FROM users WHERE system_role='admin'",
            ),
          ) ??
          0;
      return txn.insert('users', {
        'name': name,
        'student_id': studentId,
        'email': email,
        'password_salt': saltHex(salt),
        'password_hash': hashPassword(salt, password),
        'system_role': roleForNewRegistration(adminCount: adminCount),
        'created_at': DateTime.now().toIso8601String(),
      });
    });
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id]);
    return Map<String, Object?>.from(rows.first);
  }

  Future<Map<String, Object?>> login(String email, String password) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'LOWER(email) = LOWER(?)',
      whereArgs: [email.trim()],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const LocalStoreException('Incorrect email or password.');
    }
    final row = rows.first;
    final salt = saltFromHex(row['password_salt']! as String);
    if (hashPassword(salt, password) != row['password_hash']) {
      throw const LocalStoreException('Incorrect email or password.');
    }
    return Map<String, Object?>.from(row);
  }

  Future<List<Map<String, Object?>>> organizationRows(int userId) async {
    final db = await database;
    return db.rawQuery(
      '''SELECT o.*, m.role AS my_role, m.position
      FROM organizations o LEFT JOIN memberships m
      ON m.org_id=o.id AND m.user_id=?
      WHERE LOWER(o.name) != LOWER('University Calendar')
      ORDER BY o.name COLLATE NOCASE''',
      [userId],
    );
  }

  Future<Map<String, Object?>?> organizationById(
    int organizationId,
    int userId,
  ) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''SELECT o.*, m.role AS my_role, m.position
      FROM organizations o LEFT JOIN memberships m
      ON m.org_id=o.id AND m.user_id=? WHERE o.id=? LIMIT 1''',
      [userId, organizationId],
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> createOrganization({
    required int userId,
    required String name,
    required String description,
  }) async {
    final db = await database;
    name = name.trim();
    if (name.length < 3 || name.length > 120) {
      throw const LocalStoreException(
        'Organization name must be 3 to 120 characters.',
      );
    }
    try {
      await db.transaction((txn) async {
        final id = await txn.insert('organizations', {
          'name': name,
          'description': description.trim(),
          'created_by': userId,
          'created_at': DateTime.now().toIso8601String(),
        });
        final creator = await txn.query(
          'users',
          columns: ['system_role'],
          where: 'id=?',
          whereArgs: [userId],
          limit: 1,
        );
        if (creator.isEmpty || creator.first['system_role'] != 'admin') {
          await txn.insert('memberships', {
            'user_id': userId,
            'org_id': id,
            'role': 'officer',
            'position': 'Founder',
            'joined_at': DateTime.now().toIso8601String(),
          });
        }
      });
    } on DatabaseException catch (_) {
      throw const LocalStoreException(
        'An organization with that name already exists.',
      );
    }
  }

  Future<void> joinOrganization(int userId, int orgId) async {
    final db = await database;
    await db.insert('memberships', {
      'user_id': userId,
      'org_id': orgId,
      'role': 'member',
      'joined_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> leaveOrganization(int userId, int orgId) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'memberships',
        where: 'org_id=? AND user_id=?',
        whereArgs: [orgId, userId],
      );
      if (rows.isEmpty) return;
      final role = rows.first['role'];
      if (role == 'officer') {
        final officers = await txn.rawQuery(
          'SELECT COUNT(*) AS c FROM memberships WHERE org_id=? AND role="officer"',
          [orgId],
        );
        if (Sqflite.firstIntValue(officers) == 1) {
          throw const LocalStoreException(
            'The last officer cannot leave this organization.',
          );
        }
      }
      await txn.delete(
        'memberships',
        where: 'org_id=? AND user_id=?',
        whereArgs: [orgId, userId],
      );
    });
  }

  Future<List<Map<String, Object?>>> approvedEventRows(int userId) async {
    final db = await database;
    return db.rawQuery(
      '''SELECT e.*, o.name AS org_name,
      p.rsvp_status AS my_rsvp
      FROM events e JOIN organizations o ON o.id=e.org_id
      LEFT JOIN participation p ON p.event_id=e.id AND p.user_id=?
      WHERE e.status='approved' AND (
        EXISTS(SELECT 1 FROM memberships m WHERE m.org_id=e.org_id AND m.user_id=?)
        OR e.org_id=(SELECT id FROM organizations WHERE name='University Calendar'))
      ORDER BY e.start_at ASC''',
      [userId, userId],
    );
  }

  Future<List<Map<String, Object?>>> proposalRows(int userId) async {
    final db = await database;
    return db.rawQuery(
      '''SELECT e.*, o.name AS org_name, u.name AS proposed_by_name
      FROM events e JOIN organizations o ON o.id=e.org_id
      LEFT JOIN users u ON u.id=e.proposed_by
      WHERE e.proposed_by=? OR EXISTS(
        SELECT 1 FROM memberships m
        WHERE m.org_id=e.org_id AND m.user_id=?
      )
      ORDER BY e.created_at DESC''',
      [userId, userId],
    );
  }

  Future<void> proposeEvent({
    required int userId,
    required int orgId,
    required String title,
    required String description,
    required String location,
    required String startAt,
    required String endAt,
  }) async {
    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    final trimmedLocation = location.trim();
    final start = DateTime.tryParse(startAt.trim());
    final end = endAt.trim().isEmpty ? null : DateTime.tryParse(endAt.trim());
    if (trimmedTitle.length < 3 || trimmedTitle.length > 150) {
      throw const LocalStoreException('Title must be 3 to 150 characters.');
    }
    if (trimmedDescription.isEmpty) {
      throw const LocalStoreException('Enter a description.');
    }
    if (trimmedLocation.isEmpty) {
      throw const LocalStoreException('Enter a location.');
    }
    if (start == null) {
      throw const LocalStoreException('Choose a valid start date and time.');
    }
    if (endAt.trim().isNotEmpty && end == null) {
      throw const LocalStoreException('Choose a valid end date and time.');
    }
    if (end != null && !end.isAfter(start)) {
      throw const LocalStoreException('End must be after the start.');
    }
    final db = await database;
    final membership = await db.query(
      'memberships',
      columns: ['id'],
      where: 'user_id=? AND org_id=?',
      whereArgs: [userId, orgId],
      limit: 1,
    );
    if (membership.isEmpty) {
      throw const LocalStoreException(
        'Join an organization before proposing an event.',
      );
    }
    await db.insert('events', {
      'org_id': orgId,
      'title': trimmedTitle,
      'description': trimmedDescription,
      'location': trimmedLocation,
      'start_at': start.toIso8601String(),
      'end_at': end?.toIso8601String() ?? '',
      'status': 'proposed',
      'proposed_by': userId,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> reviewEvent({
    required int reviewerId,
    required int eventId,
    required bool approve,
    String notes = '',
  }) async {
    final db = await database;
    final reviewer = await db.query(
      'users',
      columns: ['system_role'],
      where: 'id=?',
      whereArgs: [reviewerId],
      limit: 1,
    );
    final isAdmin =
        reviewer.isNotEmpty && reviewer.first['system_role'] == 'admin';
    final event = await db.query(
      'events',
      where: 'id=?',
      whereArgs: [eventId],
      limit: 1,
    );
    if (event.isEmpty) throw const LocalStoreException('Event not found.');
    final membership = await db.query(
      'memberships',
      where: 'org_id=? AND user_id=? AND role=?',
      whereArgs: [event.first['org_id'], reviewerId, 'officer'],
      limit: 1,
    );
    if (!isAdmin && membership.isEmpty) {
      throw const LocalStoreException(
        'Only admins or officers can review proposals.',
      );
    }
    await db.update(
      'events',
      {
        'status': approve ? 'approved' : 'rejected',
        'reviewed_by': reviewerId,
        'review_notes': notes.trim(),
      },
      where: 'id=?',
      whereArgs: [eventId],
    );
    final proposer = event.first['proposed_by'] as int?;
    if (proposer != null) {
      await notify(
        proposer,
        'Your event proposal was ${approve ? 'approved' : 'rejected'}${notes.trim().isEmpty ? '.' : ': ${notes.trim()}'}',
      );
    }
  }

  Future<void> setRsvp(int userId, int eventId, String status) async {
    if (!const {'going', 'maybe', 'not_going'}.contains(status)) {
      throw const LocalStoreException('Invalid RSVP.');
    }
    final db = await database;
    await db.insert('participation', {
      'event_id': eventId,
      'user_id': userId,
      'rsvp_status': status,
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> notify(int userId, String message) async {
    final db = await database;
    await db.insert('notifications', {
      'user_id': userId,
      'message': message,
      'is_read': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, Object?>>> notificationRows(int userId) async {
    final db = await database;
    return db.query(
      'notifications',
      where: 'user_id=?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
  }

  Future<void> markNotificationsRead(int userId) async {
    final db = await database;
    await db.update(
      'notifications',
      {'is_read': 1},
      where: 'user_id=?',
      whereArgs: [userId],
    );
  }

  Future<void> updateProfile(
    int userId, {
    required String name,
    required String studentId,
  }) async {
    name = name.trim();
    studentId = studentId.trim();
    if (name.length < 2 || name.length > 100) {
      throw const LocalStoreException('Name must be 2 to 100 characters.');
    }
    if (!RegExp(r'^[A-Za-z0-9-]{3,30}$').hasMatch(studentId)) {
      throw const LocalStoreException('Invalid Student ID.');
    }
    final db = await database;
    await db.update(
      'users',
      {'name': name, 'student_id': studentId},
      where: 'id=?',
      whereArgs: [userId],
    );
  }

  Future<List<Map<String, Object?>>> users() async {
    final db = await database;
    return db.query(
      'users',
      columns: [
        'id',
        'name',
        'email',
        'student_id',
        'system_role',
        'created_at',
      ],
      orderBy: 'name COLLATE NOCASE',
    );
  }

  Future<void> setSystemRole({
    required int requesterId,
    required int targetUserId,
    required String role,
  }) async {
    if (!const {'student', 'admin'}.contains(role)) {
      throw const LocalStoreException('Invalid system role.');
    }
    final db = await database;
    final requester = await db.query(
      'users',
      columns: ['system_role'],
      where: 'id=?',
      whereArgs: [requesterId],
      limit: 1,
    );
    if (requester.isEmpty || requester.first['system_role'] != 'admin') {
      throw const LocalStoreException('Only admins can change system roles.');
    }
    await db.transaction((txn) async {
      final target = await txn.query(
        'users',
        columns: ['system_role'],
        where: 'id=?',
        whereArgs: [targetUserId],
        limit: 1,
      );
      if (target.isEmpty) {
        throw const LocalStoreException('Account not found.');
      }
      if (target.first['system_role'] == 'admin' && role == 'student') {
        final adminCount =
            Sqflite.firstIntValue(
              await txn.rawQuery(
                "SELECT COUNT(*) FROM users WHERE system_role='admin'",
              ),
            ) ??
            0;
        if (adminCount <= 1) {
          throw const LocalStoreException('At least one admin is required.');
        }
      }
      await txn.update(
        'users',
        {'system_role': role},
        where: 'id=?',
        whereArgs: [targetUserId],
      );
    });
  }

  Future<void> approveOrganization({
    required int requesterId,
    required int organizationId,
  }) async {
    final db = await database;
    final requester = await db.query(
      'users',
      columns: ['system_role'],
      where: 'id=?',
      whereArgs: [requesterId],
      limit: 1,
    );
    if (requester.isEmpty || requester.first['system_role'] != 'admin') {
      throw const LocalStoreException('Only admins can approve organizations.');
    }
    await db.update(
      'organizations',
      {'status': 'approved'},
      where: 'id=?',
      whereArgs: [organizationId],
    );
  }

  Future<void> deleteOrganization({
    required int requesterId,
    required int organizationId,
  }) async {
    final db = await database;
    final requester = await db.query(
      'users',
      columns: ['system_role'],
      where: 'id=?',
      whereArgs: [requesterId],
      limit: 1,
    );
    if (requester.isEmpty || requester.first['system_role'] != 'admin') {
      throw const LocalStoreException('Only admins can delete organizations.');
    }
    await db.transaction((txn) async {
      await txn.delete(
        'memberships',
        where: 'org_id=?',
        whereArgs: [organizationId],
      );
      await txn.delete(
        'events',
        where: 'org_id=?',
        whereArgs: [organizationId],
      );
      await txn.delete(
        'organizations',
        where: 'id=?',
        whereArgs: [organizationId],
      );
    });
  }

  Future<Map<String, Object?>> getUser(int userId) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'id=?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) throw const LocalStoreException('Account not found.');
    return Map<String, Object?>.from(rows.first);
  }

  Future<int> adminCount() async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) AS count FROM users WHERE system_role='admin'",
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> promoteUser({
    required int requesterId,
    required int targetUserId,
  }) async {
    final db = await database;
    final requester = await db.query(
      'users',
      columns: ['system_role'],
      where: 'id=?',
      whereArgs: [requesterId],
      limit: 1,
    );
    if (requester.isEmpty || requester.first['system_role'] != 'admin') {
      throw const LocalStoreException('Only admins can promote users.');
    }
    await db.update(
      'users',
      {'system_role': 'admin'},
      where: 'id=?',
      whereArgs: [targetUserId],
    );
  }

  Future<bool> canCreateDirectEvent(int userId, int orgId) async {
    final db = await database;
    final organization = await db.query(
      'organizations',
      columns: ['name'],
      where: 'id=?',
      whereArgs: [orgId],
      limit: 1,
    );
    if (organization.isEmpty ||
        organization.first['name']?.toString().toLowerCase() ==
            'university calendar') {
      return false;
    }
    final user = await db.query(
      'users',
      columns: ['system_role'],
      where: 'id=?',
      whereArgs: [userId],
      limit: 1,
    );
    if (user.isNotEmpty && user.first['system_role'] == 'admin') return true;
    final membership = await db.query(
      'memberships',
      where: 'user_id=? AND org_id=?',
      whereArgs: [userId, orgId],
      limit: 1,
    );
    if (membership.isEmpty) return false;
    final position =
        membership.first['position']?.toString().toLowerCase() ?? '';
    final role = membership.first['role']?.toString().toLowerCase() ?? '';
    return role == 'officer' &&
        (position.contains('president') || position.contains('founder'));
  }

  Future<List<Map<String, Object?>>> creatableOrganizationRows(
    int userId,
  ) async {
    final rows = await organizationRows(userId);
    final creatable = <Map<String, Object?>>[];
    for (final row in rows) {
      final orgId = row['id'] as int?;
      if (orgId != null && await canCreateDirectEvent(userId, orgId)) {
        creatable.add(row);
      }
    }
    return creatable;
  }

  Future<void> createApprovedEvent({
    required int userId,
    required int orgId,
    required String title,
    required String description,
    required String location,
    required String startAt,
    required String endAt,
  }) async {
    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    final trimmedLocation = location.trim();
    final start = DateTime.tryParse(startAt.trim());
    final end = endAt.trim().isEmpty ? null : DateTime.tryParse(endAt.trim());
    if (trimmedTitle.length < 3 || trimmedTitle.length > 150) {
      throw const LocalStoreException('Title must be 3 to 150 characters.');
    }
    if (trimmedDescription.isEmpty) {
      throw const LocalStoreException('Enter a description.');
    }
    if (trimmedLocation.isEmpty) {
      throw const LocalStoreException('Enter a location.');
    }
    if (start == null) {
      throw const LocalStoreException('Choose a valid start date and time.');
    }
    if (endAt.trim().isNotEmpty && end == null) {
      throw const LocalStoreException('Choose a valid end date and time.');
    }
    if (end != null && !end.isAfter(start)) {
      throw const LocalStoreException('End must be after the start.');
    }
    if (!await canCreateDirectEvent(userId, orgId)) {
      throw const LocalStoreException(
        'You need to be a President or Founder to create events directly.',
      );
    }
    final db = await database;
    await db.insert('events', {
      'org_id': orgId,
      'title': trimmedTitle,
      'description': trimmedDescription,
      'location': trimmedLocation,
      'start_at': start.toIso8601String(),
      'end_at': end?.toIso8601String() ?? '',
      'status': 'approved',
      'proposed_by': userId,
      'reviewed_by': userId,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<Map<String, Object?>> organizationDetail(int orgId, int userId) async {
    final db = await database;
    final orgRows = await db.query(
      'organizations',
      where: 'id=?',
      whereArgs: [orgId],
      limit: 1,
    );
    if (orgRows.isEmpty) {
      throw const LocalStoreException('Organization not found.');
    }
    final memberCount =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM memberships WHERE org_id=?', [
            orgId,
          ]),
        ) ??
        0;
    final membership = await db.query(
      'memberships',
      where: 'org_id=? AND user_id=?',
      whereArgs: [orgId, userId],
      limit: 1,
    );
    final result = Map<String, Object?>.from(orgRows.first);
    result['member_count'] = memberCount;
    result['my_role'] = membership.isEmpty ? null : membership.first['role'];
    result['my_position'] = membership.isEmpty
        ? null
        : membership.first['position'];
    result['joined_at'] = membership.isEmpty
        ? null
        : membership.first['joined_at'];
    return result;
  }

  Future<List<Map<String, Object?>>> organizationMembers(int orgId) async {
    final db = await database;
    return db.rawQuery(
      '''SELECT u.id, u.name, u.email, m.role, m.position, m.joined_at
      FROM memberships m JOIN users u ON u.id=m.user_id
      WHERE m.org_id=? ORDER BY
      CASE WHEN LOWER(m.role)='officer' THEN 0 ELSE 1 END,
      u.name COLLATE NOCASE''',
      [orgId],
    );
  }

  Future<void> updateMembership({
    required int requesterId,
    required int orgId,
    required int targetUserId,
    required String role,
    required String position,
  }) async {
    if (!const {'member', 'officer'}.contains(role)) {
      throw const LocalStoreException('Invalid membership role.');
    }
    final db = await database;
    final requesterUser = await db.query(
      'users',
      columns: ['system_role'],
      where: 'id=?',
      whereArgs: [requesterId],
      limit: 1,
    );
    final requesterMembership = await db.query(
      'memberships',
      where: 'org_id=? AND user_id=?',
      whereArgs: [orgId, requesterId],
      limit: 1,
    );
    final isAdmin =
        requesterUser.isNotEmpty &&
        requesterUser.first['system_role'] == 'admin';
    final isOfficer =
        requesterMembership.isNotEmpty &&
        requesterMembership.first['role'] == 'officer';
    if (!isAdmin && !isOfficer) {
      throw const LocalStoreException('Only officers can edit members.');
    }
    await db.update(
      'memberships',
      {'role': role, 'position': position.trim()},
      where: 'org_id=? AND user_id=?',
      whereArgs: [orgId, targetUserId],
    );
  }

  Future<List<Map<String, Object?>>> organizationEvents(int orgId) async {
    final db = await database;
    return db.query(
      'events',
      where: 'org_id=? AND status=?',
      whereArgs: [orgId, 'approved'],
      orderBy: 'start_at ASC',
    );
  }

  Future<List<Map<String, Object?>>> organizationPendingProposals(
    int orgId,
  ) async {
    final db = await database;
    return db.query(
      'events',
      where: 'org_id=? AND status=?',
      whereArgs: [orgId, 'proposed'],
      orderBy: 'created_at DESC',
    );
  }

  Future<List<Map<String, Object?>>> eventRoles(int eventId) async {
    final db = await database;
    final table = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='event_roles'",
    );
    if (table.isEmpty) return [];
    return db.rawQuery(
      '''SELECT er.role, er.assigned_name, u.name AS member_name
      FROM event_roles er LEFT JOIN users u ON u.id=er.user_id
      WHERE er.event_id=? ORDER BY er.role COLLATE NOCASE''',
      [eventId],
    );
  }
}
