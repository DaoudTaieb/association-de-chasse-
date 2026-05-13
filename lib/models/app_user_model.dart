/// Rôles utilisateur
enum UserRole {
  superAdmin,  // Contrôle total
  admin,       // Admin d'un gouvernorat
  member,      // Chasseur validé
  guest,       // Invité / Observateur
}

/// Statut du compte
enum AccountStatus {
  pending,   // En attente de validation
  approved,  // Validé par l'admin du gouvernorat
  rejected,  // Refusé
}

class AppUser {
  final String uid;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String gouvernorat;
  final String? groupId;
  final String? groupName;
  final UserRole role;
  final AccountStatus status;
  final String? licenseNumber; // Numéro de permis de chasse
  final String? profileImageUrl;
  final String? cotisationStatus;
  final String? assuranceStatus;
  final DateTime createdAt;
  final double? lastLat;
  final double? lastLng;
  final String? lastSeen;

  AppUser({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.gouvernorat,
    this.groupId,
    this.groupName,
    this.role = UserRole.member,
    this.status = AccountStatus.pending,
    this.licenseNumber,
    this.profileImageUrl,
    this.cotisationStatus = 'À jour',
    this.assuranceStatus = '2025-2026',
    DateTime? createdAt,
    this.lastLat,
    this.lastLng,
    this.lastSeen,
  }) : createdAt = createdAt ?? DateTime.now();

  String get fullName => '$firstName $lastName';
  String get initials => '${firstName.isNotEmpty ? firstName[0] : ''}${lastName.isNotEmpty ? lastName[0] : ''}'.toUpperCase();
  bool get isSuperAdmin => role == UserRole.superAdmin;
  bool get isAdmin => role == UserRole.admin || role == UserRole.superAdmin;
  bool get isApproved => status == AccountStatus.approved;
  bool get isPending => status == AccountStatus.pending;
  bool get isGuest => role == UserRole.guest;

  Map<String, dynamic> toMap() {
    return {
      'id': uid,
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'phone': phone,
      'gouvernorat': gouvernorat,
      'group_id': groupId,
      'group_name': groupName,
      'role': role.name,
      'status': status.name,
      'license_number': licenseNumber,
      'profile_image_url': profileImageUrl,
      'cotisation_status': cotisationStatus,
      'assurance_status': assuranceStatus,
      'created_at': createdAt.toIso8601String(),
      'last_lat': lastLat,
      'last_lng': lastLng,
      'last_seen': lastSeen,
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      uid: map['id'] ?? '',
      firstName: map['first_name'] ?? '',
      lastName: map['last_name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      gouvernorat: map['gouvernorat'] ?? '',
      groupId: map['group_id'],
      groupName: map['group_name'],
      role: UserRole.values.firstWhere(
        (e) => e.name == map['role'],
        orElse: () => UserRole.member,
      ),
      status: AccountStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => AccountStatus.pending,
      ),
      licenseNumber: map['license_number'],
      profileImageUrl: map['profile_image_url'],
      cotisationStatus: map['cotisation_status'] ?? 'À jour',
      assuranceStatus: map['assurance_status'] ?? '2025-2026',
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
      lastLat: (map['last_lat'] != null) ? (map['last_lat'] as num).toDouble() : null,
      lastLng: (map['last_lng'] != null) ? (map['last_lng'] as num).toDouble() : null,
      lastSeen: map['last_seen'],
    );
  }

  AppUser copyWith({
    String? firstName,
    String? lastName,
    String? phone,
    String? gouvernorat,
    UserRole? role,
    AccountStatus? status,
    String? licenseNumber,
    String? profileImageUrl,
    String? cotisationStatus,
    String? assuranceStatus,
    double? lastLat,
    double? lastLng,
    String? lastSeen,
  }) {
    return AppUser(
      uid: uid,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email,
      phone: phone ?? this.phone,
      gouvernorat: gouvernorat ?? this.gouvernorat,
      role: role ?? this.role,
      status: status ?? this.status,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      cotisationStatus: cotisationStatus ?? this.cotisationStatus,
      assuranceStatus: assuranceStatus ?? this.assuranceStatus,
      createdAt: createdAt,
      lastLat: lastLat ?? this.lastLat,
      lastLng: lastLng ?? this.lastLng,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }
}
