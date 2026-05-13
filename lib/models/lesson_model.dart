class Lesson {
  final String id;
  final String title;
  final String content;
  final String? imageUrl;
  final String? videoUrl;
  final String category;
  final String? authorId;
  final String groupId;
  final DateTime createdAt;

  Lesson({
    required this.id,
    required this.title,
    required this.content,
    this.imageUrl,
    this.videoUrl,
    this.category = 'Général',
    this.authorId,
    required this.groupId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'content': content,
      'image_url': imageUrl,
      'video_url': videoUrl,
      'category': category,
      'author_id': authorId,
      'group_id': groupId,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Lesson.fromMap(Map<String, dynamic> map) {
    return Lesson(
      id: map['id']?.toString() ?? '',
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      imageUrl: map['image_url'],
      videoUrl: map['video_url'],
      category: map['category'] ?? 'Général',
      authorId: map['author_id']?.toString(),
      groupId: map['group_id'] ?? '',
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
    );
  }
}
