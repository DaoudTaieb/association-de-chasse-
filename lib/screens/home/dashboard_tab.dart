import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../config/theme.dart';
import '../../models/app_user_model.dart';
import '../../models/event_model.dart';
import '../../models/notification_model.dart';
import '../../services/auth_service.dart';
import '../../services/hunting_service.dart';
import '../../services/notification_service.dart';
import '../map/map_screen.dart';
import '../admin/admin_screen.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  final AuthService _authService = AuthService();
  final HuntingService _huntingService = HuntingService();
  final NotificationService _notificationService = NotificationService();

  @override
  void initState() {
    super.initState();
    _initNotifications();
  }

  Future<void> _initNotifications() async {
    final user = await _authService.getCurrentAppUser();
    if (user != null && mounted) {
      await _notificationService.initialize();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _authService.appUserStream(),
      builder: (context, snapshot) {
        final appUser = snapshot.data;
        final groupId = appUser?.groupId ?? '';

        return SingleChildScrollView(
          child: Center(
            child: Container(
            constraints: const BoxConstraints(maxWidth: 800), // Max width for PC/Tablet
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(appUser),
              const SizedBox(height: 32),
              
              // Stats
              // Stats Responsives
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 600;
                  return GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isWide ? 3 : 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: isWide ? 2.2 : 1.0, // Rendu plus haut sur mobile
                    ),
                    children: [
                      _buildStatStreamCard('Membres', _huntingService.getMemberCount(groupId), BoxIcons.bx_group),
                      _buildStatStreamCard('Prélèvements', _huntingService.getHarvestCount(groupId), BoxIcons.bx_target_lock),
                      _buildStatStreamCard('Battues', _huntingService.getEventCount(groupId), BoxIcons.bx_calendar),
                    ],
                  );
                },
              ).animate().fadeIn(duration: 600.ms, delay: 200.ms).slideY(begin: 0.1, end: 0),

              const SizedBox(height: 40),
              _buildSectionHeader('Prochaine Battue'),
              const SizedBox(height: 16),
              _buildNextEventStream(groupId),

              const SizedBox(height: 40),
              _buildSectionHeader('Activité Récente'),
              const SizedBox(height: 16),
              _buildRecentActivity(groupId),
            ],
          ),
        ),
      ),
    );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5));
  }

  Widget _buildHeader(AppUser? user) {
    return Row(
      children: [
        // Avatar Style Premium
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.secondary, width: 2),
            boxShadow: [BoxShadow(color: AppColors.secondary.withValues(alpha: 0.2), blurRadius: 10)],
          ),
          child: ClipOval(
            child: (user?.profileImageUrl != null)
              ? CachedNetworkImage(imageUrl: user!.profileImageUrl!, fit: BoxFit.cover)
              : Container(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  child: Center(child: Text(user?.initials ?? '??', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18))),
                ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bonjour,', style: TextStyle(color: AppColors.textMuted, fontSize: 13, fontWeight: FontWeight.w500)),
              Text(user?.firstName ?? 'Chasseur', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
            ],
          ),
        ),
        
        // Actions
        Row(
          children: [
            if (user != null) _buildNotificationButton(user.uid),
            const SizedBox(width: 4),
            if (user?.role == UserRole.admin || user?.role == UserRole.superAdmin)
              _buildHeaderIcon(BoxIcons.bx_shield_quarter, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminScreen()))),
            const SizedBox(width: 4),
            _buildHeaderIcon(BoxIcons.bx_map_alt, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const MapScreen()))),
          ],
        ),
      ],
    ).animate().fadeIn(duration: 600.ms).slideX(begin: -0.05, end: 0);
  }

  Widget _buildHeaderIcon(IconData icon, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(color: AppColors.cardDark, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.cardDarkElevated)),
      child: IconButton(onPressed: onTap, icon: Icon(icon, color: AppColors.secondary, size: 24)),
    );
  }

  Widget _buildNotificationButton(String userId) {
    return StreamBuilder<List<AppNotification>>(
      stream: _notificationService.getNotifications(userId),
      builder: (context, snapshot) {
        final notifications = snapshot.data ?? [];
        final unreadCount = notifications.where((n) => !n.isRead).length;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            _buildHeaderIcon(BoxIcons.bx_bell, () async {
              final status = await Permission.notification.status;
              if (status.isGranted) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notifications déjà autorisées ✅'), duration: Duration(seconds: 1)));
              } else {
                await Permission.notification.request();
              }
              
              if (context.mounted) {
                _showNotificationsPanel(context, notifications);
              }
            }),
            if (unreadCount > 0)
              Positioned(
                right: -4, top: -4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: AppColors.danger, shape: BoxShape.circle, border: Border.all(color: AppColors.backgroundDark, width: 2)),
                  constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                  child: Text('$unreadCount', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
                ),
              ),
          ],
        );
      },
    );
  }

  void _showNotificationsPanel(BuildContext context, List<AppNotification> notifications) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(color: AppColors.backgroundDark, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.cardDarkElevated, borderRadius: BorderRadius.circular(2))),
            const Padding(padding: EdgeInsets.all(24), child: Text('Notifications', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900))),
            Expanded(
              child: notifications.isEmpty
                ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(BoxIcons.bx_bell_off, size: 64, color: AppColors.textMuted.withValues(alpha: 0.2)), const SizedBox(height: 16), const Text('Rien de neuf pour l\'instant', style: TextStyle(color: AppColors.textMuted))]))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: notifications.length,
                    itemBuilder: (context, i) {
                      final n = notifications[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(color: AppColors.cardDark, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.cardDarkElevated.withValues(alpha: 0.5))),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          leading: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: n.type == NotificationType.battue ? AppColors.primary.withValues(alpha: 0.1) : AppColors.secondary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
                            child: Icon(n.type == NotificationType.battue ? BoxIcons.bx_calendar_event : BoxIcons.bx_news, color: n.type == NotificationType.battue ? AppColors.primary : AppColors.secondary, size: 24),
                          ),
                          title: Text(n.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(n.body, style: const TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.4)),
                          ),
                          trailing: Text(DateFormat('HH:mm').format(n.timestamp), style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                        ),
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatStreamCard(String label, Stream<int> stream, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.1)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.secondary, size: 24),
          const SizedBox(height: 8),
          StreamBuilder<int>(
            stream: stream,
            builder: (context, snapshot) {
              return FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${snapshot.data ?? 0}',
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
              );
            },
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.5),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextEventStream(String groupId) {
    return StreamBuilder<HuntingEvent?>(
      stream: _huntingService.getNextEvent(groupId),
      builder: (context, snapshot) {
        final event = snapshot.data;
        if (event == null) return Container(padding: const EdgeInsets.all(32), decoration: BoxDecoration(color: AppColors.cardDark, borderRadius: BorderRadius.circular(20)), child: const Center(child: Text('Aucune battue prévue', style: TextStyle(color: AppColors.textMuted))));
        return _buildEventCard(event);
      },
    );
  }

  Widget _buildEventCard(HuntingEvent event) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.primary.withValues(alpha: 0.15), Colors.transparent], begin: Alignment.topLeft, end: Alignment.bottomRight),
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [Text(DateFormat('dd').format(event.date), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)), Text(DateFormat('MMM').format(event.date).toUpperCase(), style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700))]),
          ),
          const SizedBox(width: 20),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(event.title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)), const SizedBox(height: 6), Row(children: [const Icon(BoxIcons.bx_time_five, color: AppColors.secondary, size: 16), const SizedBox(width: 6), Text(DateFormat('HH:mm').format(event.date), style: const TextStyle(color: AppColors.textMuted, fontSize: 14))]), const SizedBox(height: 4), Row(children: [const Icon(BoxIcons.bx_map_pin, color: AppColors.secondary, size: 16), const SizedBox(width: 6), Text(event.location, style: const TextStyle(color: AppColors.textMuted, fontSize: 14))])])),
        ],
      ),
    );
  }

  Widget _buildRecentActivity(String groupId) {
    return StreamBuilder<List<ActivityRecord>>(
      stream: _huntingService.getRecentActivities(groupId),
      builder: (context, snapshot) {
        final activities = snapshot.data ?? [];
        if (activities.isEmpty) return const Center(child: Text('Aucune activité', style: TextStyle(color: AppColors.textMuted)));
        return Column(children: activities.take(5).map((a) => Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.cardDark, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.cardDarkElevated.withValues(alpha: 0.5))), child: Row(children: [Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)), child: Icon(_getIconForType(a.type), color: AppColors.secondary, size: 20)), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)), Text(a.subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12))])), Text(DateFormat('HH:mm').format(a.date), style: const TextStyle(color: AppColors.textMuted, fontSize: 10))]))).toList());
      },
    );
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'harvest': return BoxIcons.bx_target_lock;
      case 'event': return BoxIcons.bx_calendar_check;
      default: return BoxIcons.bx_info_circle;
    }
  }
}
