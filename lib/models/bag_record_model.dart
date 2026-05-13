class BagRecord {
  final String id;
  final String species; // Sanglier, Chevreuil, Cerf, Lièvre, Faisan, etc.
  final String sex; // Mâle, Femelle, Indéterminé
  final double? weight;
  final String sector;
  final DateTime date;
  final String hunterId; // ID du chasseur qui a prélevé
  final String hunterName;
  final String? eventId; // ID de la battue liée (optionnel)
  final String? notes;
  final String? photoUrl;

  BagRecord({
    required this.id,
    required this.species,
    required this.sex,
    this.weight,
    required this.sector,
    required this.date,
    required this.hunterId,
    required this.hunterName,
    this.eventId,
    this.notes,
    this.photoUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'species': species,
      'sex': sex,
      'weight': weight,
      'sector': sector,
      'date': date.toIso8601String(),
      'hunter_id': hunterId,
      'hunter_name': hunterName,
      'event_id': eventId,
      'notes': notes,
      'photo_url': photoUrl,
    };
  }

  factory BagRecord.fromMap(String id, Map<String, dynamic> map) {
    return BagRecord(
      id: id,
      species: map['species'] ?? '',
      sex: map['sex'] ?? 'Indéterminé',
      weight: (map['weight'] as num?)?.toDouble(),
      sector: map['sector'] ?? '',
      date: DateTime.parse(map['date']),
      hunterId: map['hunter_id'] ?? '',
      hunterName: map['hunter_name'] ?? '',
      eventId: map['event_id'],
      notes: map['notes'],
      photoUrl: map['photo_url'],
    );
  }
}
