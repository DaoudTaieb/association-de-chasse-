import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/chat_model.dart';

class ChatService {
  final SupabaseClient _supabase = Supabase.instance.client;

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
