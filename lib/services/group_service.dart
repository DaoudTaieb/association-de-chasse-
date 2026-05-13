import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/group_model.dart';

class GroupService {
  final SupabaseClient _db = Supabase.instance.client;

  /// Créer un nouveau groupe
  Future<void> createGroup(String name, String gouvernorat) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final group = HuntingGroup(
      id: id,
      name: name,
      gouvernorat: gouvernorat,
    );
    await _db.from('groups').insert(group.toMap());
  }

  /// Récupérer tous les groupes
  Stream<List<HuntingGroup>> getGroups() {
    return _db
        .from('groups')
        .stream(primaryKey: ['id'])
        .order('name')
        .map((data) => data.map((row) => HuntingGroup.fromMap(row)).toList());
  }

  /// Assigner un chef à un groupe
  Future<void> assignChef(String groupId, String chefUid, String chefName) async {
    await _db.from('groups').update({
      'chef_uid': chefUid,
      'chef_name': chefName,
    }).eq('id', groupId);

    // Mettre à jour l'utilisateur aussi pour lier son rôle au groupe
    await _db.from('profiles').update({
      'role': 'admin',
    }).eq('id', chefUid);
  }
}
