enum ReclamationStatus { open, in_progress, resolved, closed }
enum ReclamationPriority { low, medium, high }

class Reclamation {
  final String id;
  final String userId;
  final String userName;
  final String subject;
  final String description;
  final ReclamationStatus status;
  final ReclamationPriority priority;
  final String groupId;
  final DateTime createdAt;

  Reclamation({
    required this.id,
    required this.userId,
    required this.userName,
    required this.subject,
    required this.description,
    this.status = ReclamationStatus.open,
    this.priority = ReclamationPriority.medium,
    required this.groupId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'user_name': userName,
      'subject': subject,
      'description': description,
      'status': status.name,
      'priority': priority.name,
      'group_id': groupId,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Reclamation.fromMap(Map<String, dynamic> map) {
    return Reclamation(
      id: map['id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      userName: map['user_name'] ?? 'Anonyme',
      subject: map['subject'] ?? '',
      description: map['description'] ?? '',
      status: ReclamationStatus.values.firstWhere((e) => e.name == map['status'], orElse: () => ReclamationStatus.open),
      priority: ReclamationPriority.values.firstWhere((e) => e.name == map['priority'], orElse: () => ReclamationPriority.medium),
      groupId: map['group_id'] ?? '',
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
    );
  }
}
