import 'package:supabase_flutter/supabase_flutter.dart';

class SettingsService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Récupérer une valeur de paramètre par sa clé
  Future<String?> getSetting(String key) async {
    final data = await _supabase
        .from('settings')
        .select('value')
        .eq('key', key)
        .maybeSingle();
    
    return data?['value'];
  }

  /// Stream pour suivre un paramètre en temps réel
  Stream<String?> watchSetting(String key) {
    return _supabase
        .from('settings')
        .stream(primaryKey: ['key'])
        .eq('key', key)
        .map((data) => data.isNotEmpty ? data.first['value'] : null);
  }

  /// Mettre à jour une valeur de paramètre
  Future<void> updateSetting(String key, String value) async {
    await _supabase.from('settings').upsert({
      'key': key,
      'value': value,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  /// Récupérer le numéro de version de l'application
  Future<String> getAppVersion() async {
    return await getSetting('app_version') ?? '1.0.0';
  }

  /// Mettre à jour le numéro de version de l'application
  Future<void> updateAppVersion(String version) async {
    await updateSetting('app_version', version);
  }
}
