import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/theme.dart';
import '../../models/app_user_model.dart';
import '../../models/news_model.dart';
import '../../services/auth_service.dart';
import '../../services/news_service.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  final AuthService _authService = AuthService();
  final NewsService _newsService = NewsService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _authService.appUserStream(),
      builder: (context, userSnap) {
        final user = userSnap.data;
        final groupId = user?.groupId ?? '';

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(gradient: AppColors.darkGradient),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  Expanded(child: _buildNewsList(groupId)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Text('Actualités', style: Theme.of(context).textTheme.displayMedium),
    ).animate().fadeIn(duration: 500.ms);
  }

  Widget _buildNewsList(String groupId) {
    return StreamBuilder<List<NewsArticle>>(
      stream: _newsService.getNews(groupId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final articles = snapshot.data!;
        if (articles.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.newspaper_rounded, size: 64, color: AppColors.textMuted.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                const Text('Aucune actualité', style: TextStyle(color: AppColors.textMuted)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
          itemCount: articles.length,
          itemBuilder: (context, i) => _buildArticleCard(context, articles[i], i),
        );
      },
    );
  }

  Widget _buildArticleCard(BuildContext context, NewsArticle a, int i) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardDarkElevated.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showNewsDetail(context, a),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ... reste du code identique ...
            // Image de l'article
            if (a.imageUrl != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                child: CachedNetworkImage(
                  imageUrl: a.imageUrl!,
                  height: 180, width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(color: AppColors.backgroundDark, child: const Center(child: CircularProgressIndicator())),
                  errorWidget: (context, url, error) => const SizedBox(),
                ),
              ),
            
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: a.catColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                        child: Text(a.category, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: a.catColor)),
                      ),
                      const Spacer(),
                      Text(DateFormat('dd MMM yyyy').format(a.date), style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(a.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 17, height: 1.3)),
                  const SizedBox(height: 8),
                  Text(a.excerpt, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 28, height: 28,
                        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.primaryGradient),
                        child: Center(child: Text(a.authorName[0].toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white))),
                      ),
                      const SizedBox(width: 8),
                      Text(a.authorName, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                      const Spacer(),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 500.ms, delay: Duration(milliseconds: 100 + i * 80)).slideY(begin: 0.05, end: 0);
  }

  void _showNewsDetail(BuildContext context, NewsArticle a) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: AppColors.backgroundDark,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Barre de fermeture
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (a.imageUrl != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(a.imageUrl!, fit: BoxFit.cover),
                      ),
                    const SizedBox(height: 20),
                    Text(a.category.toUpperCase(), style: TextStyle(color: a.catColor, fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 8),
                    Text(a.title, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        CircleAvatar(radius: 14, child: Text(a.authorName[0])),
                        const SizedBox(width: 8),
                        Text(a.authorName, style: const TextStyle(color: AppColors.textSecondary)),
                        const Spacer(),
                        Text(DateFormat('dd MMMM yyyy').format(a.date), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      ],
                    ),
                    const Divider(height: 40, color: Colors.white12),
                    Text(a.content, style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.6)),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
