class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    this.studentId,
    this.systemRole,
  });

  final int id;
  final String name;
  final String email;
  final String? studentId;
  final String? systemRole;

  factory User.fromMap(Map<String, Object?> map) => User(
    id: _asInt(map['id']),
    name: map['name']?.toString() ?? '',
    email: map['email']?.toString() ?? '',
    studentId: map['student_id']?.toString(),
    systemRole: map['system_role']?.toString(),
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'email': email,
    'student_id': studentId,
    'system_role': systemRole,
  };
}

int _asInt(Object? value) => value is int ? value : int.tryParse('$value') ?? 0;
