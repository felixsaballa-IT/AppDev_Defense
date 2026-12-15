class Event {
  const Event({
    required this.id,
    required this.organizationId,
    required this.title,
    this.organizationName,
    this.description,
    this.location,
    this.startAt,
    this.endAt,
    this.status,
    this.proposedByName,
    this.myRsvp,
  });

  final int id;
  final int organizationId;
  final String title;
  final String? organizationName;
  final String? description;
  final String? location;
  final String? startAt;
  final String? endAt;
  final String? status;
  final String? proposedByName;
  final String? myRsvp;

  factory Event.fromMap(Map<String, Object?> map) => Event(
    id: _asInt(map['id']),
    organizationId: _asInt(map['org_id']),
    title: map['title']?.toString() ?? '',
    organizationName: map['org_name']?.toString(),
    description: map['description']?.toString(),
    location: map['location']?.toString(),
    startAt: map['start_at']?.toString(),
    endAt: map['end_at']?.toString(),
    status: map['status']?.toString(),
    proposedByName: (map['proposed_by_name'] ?? map['proposer_name'])
        ?.toString(),
    myRsvp: map['my_rsvp']?.toString(),
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'org_id': organizationId,
    'org_name': organizationName,
    'title': title,
    'description': description,
    'location': location,
    'start_at': startAt,
    'end_at': endAt,
    'status': status,
    'proposed_by_name': proposedByName,
    'my_rsvp': myRsvp,
  };
}

int _asInt(Object? value) => value is int ? value : int.tryParse('$value') ?? 0;
