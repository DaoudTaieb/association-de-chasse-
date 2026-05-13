class HuntingEvent {
  final String id;
  final String title;
  final String description;
  final DateTime date;
  final String location;
  final String groupId;
  final String createdBy;
  final List<String> participants;
  final double price; // 0.0 si gratuit

  HuntingEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
    required this.location,
    required this.groupId,
    required this.createdBy,
    this.participants = const [],
    this.price = 0.0,
  });

  bool get isFree => price <= 0;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'date': date.toIso8601String(),
      'location': location,
      'group_id': groupId,
      'created_by': createdBy,
      'participants': participants,
      'price': price,
    };
  }

  factory HuntingEvent.fromMap(Map<String, dynamic> map) {
    return HuntingEvent(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      date: DateTime.parse(map['date']),
      location: map['location'] ?? '',
      groupId: map['group_id'] ?? '',
      createdBy: map['created_by'] ?? '',
      participants: List<String>.from(map['participants'] ?? []),
      price: (map['price'] ?? 0.0).toDouble(),
    );
  }
}
