import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';
import '../models/notification_model.dart';

class NotificationService {
  final SupabaseClient _db = Supabase.instance.client;
  final FlutterLocalNotificationsPlugin _localNotif = FlutterLocalNotificationsPlugin();

  /// Initialiser les notifications locales
  Future<void> initialize() async {
    if (kIsWeb) return; 

    final android = AndroidInitializationSettings('@mipmap/ic_launcher');
    final ios = DarwinInitializationSettings();
    await _localNotif.initialize(InitializationSettings(android: android, iOS: ios));

    // Écouter les nouvelles notifications en temps réel
    final user = _db.auth.currentUser;
    if (user != null) {
      _db.from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .listen((data) {
          // Si une nouvelle notification non lue arrive
          for (var item in data) {
            if (item['is_read'] == false) {
              final timestamp = DateTime.parse(item['timestamp']);
              // On ne notifie que si c'est récent (moins de 10 secondes) pour éviter de tout spammer au démarrage
              if (DateTime.now().difference(timestamp).inSeconds < 10) {
                _showLocalNotification(item['title'], item['body']);
              }
            }
          }
        });
    }
  }

  Future<void> _showLocalNotification(String title, String body) async {
    final android = AndroidNotificationDetails(
      'chasse_channel', 'Chasse Notifications',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );
    final platform = NotificationDetails(android: android, iOS: DarwinNotificationDetails());
    await _localNotif.show(DateTime.now().millisecond, title, body, platform);
  }

  /// Envoyer une notification à tous les membres d'un groupe
  Future<void> notifyGroup({
    required String groupId,
    required String title,
    required String body,
    required NotificationType type,
    String? relatedId,
    String? excludeUserId,
  }) async {
    var query = _db.from('profiles').select('id').eq('group_id', groupId).eq('status', 'approved');
    
    if (excludeUserId != null) {
      query = query.neq('id', excludeUserId);
    }

    final membersData = await query;

    final notifications = (membersData as List).map((member) {
      return {
        'user_id': member['id'],
        'title': title,
        'body': body,
        'timestamp': DateTime.now().toIso8601String(),
        'type': type.name,
        'related_id': relatedId,
        'is_read': false,
      };
    }).toList();

    if (notifications.isNotEmpty) {
      await _db.from('notifications').insert(notifications);
    }
  }

  Stream<List<AppNotification>> getNotifications(String userId) {
    return _db.from('notifications').stream(primaryKey: ['id']).eq('user_id', userId).order('timestamp', ascending: false)
        .map((data) => data.map((row) => AppNotification.fromMap(row)).toList());
  }
}
