import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/reclamation_model.dart';

class ReclamationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Soumettre une nouvelle réclamation
  Future<void> submitReclamation(Reclamation reclamation) async {
    await _supabase.from('reclamations').insert(reclamation.toMap());
  }

  /// Récupérer les réclamations d'un groupe (pour le chef)
  Stream<List<Reclamation>> getGroupReclamations(String groupId) {
    return _supabase
        .from('reclamations')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .order('created_at', ascending: false)
        .map((data) => data.map((row) => Reclamation.fromMap(row)).toList());
  }

  /// Récupérer mes réclamations (pour l'utilisateur)
  Stream<List<Reclamation>> getMyReclamations(String userId) {
    return _supabase
        .from('reclamations')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((data) => data.map((row) => Reclamation.fromMap(row)).toList());
  }

  /// Mettre à jour le statut d'une réclamation
  Future<void> updateStatus(String id, ReclamationStatus status) async {
    await _supabase
        .from('reclamations')
        .update({'status': status.name})
        .eq('id', id);
  }

  /// Supprimer une réclamation
  Future<void> deleteReclamation(String id) async {
    await _supabase.from('reclamations').delete().eq('id', id);
  }
}
