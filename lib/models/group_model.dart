class HuntingGroup {
  final String id;
  final String name;
  final String gouvernorat;
  final String? chefUid;
  final String? chefName;
  final DateTime createdAt;

  HuntingGroup({
    required this.id,
    required this.name,
    required this.gouvernorat,
    this.chefUid,
    this.chefName,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'gouvernorat': gouvernorat,
      'chef_uid': chefUid,
      'chef_name': chefName,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory HuntingGroup.fromMap(Map<String, dynamic> map) {
    return HuntingGroup(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      gouvernorat: map['gouvernorat'] ?? '',
      chefUid: map['chef_uid'],
      chefName: map['chef_name'],
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HuntingGroup && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
