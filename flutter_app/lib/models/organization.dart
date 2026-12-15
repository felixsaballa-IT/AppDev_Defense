class Organization {
  const Organization({
    required this.id,
    required this.name,
    this.description,
    this.myRole,
  });

  final int id;
  final String name;
  final String? description;
  final String? myRole;

  factory Organization.fromMap(Map<String, Object?> map) => Organization(
    id: _asInt(map['id']),
    name: map['name']?.toString() ?? '',
    description: map['description']?.toString(),
    myRole: map['my_role']?.toString(),
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'description': description,
    'my_role': myRole,
  };
}

int _asInt(Object? value) => value is int ? value : int.tryParse('$value') ?? 0;
