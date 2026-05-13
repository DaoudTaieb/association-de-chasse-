import 'package:flutter/material.dart';
import '../config/theme.dart';

class NewsArticle {
  final String id;
  final String title;
  final String excerpt;
  final String content;
  final String authorName;
  final String authorId;
  final DateTime date;
  final String category;
  final Color catColor;
  final String? imageUrl; // Nouvelle propriété pour l'image

  NewsArticle({
    required this.id,
    required this.title,
    required this.excerpt,
    required this.content,
    required this.authorName,
    required this.authorId,
    required this.date,
    required this.category,
    this.catColor = AppColors.primary,
    this.imageUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'excerpt': excerpt,
      'content': content,
      'author_name': authorName,
      'author_id': authorId,
      'date': date.toIso8601String(),
      'category': category,
      'image_url': imageUrl,
    };
  }

  factory NewsArticle.fromMap(Map<String, dynamic> map) {
    return NewsArticle(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      excerpt: map['excerpt'] ?? '',
      content: map['content'] ?? '',
      authorName: map['author_name'] ?? 'Anonyme',
      authorId: map['author_id'] ?? '',
      date: map['date'] != null
          ? DateTime.parse(map['date'])
          : DateTime.now(),
      category: map['category'] ?? 'Général',
      catColor: _getCategoryColor(map['category'] ?? 'Général'),
      imageUrl: map['image_url'],
    );
  }

  static Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'annonce': return AppColors.secondary;
      case 'résultats': return AppColors.primary;
      case 'officiel': return AppColors.info;
      case 'important': return AppColors.danger;
      default: return AppColors.primary;
    }
  }
}
