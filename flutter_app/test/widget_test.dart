// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:org_tracker_app/main.dart';
import 'package:org_tracker_app/db/repository.dart';
import 'package:org_tracker_app/db/local_store.dart';

class _FakeLocalData implements LocalOrganizationData {
  final Map<int, Map<String, Object?>> organizations = {
    21: {
      'id': 21,
      'name': 'Campus Robotics',
      'description': 'Robotics club',
      'my_role': null,
    },
    22: {
      'id': 22,
      'name': 'Campus Arts',
      'description': 'Arts club',
      'my_role': 'member',
      'position': 'President',
      'created_at': '2024-06-01',
    },
    99: {
      'id': 99,
      'name': 'University Calendar',
      'description': 'Calendar',
      'my_role': null,
    },
  };
  final List<Map<String, Object?>> proposals = [];
  final List<Map<String, Object?>> members = [];
  final List<Map<String, Object?>> events = [];
  final List<Map<String, Object?>> pending = [];
  final Set<int> adminIds = {};
  int lookupCount = 0;
  int joinCount = 0;
  int proposalCount = 0;
  int directEventCount = 0;
  int reviewCount = 0;
  int membershipUpdateCount = 0;

  @override
  Future<List<Map<String, Object?>>> organizationRows(int userId) async =>
      organizations.values
          .where((row) => row['name'] != 'University Calendar')
          .map(Map<String, Object?>.from)
          .toList();

  @override
  Future<Map<String, Object?>?> organizationById(
    int organizationId,
    int userId,
  ) async {
    lookupCount++;
    final row = organizations[organizationId];
    return row == null ? null : Map<String, Object?>.from(row);
  }

  @override
  Future<void> createOrganization(
    int userId,
    String name,
    String description,
  ) async {
    final id = organizations.keys.reduce((a, b) => a > b ? a : b) + 1;
    organizations[id] = {
      'id': id,
      'name': name,
      'description': description,
      'my_role': 'officer',
    };
  }

  @override
  Future<void> join(int organizationId, int userId) async {
    joinCount++;
    organizations[organizationId]!['my_role'] = 'member';
  }

  @override
  Future<void> leave(int organizationId, int userId) async {
    organizations[organizationId]!['my_role'] = null;
  }

  @override
  Future<List<Map<String, Object?>>> proposalRows(int userId) async =>
      proposals.map(Map<String, Object?>.from).toList();

  @override
  Future<List<Map<String, Object?>>> eventRows(int userId) async =>
      events.map(Map<String, Object?>.from).toList();

  @override
  Future<void> propose(int userId, Map<String, Object?> fields) async {
    proposalCount++;
    proposals.add({
      'id': proposalCount,
      ...fields,
      'org_name': organizations[fields['org_id']]?['name'],
      'status': 'proposed',
      'proposed_by': userId,
    });
  }

  @override
  Future<int> adminCount() async => adminIds.length;

  @override
  Future<List<Map<String, Object?>>> users() async => [
    {
      'id': 7,
      'name': 'Test Member',
      'email': 'test@example.com',
      'system_role': adminIds.contains(7) ? 'admin' : 'student',
    },
    {
      'id': 8,
      'name': 'Other User',
      'email': 'other@example.com',
      'system_role': adminIds.contains(8) ? 'admin' : 'student',
    },
  ];

  @override
  Future<void> promoteUser(int requesterId, int targetUserId) async {
    if (!adminIds.contains(requesterId)) throw StateError('admin required');
    adminIds.add(targetUserId);
  }

  @override
  Future<void> setSystemRole(
    int requesterId,
    int targetUserId,
    String role,
  ) async {
    if (!adminIds.contains(requesterId)) throw StateError('admin required');
    if (role == 'student' &&
        adminIds.contains(targetUserId) &&
        adminIds.length <= 1) {
      throw const LocalStoreException('At least one admin is required.');
    }
    if (role == 'admin') {
      adminIds.add(targetUserId);
    } else {
      adminIds.remove(targetUserId);
    }
  }

  @override
  Future<void> approveOrganization(int requesterId, int organizationId) async {}

  @override
  Future<void> deleteOrganization(int requesterId, int organizationId) async {
    organizations.remove(organizationId);
  }

  @override
  Future<bool> canCreateDirectEvent(int userId, int orgId) async {
    if (adminIds.contains(userId)) return true;
    final organization = organizations[orgId];
    final role = organization?['my_role']?.toString().toLowerCase();
    final position = organization?['position']?.toString().toLowerCase() ?? '';
    return role == 'officer' &&
        (position.contains('president') || position.contains('founder'));
  }

  @override
  Future<List<Map<String, Object?>>> creatableOrganizationRows(
    int userId,
  ) async {
    final result = <Map<String, Object?>>[];
    for (final row in await organizationRows(userId)) {
      if (await canCreateDirectEvent(userId, row['id'] as int)) result.add(row);
    }
    return result;
  }

