class Participation {
  const Participation({
    required this.id,
    required this.eventId,
    required this.userId,
    required this.rsvpStatus,
    this.attended = false,
  });

  final int id;
  final int eventId;
  final int userId;
  final String rsvpStatus;
  final bool attended;

  factory Participation.fromMap(Map<String, Object?> map) => Participation(
    id: _asInt(map['id']),
    eventId: _asInt(map['event_id']),
    userId: _asInt(map['user_id']),
    rsvpStatus: map['rsvp_status']?.toString() ?? 'going',
    attended: map['attended'] == true || map['attended'] == 1,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'event_id': eventId,
    'user_id': userId,
    'rsvp_status': rsvpStatus,
    'attended': attended ? 1 : 0,
  };
}

int _asInt(Object? value) => value is int ? value : int.tryParse('$value') ?? 0;
