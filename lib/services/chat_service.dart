import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/chat_model.dart';
import '../models/notification_model.dart';
import 'notification_service.dart';

class ChatService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final NotificationService _notificationService = NotificationService();

  Stream<List<ChatMessage>> getMessages(String groupId) {
    if (groupId.isEmpty) return Stream.value([]);
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .order('timestamp', ascending: false)
        .map((data) => data
            .take(100)
            .map((row) => ChatMessage.fromMap(row))
            .toList());
  }

  Future<void> sendMessage(String groupId, ChatMessage message) async {
    if (groupId.isEmpty) return;
    await _supabase.from('messages').insert({
      ...message.toMap(),
      'group_id': groupId,
    });

    // Envoyer une notification aux membres du groupe (sauf l'expéditeur)
    await _notificationService.notifyGroup(
      groupId: groupId,
      title: 'Nouveau message dans le chat 💬',
      body: '${message.senderName}: ${message.text.isNotEmpty ? message.text : 'Média envoyé'}',
      type: NotificationType.message,
      excludeUserId: message.senderId,
    );
  }

  /// Upload d'un fichier média (image ou audio)
  Future<String?> uploadMedia(Uint8List bytes, String groupId, String type) async {
    try {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.$type';
      final path = '$groupId/chat/$fileName';

      await _supabase.storage
          .from('chat-media')
          .uploadBinary(path, bytes);

      return _supabase.storage
          .from('chat-media')
          .getPublicUrl(path);
    } catch (e) {
      return null;
    }
  }
}
