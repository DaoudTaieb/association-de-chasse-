import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:icons_plus/icons_plus.dart';
import '../../config/theme.dart';
import '../../models/app_user_model.dart';
import '../../models/event_model.dart';
import '../../services/auth_service.dart';
import '../../services/hunting_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AuthService _authService = AuthService();
  final HuntingService _huntingService = HuntingService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _authService.appUserStream(),
      builder: (context, userSnap) {
        final groupId = userSnap.data?.groupId ?? '';

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(gradient: AppColors.darkGradient),
            child: SafeArea(
              child: Column(
                children: [
                  _buildHeader(context),
                  _buildTabBar(),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildUpcomingList(groupId, userSnap),
                        _buildPastList(groupId, userSnap),
                      ],
                    ),
                  ),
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
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          Text('Événements', style: Theme.of(context).textTheme.displayMedium),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)),
            child: Text('Saison ${DateTime.now().year}-${DateTime.now().year + 1 - 2000}', style: TextStyle(fontSize: 12, color: AppColors.primaryLight, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms);
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      decoration: BoxDecoration(color: AppColors.cardDark, borderRadius: BorderRadius.circular(12)),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.textMuted,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        tabs: const [Tab(text: 'À venir'), Tab(text: 'Passées')],
      ),
    );
  }

  Widget _buildUpcomingList(String groupId, AsyncSnapshot<AppUser?> userSnap) {
    return StreamBuilder<List<HuntingEvent>>(
      stream: _huntingService.getEvents(groupId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Erreur : ${snapshot.error}', style: const TextStyle(color: AppColors.danger, fontSize: 12)));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final now = DateTime.now();
        final events = (snapshot.data ?? []).where((e) => e.date.isAfter(now)).toList();
        events.sort((a, b) => a.date.compareTo(b.date));

        if (events.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(BoxIcons.bx_calendar_x, size: 64, color: AppColors.textMuted.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                const Text('Aucun événement à venir', style: TextStyle(color: AppColors.textMuted, fontSize: 16)),
                const SizedBox(height: 8),
                const Text('Créez une battue depuis l\'administration', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          itemCount: events.length,
          itemBuilder: (context, i) => _buildEventCard(events[i], i, user: userSnap.data!),
        );
      },
    );
  }

  Widget _buildPastList(String groupId, AsyncSnapshot<AppUser?> userSnap) {
    return StreamBuilder<List<HuntingEvent>>(
      stream: _huntingService.getEvents(groupId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Erreur : ${snapshot.error}', style: const TextStyle(color: AppColors.danger, fontSize: 12)));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final now = DateTime.now();
        final events = (snapshot.data ?? []).where((e) => e.date.isBefore(now)).toList();
        events.sort((a, b) => b.date.compareTo(a.date));

        if (events.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(BoxIcons.bx_history, size: 64, color: AppColors.textMuted.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                const Text('Aucun événement passé', style: TextStyle(color: AppColors.textMuted, fontSize: 16)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          itemCount: events.length,
          itemBuilder: (context, i) => _buildEventCard(events[i], i, isPast: true, user: userSnap.data!),
        );
      },
    );
  }

  Widget _buildEventCard(HuntingEvent event, int index, {bool isPast = false, required AppUser user}) {
    final color = isPast ? AppColors.textMuted : AppColors.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Date badge
            Container(
              width: 56,
              height: 64,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(DateFormat('dd').format(event.date), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
                  Text(DateFormat('MMM').format(event.date).toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color.withValues(alpha: 0.7))),
                ],
              ),
            ),
            const SizedBox(width: 14),
            // Event details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(6)),
                        child: Text(isPast ? 'Terminée' : 'Battue', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: event.isFree ? AppColors.success.withValues(alpha: 0.1) : AppColors.secondary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          event.isFree ? 'GRATUIT' : '${event.price} TND',
                          style: TextStyle(
                            color: event.isFree ? AppColors.success : AppColors.secondary,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (!event.isFree && (user.role == UserRole.admin || user.role == UserRole.superAdmin)) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _openPayments(context, event),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: AppColors.info.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.info.withValues(alpha: 0.3))),
                            child: const Text('PAIEMENTS', style: TextStyle(color: AppColors.info, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                      if (!isPast) ...[
                        const SizedBox(width: 8),
                        _buildCountdown(event.date),
                      ],
                      if (isPast) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _openMemories(context, event, user),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(6)),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.photo_library_outlined, size: 10, color: AppColors.secondary),
                                SizedBox(width: 4),
                                Text('Souvenirs', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.secondary)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(event.title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(BoxIcons.bx_time_five, size: 13, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(DateFormat('HH:mm').format(event.date), style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      const SizedBox(width: 12),
                      Icon(BoxIcons.bx_map_pin, size: 13, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(event.location, style: const TextStyle(fontSize: 12, color: AppColors.textMuted), overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(BoxIcons.bx_group, size: 13, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text('${event.participants.length} participants', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                  if (isPast) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _openMemories(context, event, user),
                        icon: const Icon(Icons.photo_library_rounded, size: 16),
                        label: const Text('Voir / Ajouter des souvenirs', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary.withValues(alpha: 0.1),
                          foregroundColor: AppColors.secondary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          side: BorderSide(color: AppColors.secondary.withValues(alpha: 0.3)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!isPast) const Icon(BoxIcons.bx_chevron_right, color: AppColors.primary, size: 20),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 500.ms, delay: Duration(milliseconds: 100 + index * 80)).slideX(begin: 0.03, end: 0);
  }

  void _openPayments(BuildContext context, HuntingEvent event) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.backgroundDark,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _PaymentsPanel(event: event),
    );
  }

  void _openMemories(BuildContext context, HuntingEvent event, AppUser user) {
    // Fenêtre pour voir/ajouter des souvenirs
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _MemoriesPanel(event: event, huntingService: _huntingService, currentUser: user),
    );
  }

  Widget _buildCountdown(DateTime eventDate) {
    final diff = eventDate.difference(DateTime.now());
    String label;
    if (diff.inDays > 0) {
      label = 'dans ${diff.inDays}j';
    } else if (diff.inHours > 0) {
      label = 'dans ${diff.inHours}h';
    } else {
      label = 'Bientôt !';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.secondary)),
    );
  }
}

class _MemoriesPanel extends StatefulWidget {
  final HuntingEvent event;
  final HuntingService huntingService;
  final AppUser currentUser;
  const _MemoriesPanel({required this.event, required this.huntingService, required this.currentUser});

  @override
  State<_MemoriesPanel> createState() => _MemoriesPanelState();
}

class _MemoriesPanelState extends State<_MemoriesPanel> {
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;

  Future<void> _pickAndUpload() async {
    final List<XFile> images = await _picker.pickMultiImage(maxWidth: 1024, imageQuality: 80);
    if (images.isEmpty) return;

    setState(() => _isUploading = true);
    try {
      final storage = Supabase.instance.client.storage.from('events');
      final auth = Supabase.instance.client.auth;

      for (var image in images) {
        final bytes = await image.readAsBytes();
        final fileName = 'memory_${DateTime.now().millisecondsSinceEpoch}_${images.indexOf(image)}.jpg';
        final path = 'memories/${widget.event.id}/$fileName';
        
        // Upload vers Supabase Storage
        await storage.uploadBinary(path, bytes);
        final url = storage.getPublicUrl(path);

        // Enregistrer dans la DB
        await Supabase.instance.client.from('event_memories').insert({
          'event_id': widget.event.id,
          'user_id': auth.currentUser!.id,
          'image_url': url,
        });
      }

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${images.length} souvenirs ajoutés !')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e'), backgroundColor: AppColors.danger));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(color: AppColors.backgroundDark, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      child: Column(
        children: [
          Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Souvenirs', style: Theme.of(context).textTheme.headlineSmall),
                    Text(widget.event.title, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
                const Spacer(),
                if (_isUploading)
                  const CircularProgressIndicator()
                else
                  ElevatedButton.icon(
                    onPressed: _pickAndUpload,
                    icon: const Icon(Icons.add_photo_alternate_rounded, size: 18),
                    label: const Text('Ajouter'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary, foregroundColor: Colors.black),
                  ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: Supabase.instance.client.from('event_memories').stream(primaryKey: ['id']).eq('event_id', widget.event.id).order('created_at'),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final memories = snapshot.data!;
                if (memories.isEmpty) {
                  return const Center(child: Text('Aucun souvenir pour le moment', style: TextStyle(color: AppColors.textMuted)));
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12),
                  itemCount: memories.length,
                  itemBuilder: (context, i) {
                    final memory = memories[i];
                    final isOwner = memory['user_id'] == widget.currentUser.uid;
                    final isAdmin = widget.currentUser.isSuperAdmin;
                    
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(memory['image_url'], fit: BoxFit.cover),
                          ),
                        ),
                        if (isOwner || isAdmin)
                          Positioned(
                            top: 4, right: 4,
                            child: GestureDetector(
                              onTap: () => _deleteMemory(memory),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                child: const Icon(Icons.delete_forever_rounded, color: AppColors.danger, size: 18),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteMemory(Map<String, dynamic> memory) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: const Text('Supprimer la photo ?', style: TextStyle(color: Colors.white)),
        content: const Text('Cette action est irréversible.', style: TextStyle(color: AppColors.textMuted)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer', style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // 1. Supprimer de la DB
      await Supabase.instance.client.from('event_memories').delete().eq('id', memory['id']);
      
      // 2. Extraire le chemin du fichier depuis l'URL pour supprimer du Storage
      // Format URL: .../storage/v1/object/public/events/memories/EVENT_ID/filename.jpg
      final uri = Uri.parse(memory['image_url']);
      final pathSegments = uri.pathSegments;
      final storagePath = pathSegments.sublist(pathSegments.indexOf('events') + 1).join('/');

      await Supabase.instance.client.storage.from('events').remove([storagePath]);

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo supprimée')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e'), backgroundColor: AppColors.danger));
    }
  }
}

class _PaymentsPanel extends StatefulWidget {
  final HuntingEvent event;
  const _PaymentsPanel({required this.event});

  @override
  State<_PaymentsPanel> createState() => _PaymentsPanelState();
}

class _PaymentsPanelState extends State<_PaymentsPanel> {
  final _supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Suivi des Paiements', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: AppColors.textMuted)),
            ],
          ),
          Text('Budget par personne : ${widget.event.price} TND • ${widget.event.participants.length} participant(s)', style: const TextStyle(color: AppColors.textMuted)),
          const Divider(height: 32),
          Expanded(
            child: FutureBuilder<List<AppUser>>(
              future: AuthService().getAllUsers().first.then((users) => users.where((u) => widget.event.participants.contains(u.uid)).toList()),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final participants = snap.data!;
                if (participants.isEmpty) return const Center(child: Text('Aucun participant à cette battue', style: TextStyle(color: AppColors.textMuted)));
                
                return StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _supabase.from('event_payments').stream(primaryKey: ['id']).eq('event_id', widget.event.id),
                  builder: (context, paySnap) {
                    final payments = paySnap.data ?? [];
                    return ListView.builder(
                      itemCount: participants.length,
                      itemBuilder: (context, i) {
                        final p = participants[i];
                        final pay = payments.firstWhere((e) => e['user_id'] == p.uid, orElse: () => {});
                        final paid = (pay['amount_paid'] ?? 0.0).toDouble();
                        final isPaid = paid >= widget.event.price;
                        final isPartial = paid > 0 && paid < widget.event.price;

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(backgroundColor: AppColors.primary.withValues(alpha: 0.2), child: Text(p.firstName[0], style: const TextStyle(color: AppColors.primary))),
                          title: Row(
                            children: [
                              Text(p.fullName, style: const TextStyle(color: Colors.white)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: (p.role == UserRole.admin || p.role == UserRole.superAdmin) ? AppColors.info.withValues(alpha: 0.1) : AppColors.textMuted.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  (p.role == UserRole.admin || p.role == UserRole.superAdmin) ? 'CHEF' : 'CHASSEUR',
                                  style: TextStyle(fontSize: 8, color: (p.role == UserRole.admin || p.role == UserRole.superAdmin) ? AppColors.info : AppColors.textMuted, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Text(
                            isPaid ? 'Règlé' : (isPartial ? 'Acompte: $paid TND' : 'Non payé'),
                            style: TextStyle(color: isPaid ? AppColors.success : (isPartial ? AppColors.warning : AppColors.danger)),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('${(widget.event.price - paid).toStringAsFixed(1)} TND', style: TextStyle(color: isPaid ? AppColors.success : AppColors.danger, fontWeight: FontWeight.bold)),
                              const SizedBox(width: 8),
                              PopupMenuButton<String>(
                                color: AppColors.cardDarkElevated,
                                icon: const Icon(Icons.more_vert, color: AppColors.textMuted),
                                onSelected: (val) {
                                  if (val == 'full') _updatePayment(p.uid, widget.event.price);
                                  if (val == 'partial') _showPartialDialog(p.uid, paid);
                                  if (val == 'reset') _updatePayment(p.uid, 0);
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(value: 'full', child: Text('Marquer comme PAYÉ')),
                                  const PopupMenuItem(value: 'partial', child: Text('Saisir Acompte')),
                                  const PopupMenuItem(value: 'reset', child: Text('Réinitialiser')),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _updatePayment(String userId, double amount) async {
    try {
      await _supabase.from('event_payments').upsert({
        'event_id': widget.event.id,
        'user_id': userId,
        'amount_paid': amount,
        'total_amount': widget.event.price,
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'event_id,user_id');
      
      if (mounted) {
        setState(() {}); // Force le rafraîchissement local
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Paiement enregistré ! ✅'), backgroundColor: AppColors.success)
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: AppColors.danger)
        );
      }
      rethrow;
    }
  }

  void _showPartialDialog(String userId, double currentPaid) {
    final c = TextEditingController(text: currentPaid.toString());
    bool isSaving = false;

    showDialog(context: context, builder: (context) => StatefulBuilder(builder: (context, st) => AlertDialog(
      backgroundColor: AppColors.cardDark,
      title: const Text('Saisir l\'acompte'),
      content: TextField(
        controller: c, 
        keyboardType: TextInputType.number, 
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Montant versé', suffixText: 'TND'),
      ),
      actions: [
        TextButton(onPressed: isSaving ? null : () => Navigator.pop(context), child: const Text('Annuler')),
        ElevatedButton(
          onPressed: isSaving ? null : () async {
            st(() => isSaving = true);
            try {
              await _updatePayment(userId, double.tryParse(c.text) ?? 0);
              if (context.mounted) Navigator.pop(context);
            } catch (e) {
              st(() => isSaving = false);
            }
          }, 
          child: isSaving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Valider'),
        ),
      ],
    )));
  }
}
