enum MessageType { text, image, audio }

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String? senderPhotoUrl;
  final String text;
  final String? mediaUrl; // URL pour l'image ou l'audio
  final MessageType type;
  final DateTime timestamp;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    this.senderPhotoUrl,
    required this.text,
    this.mediaUrl,
    this.type = MessageType.text,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'sender_id': senderId,
      'sender_name': senderName,
      'sender_photo_url': senderPhotoUrl,
      'text': text,
      'media_url': mediaUrl,
      'type': type.name,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id']?.toString() ?? '',
      senderId: map['sender_id'] ?? '',
      senderName: map['sender_name'] ?? 'Anonyme',
      senderPhotoUrl: map['sender_photo_url'],
      text: map['text'] ?? '',
      mediaUrl: map['media_url'],
      type: MessageType.values.firstWhere((e) => e.name == map['type'], orElse: () => MessageType.text),
      timestamp: map['timestamp'] != null
          ? DateTime.parse(map['timestamp'])
          : DateTime.now(),
    );
  }
}
