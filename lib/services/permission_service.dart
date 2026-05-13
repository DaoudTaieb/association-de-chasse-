import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  /// Demander les permissions nécessaires au démarrage
  static Future<void> requestAllPermissions() async {
    // Sur le Web, on ne demande pas de permissions système via ce plugin
    if (kIsWeb) return;

    // Demander les notifications
    await Permission.notification.request();

    // Demander la localisation (Toujours ou lors de l'utilisation)
    if (await Permission.locationWhenInUse.isDenied) {
      await Permission.locationWhenInUse.request();
    }
    
    // Pour le tracking 24/24 en arrière-plan (Mobile uniquement)
    if (await Permission.locationAlways.isDenied) {
      await Permission.locationAlways.request();
    }
  }
}
