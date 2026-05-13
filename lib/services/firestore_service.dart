import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/member_model.dart';
import '../models/event_model.dart';
import '../models/bag_record_model.dart';

class FirestoreService {
  final SupabaseClient _db = Supabase.instance.client;

  // =============================================
  // MEMBRES
  // =============================================

  /// Récupérer tous les membres (stream temps réel)
  Stream<List<Member>> getMembers() {
    return _db
        .from('members')
        .stream(primaryKey: ['id'])
        .order('last_name')
        .map((data) => data.map((row) => Member.fromMap(row['id'], row)).toList());
  }

  /// Récupérer un membre par ID
  Future<Member?> getMemberById(String id) async {
    final data = await _db
        .from('members')
        .select()
        .eq('id', id)
        .maybeSingle();

    if (data != null) {
      return Member.fromMap(data['id'], data);
    }
    return null;
  }

  /// Récupérer un membre par email
  Future<Member?> getMemberByEmail(String email) async {
    final data = await _db
        .from('members')
        .select()
        .eq('email', email)
        .limit(1)
        .maybeSingle();

    if (data != null) {
      return Member.fromMap(data['id'], data);
    }
    return null;
  }

  /// Ajouter un membre
  Future<String> addMember(Member member) async {
    final data = await _db
        .from('members')
        .insert(member.toMap())
        .select('id')
        .single();
    return data['id'];
  }

  /// Mettre à jour un membre
  Future<void> updateMember(String id, Map<String, dynamic> data) async {
    await _db.from('members').update(data).eq('id', id);
  }

  /// Supprimer un membre
  Future<void> deleteMember(String id) async {
    await _db.from('members').delete().eq('id', id);
  }

  /// Compter les membres
  Stream<int> getMemberCount() {
    return _db
        .from('members')
        .stream(primaryKey: ['id'])
        .map((data) => data.length);
  }

  // =============================================
  // ÉVÉNEMENTS / BATTUES
  // =============================================

  /// Récupérer tous les événements (stream temps réel)
  Stream<List<HuntingEvent>> getEvents() {
    return _db
        .from('events')
        .stream(primaryKey: ['id'])
        .order('date')
        .map((data) => data.map((row) => HuntingEvent.fromMap(row)).toList());
  }

  /// Récupérer les événements à venir
  Stream<List<HuntingEvent>> getUpcomingEvents() {
    return _db
        .from('events')
        .stream(primaryKey: ['id'])
        .order('date')
        .map((data) {
          final now = DateTime.now();
          return data
              .map((row) => HuntingEvent.fromMap(row))
              .where((e) => e.date.isAfter(now))
              .take(10)
              .toList();
        });
  }

  /// Ajouter un événement
  Future<String> addEvent(HuntingEvent event) async {
    final data = await _db
        .from('events')
        .insert(event.toMap())
        .select('id')
        .single();
    return data['id'];
  }

  /// Mettre à jour un événement
  Future<void> updateEvent(String id, Map<String, dynamic> data) async {
    await _db.from('events').update(data).eq('id', id);
  }

  /// Supprimer un événement
  Future<void> deleteEvent(String id) async {
    await _db.from('events').delete().eq('id', id);
  }

  /// Participer à un événement
  Future<void> joinEvent(String eventId, String userId) async {
    // Récupérer les participants actuels
    final data = await _db
        .from('events')
        .select('participants')
        .eq('id', eventId)
        .single();

    final participants = List<String>.from(data['participants'] ?? []);
    if (!participants.contains(userId)) {
      participants.add(userId);
      await _db.from('events').update({'participants': participants}).eq('id', eventId);
    }
  }

  /// Quitter un événement
  Future<void> leaveEvent(String eventId, String userId) async {
    final data = await _db
        .from('events')
        .select('participants')
        .eq('id', eventId)
        .single();

    final participants = List<String>.from(data['participants'] ?? []);
    participants.remove(userId);
    await _db.from('events').update({'participants': participants}).eq('id', eventId);
  }

  /// Compter les événements
  Stream<int> getEventCount() {
    return _db
        .from('events')
        .stream(primaryKey: ['id'])
        .map((data) => data.length);
  }

  // =============================================
  // PRÉLÈVEMENTS (TABLEAU DE CHASSE)
  // =============================================

  /// Récupérer tous les prélèvements (stream temps réel)
  Stream<List<BagRecord>> getBagRecords() {
    return _db
        .from('bag_records')
        .stream(primaryKey: ['id'])
        .order('date', ascending: false)
        .map((data) => data.map((row) => BagRecord.fromMap(row['id'], row)).toList());
  }

  /// Récupérer les prélèvements d'un chasseur
  Stream<List<BagRecord>> getBagRecordsByHunter(String hunterId) {
    return _db
        .from('bag_records')
        .stream(primaryKey: ['id'])
        .eq('hunter_id', hunterId)
        .order('date', ascending: false)
        .map((data) => data.map((row) => BagRecord.fromMap(row['id'], row)).toList());
  }

  /// Ajouter un prélèvement
  Future<String> addBagRecord(BagRecord record) async {
    final data = await _db
        .from('bag_records')
        .insert(record.toMap())
        .select('id')
        .single();
    return data['id'];
  }

  /// Supprimer un prélèvement
  Future<void> deleteBagRecord(String id) async {
    await _db.from('bag_records').delete().eq('id', id);
  }

  /// Compter les prélèvements
  Stream<int> getBagRecordCount() {
    return _db
        .from('bag_records')
        .stream(primaryKey: ['id'])
        .map((data) => data.length);
  }

  // =============================================
  // ACTUALITÉS
  // =============================================

  /// Récupérer les actualités
  Stream<List<Map<String, dynamic>>> getNews() {
    return _db
        .from('news')
        .stream(primaryKey: ['id'])
        .order('date', ascending: false)
        .map((data) => data);
  }

  /// Ajouter une actualité
  Future<String> addNews(Map<String, dynamic> data) async {
    data['date'] = DateTime.now().toIso8601String();
    final result = await _db
        .from('news')
        .insert(data)
        .select('id')
        .single();
    return result['id'];
  }
}
