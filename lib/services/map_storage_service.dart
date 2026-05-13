import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/zone_model.dart';

class MapStorageService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Sauvegarder une zone (lié à un groupe)
  Future<void> saveZone(HuntingZone zone, String groupId) async {
    try {
      await _supabase.from('zones').upsert({
        ...zone.toMap(),
        'group_id': groupId,
      });
      print('✅ Zone sauvegardée : ${zone.name}');
    } catch (e) {
      print('❌ Erreur sauvegarde zone : $e');
      rethrow;
    }
  }

  /// Charger toutes les zones d'un groupe (Stream temps réel)
  Stream<List<HuntingZone>> streamZones(String groupId) {
    if (groupId.isEmpty) return Stream.value([]);
    
    return _supabase
        .from('zones')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .map((data) => data.map((item) => HuntingZone.fromMap(item)).toList());
  }

  /// Ancienne méthode loadZones (convertie pour compatibilité ponctuelle)
  Future<List<HuntingZone>> loadZones() async {
    // Note: cette méthode ne devrait plus être utilisée au profit du stream
    // mais je la garde pour éviter de casser MapScreen immédiatement.
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    final profile = await _supabase
        .from('profiles')
        .select('group_id')
        .eq('id', user.id)
        .single();
    
    final groupId = profile['group_id'];
    if (groupId == null) return [];

    final data = await _supabase
        .from('zones')
        .select()
        .eq('group_id', groupId);
        
    return (data as List).map((item) => HuntingZone.fromMap(item)).toList();
  }

  /// Supprimer une zone
  Future<void> deleteZone(String zoneId) async {
    await _supabase.from('zones').delete().eq('id', zoneId);
  }
}
