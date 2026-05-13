class HarvestRecord {
  final String id;
  final String species; // Ex: Sanglier, Lièvre
  final double weight;
  final String hunterUid;
  final String hunterName;
  final String groupId;
  final DateTime date;
  final String location;

  HarvestRecord({
    required this.id,
    required this.species,
    required this.weight,
    required this.hunterUid,
    required this.hunterName,
    required this.groupId,
    required this.date,
    required this.location,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'species': species,
      'weight': weight,
      'hunter_uid': hunterUid,
      'hunter_name': hunterName,
      'group_id': groupId,
      'date': date.toIso8601String(),
      'location': location,
    };
  }

  factory HarvestRecord.fromMap(Map<String, dynamic> map) {
    return HarvestRecord(
      id: map['id'] ?? '',
      species: map['species'] ?? '',
      weight: (map['weight'] as num).toDouble(),
      hunterUid: map['hunter_uid'] ?? '',
      hunterName: map['hunter_name'] ?? '',
      groupId: map['group_id'] ?? '',
      date: DateTime.parse(map['date']),
      location: map['location'] ?? '',
    );
  }
}