  @override
  Future<void> createApprovedEvent(
    int userId,
    Map<String, Object?> fields,
  ) async {
    directEventCount++;
  }

  @override
  Future<Map<String, Object?>> organizationDetail(
    int orgId,
    int userId,
  ) async => {
    ...organizations[orgId]!,
    'member_count': members.length,
    'my_position': organizations[orgId]?['position'],
  };

  @override
  Future<List<Map<String, Object?>>> organizationMembers(int orgId) async =>
      members.map(Map<String, Object?>.from).toList();

  @override
  Future<void> updateMembership(
    int requesterId,
    int orgId,
    int targetUserId,
    String role,
    String position,
  ) async {
    membershipUpdateCount++;
  }

  @override
  Future<List<Map<String, Object?>>> organizationEvents(int orgId) async =>
      events.map(Map<String, Object?>.from).toList();

  @override
  Future<List<Map<String, Object?>>> organizationPendingProposals(
    int orgId,
  ) async => pending.map(Map<String, Object?>.from).toList();

  @override
  Future<List<Map<String, Object?>>> eventRoles(int eventId) async => [
    {'role': 'Organizer', 'member_name': 'Test Member'},
  ];

  @override
  Future<void> reviewProposal(int reviewerId, int eventId, bool approve) async {
    reviewCount++;
  }
}

const _testUser = <String, Object?>{'id': 7, 'name': 'Test Member'};

