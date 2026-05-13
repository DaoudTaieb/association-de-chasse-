import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/lesson_model.dart';

class LessonService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Récupérer les cours d'un groupe
  Stream<List<Lesson>> getLessons(String groupId) {
    return _supabase
        .from('lessons')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .order('created_at', ascending: false)
        .map((data) => data.map((row) => Lesson.fromMap(row)).toList());
  }

  /// Créer un nouveau cours
  Future<void> createLesson(Lesson lesson) async {
    await _supabase.from('lessons').insert(lesson.toMap());
  }

  /// Supprimer un cours
  Future<void> deleteLesson(String id) async {
    await _supabase.from('lessons').delete().eq('id', id);
  }

  /// Upload d'un média pour un cours
  Future<String?> uploadLessonMedia(Uint8List bytes, String fileName, String type) async {
    try {
      final path = 'lessons/$fileName';
      
      await _supabase.storage
          .from('lesson-media')
          .uploadBinary(path, bytes, fileOptions: const FileOptions(upsert: true));

      return _supabase.storage
          .from('lesson-media')
          .getPublicUrl(path);
    } catch (e) {
      return null;
    }
  }
}
