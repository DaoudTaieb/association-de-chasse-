import 'package:flutter/material.dart';
import 'package:icons_plus/icons_plus.dart';
import '../../config/theme.dart';
import '../../services/permission_service.dart';
import '../../services/notification_service.dart';
import '../../services/location_service.dart';
import '../home/dashboard_tab.dart';
import '../members/members_screen.dart';
import '../events/events_screen.dart';
import '../news/news_screen.dart';
import '../profile/profile_screen.dart';
import '../map/map_screen.dart';
import 'chat_screen.dart';
import '../lessons/lessons_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // 1. Demander les permissions
    PermissionService.requestAllPermissions().then((_) {
      // 2. Initialiser les notifications système
      NotificationService().initialize();
      // 3. Lancer le tracking GPS 24/24
      LocationService.startTracking();
    });
  }

  final List<Widget> _screens = const [
    DashboardTab(),
    EventsScreen(),
    MapScreen(),
    MembersScreen(),
    NewsScreen(),
    LessonsScreen(),
    ChatScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    final items = [
      {'icon': BoxIcons.bx_home, 'active': BoxIcons.bxs_home, 'label': 'Accueil'},
      {'icon': BoxIcons.bx_calendar, 'active': BoxIcons.bxs_calendar, 'label': 'Événements'},
      {'icon': BoxIcons.bx_map_alt, 'active': BoxIcons.bxs_map_alt, 'label': 'Carte'},
      {'icon': BoxIcons.bx_group, 'active': BoxIcons.bxs_group, 'label': 'Membres'},
      {'icon': BoxIcons.bx_news, 'active': BoxIcons.bxs_news, 'label': 'Actualités'},
      {'icon': BoxIcons.bx_book_open, 'active': BoxIcons.bxs_book_open, 'label': 'Cours'},
      {'icon': BoxIcons.bx_message_rounded_dots, 'active': BoxIcons.bxs_message_rounded_dots, 'label': 'Chat'},
      {'icon': BoxIcons.bx_user, 'active': BoxIcons.bxs_user, 'label': 'Profil'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        border: Border(top: BorderSide(color: AppColors.cardDarkElevated.withValues(alpha: 0.5))),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final isActive = _currentIndex == i;
              return GestureDetector(
                onTap: () => setState(() => _currentIndex = i),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: EdgeInsets.symmetric(horizontal: isActive ? 12 : 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.primary.withValues(alpha: 0.15) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isActive ? items[i]['active'] as IconData : items[i]['icon'] as IconData,
                        size: 22,
                        color: isActive ? AppColors.secondary : AppColors.textMuted,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        items[i]['label'] as String,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                          color: isActive ? AppColors.secondary : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