void main() {
  test(
    'the first registered account is admin and later accounts are students',
    () {
      expect(LocalStore.roleForNewRegistration(adminCount: 0), 'admin');
      expect(LocalStore.roleForNewRegistration(adminCount: 1), 'student');
      expect(LocalStore.roleForNewRegistration(adminCount: 3), 'student');
    },
  );

  testWidgets('SUNN OrgHub opens on its branded splash screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const OrgTrackerApp());
    expect(find.text('SUNN OrgHub'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('Login screen toggles password visibility', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(onLogin: (result, password) {})),
    );

    final passwordField = tester.widget<TextField>(
      find.byWidgetPredicate(
        (widget) => widget is TextField && widget.obscureText,
      ),
    );
    expect(passwordField.obscureText, isTrue);
    expect(find.byTooltip('Show password'), findsOneWidget);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();

    final visiblePasswordField = tester.widget<TextField>(
      find.byType(TextField).last,
    );
    expect(visiblePasswordField.obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets('Login opens validated registration screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(onLogin: (result, password) {})),
    );

    await tester.ensureVisible(find.text('New here? Create account'));
    await tester.tap(find.text('New here? Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Student ID'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
    expect(find.text('Create account'), findsNWidgets(2));
    expect(find.byTooltip('Show password'), findsNWidgets(2));
  });

  testWidgets(
    'zero admins can open setup registration with the recovery note',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(
            data: _FakeLocalData(),
            onLogin: (result, password) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Set up admin account'));
      await tester.tap(find.text('Set up admin account'));
      await tester.pumpAndSettle();

      expect(
        find.text('No admin exists. This account will become the admin.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Join by ID rejects empty input without database lookup', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData();
    await _pumpOrganizations(tester, data);
    await tester.tap(find.text('Join by organization ID'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Join').last);
    await tester.pumpAndSettle();

    expect(
      find.text('Enter a valid organization ID (a number).'),
      findsOneWidget,
    );
    expect(data.lookupCount, 0);
    expect(data.joinCount, 0);
  });

  testWidgets('Join by ID rejects nonnumeric input without lookup', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData();
    await _pumpOrganizations(tester, data);
    await tester.tap(find.text('Join by organization ID'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'abc');
    await tester.tap(find.text('Join').last);
    await tester.pumpAndSettle();

    expect(
      find.text('Enter a valid organization ID (a number).'),
      findsOneWidget,
    );
    expect(data.lookupCount, 0);
  });

  testWidgets('Join by ID reports an unknown organization', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData();
    await _pumpOrganizations(tester, data);
    await tester.tap(find.text('Join by organization ID'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '12345');
    await tester.tap(find.text('Join').last);
    await tester.pumpAndSettle();

    expect(find.text('No organization with that ID.'), findsOneWidget);
    expect(data.lookupCount, 1);
    expect(data.joinCount, 0);
  });

  testWidgets('Join by ID joins a valid organization and confirms it', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData();
    await _pumpOrganizations(tester, data);
    await tester.tap(find.text('Join by organization ID'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, ' 21 ');
    await tester.tap(find.text('Join').last);
    await tester.pumpAndSettle();

    expect(data.lookupCount, 1);
    expect(data.joinCount, 1);
    expect(data.organizations[21]!['my_role'], 'member');
    expect(find.text('Joined Campus Robotics.'), findsOneWidget);
  });

  testWidgets('Join by ID identifies an existing membership', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData();
    await _pumpOrganizations(tester, data);
    await tester.tap(find.text('Join by organization ID'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '22');
    await tester.tap(find.text('Join').last);
    await tester.pumpAndSettle();

    expect(find.text('You already joined this organization.'), findsOneWidget);
    expect(data.lookupCount, 1);
    expect(data.joinCount, 0);
  });

  testWidgets('Proposal saves a local event row and shows it in the list', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData();
    var changed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => ProposalsTab(
              user: _testUser,
              data: data,
              onChanged: () async => setState(() => changed = true),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create proposal'));
    await tester.pumpAndSettle();

    final dropdown = find.byType(DropdownButtonFormField<int>);
    expect(
      tester.widget<DropdownButtonFormField<int>>(dropdown).initialValue,
      isNull,
    );
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Campus Arts').last);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Robotics Showcase');
    await tester.enterText(fields.at(1), 'A campus robotics demonstration.');
    await tester.enterText(fields.at(2), 'Engineering Hall');
    await tester.tap(fields.at(3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${DateTime.now().day}').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save offline'));
    await tester.pumpAndSettle();

    expect(data.proposalCount, 1);
    expect(data.proposals.single['status'], 'proposed');
    expect(data.proposals.single['proposed_by'], 7);
    expect(data.proposals.single['title'], 'Robotics Showcase');
    expect(changed, isTrue);
    expect(find.text('Robotics Showcase'), findsOneWidget);
    expect(find.text('Proposed'), findsOneWidget);
    expect(find.text('Proposal saved locally.'), findsOneWidget);
  });

  testWidgets('ordinary members can propose but cannot create directly', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData();
    await _pumpProposals(tester, data, _testUser);

    expect(find.text('Create proposal'), findsOneWidget);
    expect(find.text('Create event'), findsNothing);
    expect(
      find.text(
        'You need to be a President or Founder to create events directly.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('President or Founder officers can create events directly', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData();
    data.organizations[22]!['my_role'] = 'officer';
    data.organizations[22]!['position'] = 'Vice President and Founder';
    await _pumpProposals(tester, data, _testUser);

    expect(find.text('Create proposal'), findsNothing);
    expect(find.text('Create event'), findsOneWidget);

    await tester.tap(find.text('Create event'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    expect(find.text('Campus Arts'), findsOneWidget);
    expect(find.text('Campus Robotics'), findsNothing);
  });

  testWidgets('system admins can create events directly', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData()..adminIds.add(7);
    await _pumpProposals(tester, data, _testUser);
    expect(find.text('Create event'), findsOneWidget);
    expect(find.text('Create proposal'), findsNothing);
  });

  testWidgets('Events tab uses the same admin-only direct creation action', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData()..adminIds.add(7);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EventsTab(user: _testUser, data: data, onChanged: () async {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create event'), findsOneWidget);
    expect(find.text('Create proposal'), findsNothing);
  });

  testWidgets('admin can promote a local student account', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData()..adminIds.add(7);
    await tester.pumpWidget(
      MaterialApp(home: AdminUsersScreen(requesterId: 7, data: data)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('promote-8')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('promote-8')));
    await tester.pumpAndSettle();
    expect(data.adminIds.contains(8), isTrue);
    expect(find.byKey(const ValueKey('promote-8')), findsNothing);
  });

  testWidgets('member organization details are read-only', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData();
    data.members.add({
      'id': 8,
      'name': 'Other Member',
      'role': 'member',
      'position': 'Volunteer',
      'joined_at': '2025-01-02',
    });
    data.pending.add({'id': 5, 'title': 'Pending Event', 'status': 'proposed'});
    await _pumpOrganizationDetail(tester, data, myRole: 'member');

    expect(find.text('Other Member'), findsOneWidget);
    expect(find.textContaining('Joined 2025-01-02'), findsOneWidget);
    expect(find.byTooltip('Edit membership'), findsNothing);
    expect(find.byTooltip('Approve proposal'), findsNothing);
    expect(find.byTooltip('Reject proposal'), findsNothing);
  });

  testWidgets('organization detail shows required metadata and event roles', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData();
    data.organizations[22]!['position'] = 'President';
    data.members.add({
      'id': 8,
      'name': 'Other Member',
      'role': 'member',
      'position': 'Volunteer',
      'joined_at': '2025-01-02',
    });
    data.events.add({
      'id': 11,
      'title': 'Later Event',
      'start_at': DateTime.now().add(const Duration(days: 5)).toIso8601String(),
      'location': 'Hall A',
      'description': 'Approved locally.',
    });
    data.events.add({
      'id': 12,
      'title': 'Soonest Event',
      'start_at': DateTime.now().add(const Duration(days: 2)).toIso8601String(),
      'location': 'Hall B',
      'description': 'Starts earlier.',
    });
    data.events.add({
      'id': 13,
      'title': 'Past Event',
      'start_at': DateTime.now()
          .subtract(const Duration(days: 2))
          .toIso8601String(),
      'location': 'Hall C',
      'description': 'Already happened.',
    });
    data.pending.add({'id': 5, 'title': 'Pending Event', 'status': 'proposed'});
    await _pumpOrganizationDetail(tester, data, myRole: 'officer');

    expect(find.text('Campus Arts'), findsOneWidget);
    expect(find.text('Arts club'), findsOneWidget);
    expect(find.textContaining('Your role: officer'), findsOneWidget);
    expect(find.textContaining('President'), findsOneWidget);
    expect(find.text('Created 2024-06-01'), findsOneWidget);
    expect(find.text('Officers'), findsOneWidget);
    expect(find.text('All members'), findsOneWidget);
    expect(find.text('Upcoming approved events'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Soonest Event'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Soonest Event'));
    await tester.pumpAndSettle();
    expect(find.text('Organizer'), findsOneWidget);
    expect(find.text('Test Member'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Pending proposals'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pending proposals'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Past approved events'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Past approved events'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Past Event'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Past Event'), findsOneWidget);
  });

  testWidgets('non-members can join from organization details', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData();
    await _pumpOrganizationDetail(tester, data, myRole: null);

    expect(find.text('Join'), findsOneWidget);
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();

    expect(data.joinCount, 1);
    expect(find.text('Leave'), findsOneWidget);
  });

  testWidgets('officers can edit members and approve or reject proposals', (
    WidgetTester tester,
  ) async {
    final data = _FakeLocalData();
    data.members.add({
      'id': 8,
      'name': 'Other Member',
      'role': 'member',
      'position': 'Volunteer',
      'joined_at': '2025-01-02',
    });
    data.pending.add({'id': 5, 'title': 'Pending Event', 'status': 'proposed'});
    await _pumpOrganizationDetail(tester, data, myRole: 'officer');

    expect(find.byTooltip('Edit membership'), findsOneWidget);
    expect(find.byTooltip('Approve proposal'), findsOneWidget);
    expect(find.byTooltip('Reject proposal'), findsOneWidget);
  });

  testWidgets('University Calendar detail remains read-only', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: UniversityCalendarScreen(initialMonth: DateTime(2026, 8)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Read-only calendar'), findsOneWidget);
    expect(find.text('August 2026'), findsOneWidget);
    expect(find.text('Join'), findsNothing);
    expect(find.text('Leave'), findsNothing);
    expect(find.byTooltip('Edit membership'), findsNothing);
  });

  testWidgets('calendar opens on Aug 2026 and navigates to Sep 2026', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: UniversityCalendarScreen(initialMonth: DateTime(2026, 8)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('August 2026'), findsOneWidget);
    await tester.drag(find.byType(GridView), const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('21').last);
    await tester.tap(find.text('21').last);
    await tester.pumpAndSettle();
    expect(find.text('Ninoy Aquino Day'), findsWidgets);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('September 2026'), findsOneWidget);
  });

  testWidgets('guest button opens calendar without login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(onLogin: (result, password) {})),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Browse calendar as guest'));
    await tester.tap(find.text('Browse calendar as guest'));
    await tester.pumpAndSettle();

    expect(find.text('Read-only calendar'), findsOneWidget);
    expect(find.text('SUNN OrgHub'), findsOneWidget);
    expect(find.text('Join'), findsNothing);
  });

  testWidgets('an admin sees the Admin tab; a student does not', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          user: const {'id': 1, 'name': 'Admin', 'system_role': 'admin'},
          email: 'admin@example.com',
          password: '',
          authenticatedOffline: true,
          onLogout: () {},
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('ADMIN'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          user: const {'id': 2, 'name': 'Student', 'system_role': 'student'},
          email: 'student@example.com',
          password: '',
          authenticatedOffline: true,
          onLogout: () {},
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Admin'), findsNothing);
    expect(find.text('ADMIN'), findsNothing);
  });
}

Future<void> _pumpProposals(
  WidgetTester tester,
  _FakeLocalData data,
  Map<String, Object?> user,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ProposalsTab(user: user, data: data, onChanged: () async {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpOrganizationDetail(
  WidgetTester tester,
  _FakeLocalData data, {
  required String? myRole,
}) async {
  data.organizations[22]!['my_role'] = myRole;
  await tester.pumpWidget(
    MaterialApp(
      home: OrganizationDetailScreen(
        organizationId: 22,
        userId: 7,
        isSystemAdmin: false,
        data: data,
        onChanged: () async {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpOrganizations(
  WidgetTester tester,
  _FakeLocalData data,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: OrganizationsTab(userId: 7, data: data, onChanged: () async {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
