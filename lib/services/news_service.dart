import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/news_model.dart';

class NewsService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Stream<List<NewsArticle>> getNews(String groupId) {
    return _supabase
        .from('news')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .order('date', ascending: false)
        .map((data) => data
            .map((row) => NewsArticle.fromMap(row))
            .toList());
  }

  /// Upload une image et retourne son URL
  Future<String?> uploadNewsImage(Uint8List imageBytes, String articleId) async {
    try {
      final path = '$articleId.jpg';

      await _supabase.storage
          .from('news-images')
          .uploadBinary(path, imageBytes, fileOptions: const FileOptions(upsert: true));

      return _supabase.storage
          .from('news-images')
          .getPublicUrl(path);
    } catch (e) {
      return null;
    }
  }

  Future<void> createNews(NewsArticle article, String groupId) async {
    await _supabase.from('news').upsert({
      ...article.toMap(),
      'group_id': groupId,
    });
  }
}
