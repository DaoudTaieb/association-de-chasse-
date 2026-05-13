import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  /// Demander les permissions nécessaires au démarrage (Localisation uniquement)
  static Future<void> requestAllPermissions() async {
    if (kIsWeb) return;

    // 1. Demander la localisation
    if (await Permission.locationWhenInUse.isDenied) {
      await Permission.locationWhenInUse.request();
    }
    
    // 2. Pour le tracking arrière-plan
    if (await Permission.locationAlways.isDenied) {
      await Permission.locationAlways.request();
    }
  }
}
