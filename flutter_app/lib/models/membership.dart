class Membership {
  const Membership({
    required this.id,
    required this.userId,
    required this.organizationId,
    required this.role,
    this.position,
    this.joinedAt,
  });

  final int id;
  final int userId;
  final int organizationId;
  final String role;
  final String? position;
  final String? joinedAt;

  factory Membership.fromMap(Map<String, Object?> map) => Membership(
    id: _asInt(map['id']),
    userId: _asInt(map['user_id']),
    organizationId: _asInt(map['org_id']),
    role: map['role']?.toString() ?? 'member',
    position: map['position']?.toString(),
    joinedAt: map['joined_at']?.toString(),
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'user_id': userId,
    'org_id': organizationId,
    'role': role,
    'position': position,
    'joined_at': joinedAt,
  };
}

int _asInt(Object? value) => value is int ? value : int.tryParse('$value') ?? 0;
