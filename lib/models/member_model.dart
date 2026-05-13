class Member {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String role; // Président, Trésorier, Secrétaire, Membre, Invité
  final String phone;
  final bool hasPaidCotisation;
  final String? licenseNumber;
  final String? profileImageUrl;

  Member({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.role,
    required this.phone,
    this.hasPaidCotisation = false,
    this.licenseNumber,
    this.profileImageUrl,
  });

  String get fullName => '$firstName $lastName';
  String get initials => '${firstName[0]}${lastName[0]}'.toUpperCase();

  Map<String, dynamic> toMap() {
    return {
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'role': role,
      'phone': phone,
      'has_paid_cotisation': hasPaidCotisation,
      'license_number': licenseNumber,
      'profile_image_url': profileImageUrl,
    };
  }

  factory Member.fromMap(String id, Map<String, dynamic> map) {
    return Member(
      id: id,
      firstName: map['first_name'] ?? '',
      lastName: map['last_name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'Membre',
      phone: map['phone'] ?? '',
      hasPaidCotisation: map['has_paid_cotisation'] ?? false,
      licenseNumber: map['license_number'],
      profileImageUrl: map['profile_image_url'],
    );
  }
}
