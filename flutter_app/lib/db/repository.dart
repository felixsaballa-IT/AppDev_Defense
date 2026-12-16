import '../models/event.dart';
import '../models/organization.dart';
import '../models/user.dart';
import 'auth_service.dart';
import 'local_store.dart';

abstract interface class LocalOrganizationData {
  Future<List<Map<String, Object?>>> organizationRows(int userId);
  Future<Map<String, Object?>?> organizationById(
    int organizationId,
    int userId,
  );
  Future<void> createOrganization(int userId, String name, String description);
  Future<void> join(int organizationId, int userId);
  Future<void> leave(int organizationId, int userId);
  Future<List<Map<String, Object?>>> proposalRows(int userId);
  Future<List<Map<String, Object?>>> eventRows(int userId);
  Future<void> propose(int userId, Map<String, Object?> fields);
  Future<int> adminCount();
  Future<List<Map<String, Object?>>> users();
  Future<void> promoteUser(int requesterId, int targetUserId);
  Future<void> setSystemRole(int requesterId, int targetUserId, String role);
  Future<void> approveOrganization(int requesterId, int organizationId);
  Future<void> deleteOrganization(int requesterId, int organizationId);
  Future<bool> canCreateDirectEvent(int userId, int orgId);
  Future<List<Map<String, Object?>>> creatableOrganizationRows(int userId);
  Future<void> createApprovedEvent(int userId, Map<String, Object?> fields);
  Future<Map<String, Object?>> organizationDetail(int orgId, int userId);
  Future<List<Map<String, Object?>>> organizationMembers(int orgId);
  Future<void> updateMembership(
    int requesterId,
    int orgId,
    int targetUserId,
    String role,
    String position,
  );
  Future<List<Map<String, Object?>>> organizationEvents(int orgId);
  Future<List<Map<String, Object?>>> organizationPendingProposals(int orgId);
  Future<List<Map<String, Object?>>> eventRoles(int eventId);
  Future<void> reviewProposal(int reviewerId, int eventId, bool approve);
}

class OrgTrackerRepository implements LocalOrganizationData {
  OrgTrackerRepository._();
  static final OrgTrackerRepository instance = OrgTrackerRepository._();
  final LocalStore _db = LocalStore.instance;
  final AuthService _auth = AuthService.instance;

  Future<AuthResult> login(String email, String password) =>
      _auth.login(email, password);

  Future<AuthResult> register({
    required String name,
    required String studentId,
    required String email,
    required String password,
  }) => _auth.register(
    name: name,
    studentId: studentId,
    email: email,
    password: password,
  );

  Future<AuthResult> loginOffline(String email, String password) =>
      _auth.offlineLogin(email, password);

  Future<List<Organization>> organizations(int userId) async =>
      (await _db.organizationRows(userId)).map(Organization.fromMap).toList();

  @override
  Future<List<Map<String, Object?>>> organizationRows(int userId) =>
      _db.organizationRows(userId);

  @override
  Future<Map<String, Object?>?> organizationById(
    int organizationId,
    int userId,
  ) => _db.organizationById(organizationId, userId);

  @override
  Future<void> createOrganization(
    int userId,
    String name,
    String description,
  ) => _db.createOrganization(
    userId: userId,
    name: name,
    description: description,
  );

  @override
  Future<void> join(int organizationId, int userId) =>
      _db.joinOrganization(userId, organizationId);

  @override
  Future<void> leave(int organizationId, int userId) =>
      _db.leaveOrganization(userId, organizationId);

  Future<List<Event>> events(int userId) async =>
      (await _db.approvedEventRows(userId)).map(Event.fromMap).toList();

  @override
  Future<List<Map<String, Object?>>> eventRows(int userId) =>
      _db.approvedEventRows(userId);

  @override
  Future<List<Map<String, Object?>>> proposalRows(int userId) =>
      _db.proposalRows(userId);

  Future<void> rsvp(int eventId, int userId, String status) =>
      _db.setRsvp(userId, eventId, status);

