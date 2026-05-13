import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LocationService {
  static Timer? _timer;
  static final _supabase = Supabase.instance.client;

  static void startTracking() {
    if (kIsWeb) return;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 5), (timer) async {
      try {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high
        );
        
        final user = _supabase.auth.currentUser;
        if (user != null) {
          await _supabase.from('profiles').update({
            'last_lat': position.latitude,
            'last_lng': position.longitude,
            'last_seen': DateTime.now().toIso8601String(),
          }).eq('id', user.id);
        }
      } catch (e) {
        print('Erreur tracking GPS: $e');
      }
    });
  }

  static void stopTracking() {
    _timer?.cancel();
  }
}
