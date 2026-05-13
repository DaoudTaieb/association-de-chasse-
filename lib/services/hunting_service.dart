import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/event_model.dart';
import '../models/harvest_model.dart';
import 'package:rxdart/rxdart.dart';

class ActivityRecord {
  final String title;
  final String subtitle;
  final DateTime date;
  final String type; // 'member', 'harvest', 'event'

  ActivityRecord({required this.title, required this.subtitle, required this.date, required this.type});
}

class HuntingService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // --- BATTUES (EVENTS) ---

  Future<void> createEvent(HuntingEvent event) async {
    await _supabase.from('events').upsert(event.toMap());
  }

  Stream<List<HuntingEvent>> getEvents(String groupId) {
    return _supabase
        .from('events')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .map((data) {
          final events = data
              .map((row) => HuntingEvent.fromMap(row))
              .toList();
          // Tri côté client pour éviter de dépendre d'un index
          events.sort((a, b) => a.date.compareTo(b.date));
          return events;
        });
  }

  Future<void> deleteEvent(String eventId) async {
    await _supabase.from('events').delete().eq('id', eventId);
  }

  Stream<HuntingEvent?> getNextEvent(String groupId) {
    return getEvents(groupId).map((events) {
      if (events.isEmpty) return null;

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      // On prend les événements à partir d'aujourd'hui (00:00) pour être plus flexible
      final upcoming = events.where((e) =>
        e.date.isAfter(today) ||
        (e.date.year == today.year && e.date.month == today.month && e.date.day == today.day)
      ).toList();

      return upcoming.isNotEmpty ? upcoming.first : null;
    });
  }

  // --- PRÉLÈVEMENTS (HARVESTS) ---

  Future<void> createHarvest(HarvestRecord harvest) async {
    await _supabase.from('harvests').upsert(harvest.toMap());
  }

  Stream<List<HarvestRecord>> getHarvestsByGroup(String groupId) {
    return _supabase
        .from('harvests')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .order('date', ascending: false)
        .map((data) => data
            .map((row) => HarvestRecord.fromMap(row))
            .toList());
  }

  // --- STATISTIQUES ---

  Stream<int> getMemberCount(String groupId) {
    return _supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .map((data) => data
            .where((row) =>
                row['group_id'] == groupId &&
                row['status'] == 'approved')
            .length);
  }

  Stream<int> getHarvestCount(String groupId) {
    return _supabase
        .from('harvests')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .map((data) => data.length);
  }

  Stream<int> getEventCount(String groupId) {
    return _supabase
        .from('events')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .map((data) => data.length);
  }

  Stream<List<ActivityRecord>> getRecentActivities(String groupId) {
    final harvestsStream = _supabase
        .from('harvests')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .order('date', ascending: false)
        .map((data) => data.take(5).map((row) {
              return ActivityRecord(
                title: 'Prélèvement enregistré',
                subtitle: '${row['hunter_name']} a déclaré un ${row['species']}',
                date: DateTime.parse(row['date']),
                type: 'harvest',
              );
            }).toList());

    final eventsStream = _supabase
        .from('events')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .order('date', ascending: false)
        .map((data) => data.take(5).map((row) {
              return ActivityRecord(
                title: 'Battue confirmée',
                subtitle: 'Une nouvelle battue est planifiée à ${row['location']}',
                date: DateTime.parse(row['date']),
                type: 'event',
              );
            }).toList());

    return CombineLatestStream.list<List<ActivityRecord>>([harvestsStream, eventsStream]).map((lists) {
      final combined = lists.expand((x) => x).toList();
      combined.sort((a, b) => b.date.compareTo(a.date));
      return combined;
    });
  }
}