  @override
  Future<void> propose(int userId, Map<String, Object?> fields) =>
      _db.proposeEvent(
        userId: userId,
        orgId: fields['org_id'] as int,
        title: fields['title']?.toString() ?? '',
        description: fields['description']?.toString() ?? '',
        location: fields['location']?.toString() ?? '',
        startAt: fields['start_at']?.toString() ?? '',
        endAt: fields['end_at']?.toString() ?? '',
      );

  Future<void> reviewEvent(
    int reviewerId,
    int eventId,
    bool approve,
    String notes,
  ) => _db.reviewEvent(
    reviewerId: reviewerId,
    eventId: eventId,
    approve: approve,
    notes: notes,
  );

  @override
  Future<void> reviewProposal(int reviewerId, int eventId, bool approve) => _db
      .reviewEvent(reviewerId: reviewerId, eventId: eventId, approve: approve);

  Future<List<Map<String, Object?>>> notifications(int userId) =>
      _db.notificationRows(userId);

  Future<void> markNotificationsRead(int userId) =>
      _db.markNotificationsRead(userId);

  Future<void> updateProfile(int userId, String name, String studentId) =>
      _db.updateProfile(userId, name: name, studentId: studentId);

  @override
  Future<List<Map<String, Object?>>> users() => _db.users();

  @override
  Future<void> setSystemRole(int requesterId, int targetUserId, String role) =>
      _db.setSystemRole(
        requesterId: requesterId,
        targetUserId: targetUserId,
        role: role,
      );

  Future<User?> getUser(int userId) async {
    final row = await _db.getUser(userId);
    return User.fromMap(row);
  }

  Future<Map<String, Object?>> getUserMap(int userId) => _db.getUser(userId);

  @override
  Future<int> adminCount() => _db.adminCount();

  @override
  Future<void> promoteUser(int requesterId, int targetUserId) =>
      _db.promoteUser(requesterId: requesterId, targetUserId: targetUserId);

  @override
  Future<void> approveOrganization(int requesterId, int organizationId) =>
      _db.approveOrganization(
        requesterId: requesterId,
        organizationId: organizationId,
      );

  @override
  Future<void> deleteOrganization(int requesterId, int organizationId) =>
      _db.deleteOrganization(
        requesterId: requesterId,
        organizationId: organizationId,
      );

  @override
  Future<bool> canCreateDirectEvent(int userId, int orgId) =>
      _db.canCreateDirectEvent(userId, orgId);

  @override
  Future<List<Map<String, Object?>>> creatableOrganizationRows(int userId) =>
      _db.creatableOrganizationRows(userId);

  @override
  Future<void> createApprovedEvent(int userId, Map<String, Object?> fields) =>
      _db.createApprovedEvent(
        userId: userId,
        orgId: fields['org_id'] as int,
        title: fields['title']?.toString() ?? '',
        description: fields['description']?.toString() ?? '',
        location: fields['location']?.toString() ?? '',
        startAt: fields['start_at']?.toString() ?? '',
        endAt: fields['end_at']?.toString() ?? '',
      );

  @override
  Future<Map<String, Object?>> organizationDetail(int orgId, int userId) =>
      _db.organizationDetail(orgId, userId);

  @override
  Future<List<Map<String, Object?>>> organizationMembers(int orgId) =>
      _db.organizationMembers(orgId);

  @override
  Future<void> updateMembership(
    int requesterId,
    int orgId,
    int targetUserId,
    String role,
    String position,
  ) => _db.updateMembership(
    requesterId: requesterId,
    orgId: orgId,
    targetUserId: targetUserId,
    role: role,
    position: position,
  );

  @override
  Future<List<Map<String, Object?>>> organizationEvents(int orgId) =>
      _db.organizationEvents(orgId);

  @override
  Future<List<Map<String, Object?>>> organizationPendingProposals(int orgId) =>
      _db.organizationPendingProposals(orgId);

  @override
  Future<List<Map<String, Object?>>> eventRoles(int eventId) =>
      _db.eventRoles(eventId);
}
