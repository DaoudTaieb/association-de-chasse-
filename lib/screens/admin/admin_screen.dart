import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/theme.dart';
import '../../models/app_user_model.dart';
import '../../models/event_model.dart';
import '../../models/news_model.dart';
import '../../models/lesson_model.dart';
import '../../models/reclamation_model.dart';
import '../../models/group_model.dart';
import '../../models/notification_model.dart';
import '../../services/auth_service.dart';
import '../../services/group_service.dart';
import '../../services/hunting_service.dart';
import '../../services/news_service.dart';
import '../../services/notification_service.dart';
import '../../services/settings_service.dart';
import '../../services/lesson_service.dart';
import '../../services/reclamation_service.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final GroupService _groupService = GroupService();
  final HuntingService _huntingService = HuntingService();
  final NewsService _newsService = NewsService();
  final NotificationService _notificationService = NotificationService();
  final SettingsService _settingsService = SettingsService();
  final LessonService _lessonService = LessonService();
  final ReclamationService _reclamationService = ReclamationService();
  final ImagePicker _picker = ImagePicker();
  
  TabController? _tabController;
  String? _filterGouvernorat;
  int _activeTabIndex = 0;

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _authService.appUserStream(),
      builder: (context, userSnapshot) {
        final currentUser = userSnapshot.data;
        if (currentUser == null) return const Center(child: CircularProgressIndicator());

        final isSuperAdmin = currentUser.role == UserRole.superAdmin;
        final isChef = currentUser.role == UserRole.admin;
        final tabsCount = isSuperAdmin ? 9 : (isChef ? 7 : 5);
        
        // Initialiser le TabController si nécessaire
        if (_tabController == null || _tabController!.length != tabsCount) {
          _tabController = TabController(length: tabsCount, vsync: this);
          _tabController!.addListener(() {
            if (mounted) setState(() => _activeTabIndex = _tabController!.index);
          });
        }

        _filterGouvernorat ??= isSuperAdmin ? 'Tous' : currentUser.gouvernorat;

        return Scaffold(
          appBar: AppBar(
            title: Text(isSuperAdmin ? 'Administration' : 'Chef : ${currentUser.groupName}'),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: AppColors.secondary,
              isScrollable: true,
              tabs: [
                const Tab(text: 'Inscriptions'),
                const Tab(text: 'Membres'),
                const Tab(text: 'Battues'),
                const Tab(text: 'Prélèvements'),
                const Tab(text: 'Actualités'),
                if (isChef || isSuperAdmin) const Tab(text: 'Cours'),
                if (isChef || isSuperAdmin) const Tab(text: 'Réclamations'),
                if (isSuperAdmin) const Tab(text: 'Groupes'),
                if (isSuperAdmin) const Tab(text: 'Paramètres'),
              ],
            ),
          ),
          body: Container(
            decoration: const BoxDecoration(gradient: AppColors.darkGradient),
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildUserList(isPendingOnly: true, filter: _filterGouvernorat!, isSuperAdmin: isSuperAdmin),
                _buildUserList(isPendingOnly: false, filter: _filterGouvernorat!, isSuperAdmin: isSuperAdmin),
                _buildBattueList(currentUser.groupId ?? ''),
                _buildHarvestsList(currentUser.groupId ?? ''),
                _buildAdminNewsList(currentUser.groupId ?? ''),
                if (isChef || isSuperAdmin) _buildAdminLessonsList(currentUser.groupId ?? ''),
                if (isChef || isSuperAdmin) _buildAdminReclamationsList(currentUser.groupId ?? ''),
                if (isSuperAdmin) _buildGroupsList(),
                if (isSuperAdmin) _buildSettingsTab(),
              ],
            ),
          ),
          floatingActionButton: _buildFab(currentUser, isSuperAdmin),
        );
      },
    );
  }

  Widget? _buildFab(AppUser user, bool isSuperAdmin) {
    if (_activeTabIndex == 1) {
      return FloatingActionButton.extended(
        onPressed: () => _showCreateMemberDialog(context, user),
        backgroundColor: AppColors.secondary, heroTag: 'addMember',
        icon: const Icon(Icons.person_add_rounded, color: Colors.black),
        label: const Text('Ajouter Membre', style: TextStyle(color: Colors.black)),
      );
    }
    if (_activeTabIndex == 2) {
      return FloatingActionButton.extended(
        onPressed: () => _showCreateEventDialog(context, user),
        backgroundColor: AppColors.primary, heroTag: 'addBattue',
        icon: const Icon(BoxIcons.bx_calendar_plus),
        label: const Text('Nouvelle Battue'),
      );
    }
    if (_activeTabIndex == 3) {
      return FloatingActionButton.extended(
        onPressed: () => _showCreateHarvestDialog(context, user),
        backgroundColor: AppColors.secondary, heroTag: 'addHarvest',
        icon: const Icon(BoxIcons.bx_target_lock, color: Colors.black),
        label: const Text('Nouveau Prélèvement', style: TextStyle(color: Colors.black)),
      );
    }
    if (_activeTabIndex == 4) {
      return FloatingActionButton.extended(
        onPressed: () => _showCreateNewsDialog(context, user),
        backgroundColor: AppColors.info, heroTag: 'addNews',
        icon: const Icon(BoxIcons.bx_news),
        label: const Text('Publier Info'),
      );
    }
    if (_activeTabIndex == 5 && (isSuperAdmin || user.role == UserRole.admin)) {
      return FloatingActionButton.extended(
        onPressed: () => _showCreateLessonDialog(context, user),
        backgroundColor: AppColors.secondary,
        heroTag: 'addLesson',
        icon: const Icon(BoxIcons.bx_book_open, color: Colors.black),
        label: const Text('Nouveau Cours', style: TextStyle(color: Colors.black)),
      );
    }
    if (_activeTabIndex == 6 && isSuperAdmin) {
      return FloatingActionButton.extended(
        onPressed: () => _showCreateGroupDialog(context),
        backgroundColor: AppColors.secondary,
        heroTag: 'addGroup',
        icon: const Icon(BoxIcons.bx_group, color: Colors.black),
        label: const Text('Créer Groupe', style: TextStyle(color: Colors.black)),
      );
    }
    return null;
  }

  void _showCreateGroupDialog(BuildContext context) {
    final nameController = TextEditingController();
    String gouvernorat = 'Tunis';
    final List<String> gouvernorats = [
      'Tunis', 'Ariana', 'Ben Arous', 'Manouba', 'Nabeul', 'Zaghouan', 'Bizerte', 'Béja', 'Jendouba', 'Le Kef', 'Siliana', 'Kairouan', 'Kassérine', 'Sidi Bouzid', 'Sousse', 'Monastir', 'Mahdia', 'Sfax', 'Gafsa', 'Tozeur', 'Kebili', 'Gabès', 'Médenine', 'Tataouine'
    ];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.cardDark,
          title: const Text('Nouveau Groupe de Chasse'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Nom du groupe',
                  hintText: 'ex: Association Tunis Nord',
                ),
              ),
              const SizedBox(height: 16),
              DropdownButton<String>(
                value: gouvernorat,
                isExpanded: true,
                dropdownColor: AppColors.cardDark,
                items: gouvernorats.map((g) => DropdownMenuItem(
                  value: g,
                  child: Text(g, style: const TextStyle(color: Colors.white)),
                )).toList(),
                onChanged: (v) => setDialogState(() => gouvernorat = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.isNotEmpty) {
                  await _groupService.createGroup(nameController.text, gouvernorat);
                  if (context.mounted) Navigator.pop(context);
                }
              },
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBattueList(String groupId) {
    return StreamBuilder<List<HuntingEvent>>(
      stream: _huntingService.getEvents(groupId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final events = snapshot.data!;
        if (events.isEmpty) return const Center(child: Text('Aucune battue', style: TextStyle(color: AppColors.textMuted)));
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: events.length,
          itemBuilder: (context, i) => Card(
            color: AppColors.cardDark,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(events[i].title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), 
              subtitle: Text('${DateFormat('dd/MM').format(events[i].date)} • ${events[i].location}', style: const TextStyle(color: AppColors.textMuted)), 
              trailing: IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.danger), onPressed: () => _huntingService.deleteEvent(events[i].id))
            ),
          ),
        );
      },
    );
  }

  Widget _buildHarvestsList(String groupId) {
    return StreamBuilder<List<dynamic>>(
      stream: Supabase.instance.client.from('harvests').stream(primaryKey: ['id']).eq('group_id', groupId).order('date'),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final harvests = snapshot.data!;
        if (harvests.isEmpty) return const Center(child: Text('Aucun prélèvement', style: TextStyle(color: AppColors.textMuted)));
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: harvests.length,
          itemBuilder: (context, i) {
            final h = harvests[i];
            return Card(
              color: AppColors.cardDark,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(BoxIcons.bx_target_lock, color: AppColors.secondary),
                title: Text('${h['species']} (${h['weight']}kg)', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: Text('${h['hunter_name']} • ${DateFormat('dd/MM').format(DateTime.parse(h['date']))}', style: const TextStyle(color: AppColors.textMuted)),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.danger), 
                  onPressed: () async {
                    await Supabase.instance.client.from('harvests').delete().eq('id', h['id']);
                  }
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showCreateHarvestDialog(BuildContext context, AppUser user) {
    final s = TextEditingController(); final w = TextEditingController(); final h = TextEditingController();
    showDialog(context: context, builder: (context) => AlertDialog(
      backgroundColor: AppColors.cardDark, title: const Text('Nouveau Prélèvement'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: s, decoration: const InputDecoration(hintText: 'Espèce (ex: Sanglier)')),
        TextField(controller: w, decoration: const InputDecoration(hintText: 'Poids (kg)'), keyboardType: TextInputType.number),
        TextField(controller: h, decoration: const InputDecoration(hintText: 'Nom du chasseur')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        ElevatedButton(onPressed: () async {
          if (s.text.isNotEmpty) {
            await Supabase.instance.client.from('harvests').insert({
              'id': DateTime.now().millisecondsSinceEpoch.toString(),
              'species': s.text,
              'weight': double.tryParse(w.text) ?? 0,
              'hunter_name': h.text,
              'group_id': user.groupId,
              'location': user.gouvernorat,
              'date': DateTime.now().toIso8601String(),
            });
            if (context.mounted) Navigator.pop(context);
          }
        }, child: const Text('Enregistrer')),
      ],
    ));
  }

  Widget _buildAdminNewsList(String groupId) {
    return StreamBuilder<List<NewsArticle>>(
      stream: _newsService.getNews(groupId),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Erreur: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final articles = snapshot.data!;
        if (articles.isEmpty) return const Center(child: Text('Aucune actualité', style: TextStyle(color: AppColors.textMuted)));
        
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: articles.length,
          itemBuilder: (context, i) {
            final art = articles[i];
            return Card(
              color: AppColors.cardDark,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                title: Text(art.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: Text('${art.category} • ${art.authorName}', style: const TextStyle(color: AppColors.textMuted)),
                leading: art.imageUrl != null 
                  ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(art.imageUrl!, width: 50, height: 50, fit: BoxFit.cover))
                  : const Icon(Icons.newspaper, color: AppColors.primary),
                onTap: () {
                  // Afficher le contenu
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: AppColors.cardDark,
                      title: Text(art.title, style: const TextStyle(color: Colors.white)),
                      content: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (art.imageUrl != null) Image.network(art.imageUrl!),
                            const SizedBox(height: 12),
                            Text(art.content, style: const TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
                      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer'))],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  void _showCreateNewsDialog(BuildContext context, AppUser user) {
    final t = TextEditingController(); final c = TextEditingController(); String cat = 'Annonce'; Uint8List? imgBytes; bool up = false;
    showDialog(context: context, builder: (context) => StatefulBuilder(builder: (context, st) => AlertDialog(
      backgroundColor: AppColors.cardDark, title: const Text('Publier une actualité'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButton<String>(value: cat, isExpanded: true, dropdownColor: AppColors.cardDark, items: ['Annonce', 'Résultats', 'Officiel', 'Important'].map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(color: Colors.white)))).toList(), onChanged: (v) => st(() => cat = v!)),
        TextField(controller: t, decoration: const InputDecoration(hintText: 'Titre')),
        TextField(controller: c, maxLines: 3, decoration: const InputDecoration(hintText: 'Contenu')),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () async { 
            final i = await _picker.pickImage(source: ImageSource.gallery); 
            if (i != null) {
              final bytes = await i.readAsBytes();
              st(() => imgBytes = bytes);
            } 
          }, 
          child: Container(
            height: 100, width: double.infinity, 
            decoration: BoxDecoration(color: AppColors.backgroundDark, borderRadius: BorderRadius.circular(12)), 
            child: imgBytes != null 
              ? Image.memory(imgBytes!, fit: BoxFit.cover) 
              : const Icon(Icons.add_a_photo, color: AppColors.textMuted)
          )
        ),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        ElevatedButton(onPressed: up ? null : () async {
          if (t.text.isNotEmpty) {
            st(() => up = true);
            final id = DateTime.now().millisecondsSinceEpoch.toString();
            String? url; if (imgBytes != null) url = await _newsService.uploadNewsImage(imgBytes!, id);
            final art = NewsArticle(id: id, title: t.text, excerpt: t.text, content: c.text, authorName: user.fullName, authorId: user.uid, date: DateTime.now(), category: cat, imageUrl: url);
            await _newsService.createNews(art, user.groupId!);
            
            // NOTIFICATION
            await _notificationService.notifyGroup(groupId: user.groupId!, title: 'Nouvelle actualité 📢', body: t.text, type: NotificationType.news, relatedId: id);
            
            if (context.mounted) Navigator.pop(context);
          }
        }, child: up ? const CircularProgressIndicator() : const Text('Publier')),
      ],
    )));
  }

  void _showCreateEventDialog(BuildContext context, AppUser chef) {
    final t = TextEditingController(); 
    final l = TextEditingController(); 
    final p = TextEditingController(text: '0');
    DateTime d = DateTime.now().add(const Duration(days: 1));
    List<String> selectedMembers = [];
    String memberSearch = '';
    bool isFree = true;

    showDialog(context: context, builder: (context) => StatefulBuilder(builder: (context, st) => AlertDialog(
      backgroundColor: AppColors.cardDark, title: const Text('Nouvelle Battue'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: t, decoration: const InputDecoration(hintText: 'Titre')),
            TextField(controller: l, decoration: const InputDecoration(hintText: 'Lieu')),
            const SizedBox(height: 12),
            
            // PRIX ET GRATUITÉ
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: p,
                    enabled: !isFree,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: isFree ? AppColors.textMuted : Colors.white),
                    decoration: const InputDecoration(labelText: 'Prix (TND)', hintText: '0'),
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  children: [
                    const Text('Gratuit', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                    Switch(
                      value: isFree, 
                      onChanged: (v) => st(() {
                        isFree = v;
                        if (v) p.text = '0';
                      }),
                      activeColor: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(DateFormat('dd/MM HH:mm').format(d), style: const TextStyle(color: Colors.white)), 
              trailing: const Icon(Icons.calendar_month, color: AppColors.primary), 
              onTap: () async {
                final dt = await showDatePicker(context: context, initialDate: d, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
                if (dt != null) { final tm = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(d)); if (tm != null) st(() => d = DateTime(dt.year, dt.month, dt.day, tm.hour, tm.minute)); }
              }
            ),
            const Divider(color: AppColors.cardDarkElevated),
            
            // BARRE DE RECHERCHE + TOUT SÉLECTIONNER
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => st(() => memberSearch = v),
                    style: const TextStyle(fontSize: 12),
                    decoration: const InputDecoration(hintText: 'Chercher un membre...', prefixIcon: Icon(Icons.search, size: 16), contentPadding: EdgeInsets.zero),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final users = await _authService.getAllUsers().first;
                    final groupMembers = users.where((u) => u.groupId == chef.groupId && u.status == AccountStatus.approved).map((u) => u.uid).toList();
                    st(() {
                      if (selectedMembers.length == groupMembers.length) selectedMembers.clear();
                      else selectedMembers = groupMembers;
                    });
                  }, 
                  child: Text(selectedMembers.isEmpty ? 'Tous' : 'Aucun', style: const TextStyle(fontSize: 12))
                ),
              ],
            ),
            
            const SizedBox(height: 8),
            Container(
              height: 250, // Hauteur fixe pour la liste
              decoration: BoxDecoration(
                color: AppColors.backgroundDark.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Scrollbar(
                thumbVisibility: true,
                child: FutureBuilder<List<AppUser>>(
                  future: _authService.getAllUsers().first.then((users) => users.where((u) => 
                    u.groupId == chef.groupId && 
                    u.status == AccountStatus.approved &&
                    u.fullName.toLowerCase().contains(memberSearch.toLowerCase())
                  ).toList()),
                  builder: (context, snap) {
                    if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                    final members = snap.data!;
                    if (members.isEmpty) return const Center(child: Text('Aucun membre trouvé', style: TextStyle(color: AppColors.textMuted, fontSize: 12)));
                    
                    return ListView.builder(
                      shrinkWrap: true,
                      itemCount: members.length,
                      itemBuilder: (context, i) {
                        final m = members[i];
                        return CheckboxListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                          title: Text(m.fullName, style: const TextStyle(color: Colors.white, fontSize: 14)),
                          value: selectedMembers.contains(m.uid),
                          activeColor: AppColors.primary,
                          onChanged: (v) => st(() {
                            if (v == true) selectedMembers.add(m.uid);
                            else selectedMembers.remove(m.uid);
                          }),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        ElevatedButton(onPressed: () async {
          if (t.text.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez saisir un titre !'), backgroundColor: AppColors.danger));
            return;
          }
          
          try {
            final id = DateTime.now().millisecondsSinceEpoch.toString();
            final ev = HuntingEvent(
              id: id, 
              title: t.text, 
              description: '', 
              date: d, 
              location: l.text, 
              groupId: chef.groupId!, 
              createdBy: chef.uid,
              participants: selectedMembers,
              price: double.tryParse(p.text) ?? 0.0,
            );
            
            await _huntingService.createEvent(ev);
            
            // NOTIFICATION pour les sélectionnés uniquement
            final priceInfo = isFree ? 'GRATUIT' : '${p.text} TND';
            await _notificationService.notifyGroup(
              groupId: chef.groupId!, 
              title: 'Vous êtes convoqué à une battue ! 🏹', 
              body: '${t.text} (${priceInfo}) le ${DateFormat('dd/MM').format(d)} à ${l.text}', 
              type: NotificationType.battue, 
              relatedId: id
            );
            
            if (context.mounted) Navigator.pop(context);
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e'), backgroundColor: AppColors.danger));
            }
          }
        }, child: const Text('Créer la sortie')),
      ],
    )));
  }

  void _showCreateMemberDialog(BuildContext context, AppUser chef) {
    final f = TextEditingController(); final l = TextEditingController(); final e = TextEditingController(); final p = TextEditingController();
    showDialog(context: context, builder: (context) => AlertDialog(backgroundColor: AppColors.cardDark, title: const Text('Nouveau Membre'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: f, decoration: const InputDecoration(hintText: 'Prénom')), TextField(controller: l, decoration: const InputDecoration(hintText: 'Nom')), TextField(controller: e, decoration: const InputDecoration(hintText: 'Email')), TextField(controller: p, decoration: const InputDecoration(hintText: 'Téléphone'))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')), ElevatedButton(onPressed: () async {
      final nu = await _authService.signUpWithEmail(email: e.text, password: 'chasse123', firstName: f.text, lastName: l.text, phone: p.text, gouvernorat: chef.gouvernorat, groupId: chef.groupId, groupName: chef.groupName);
      await _authService.approveUser(nu.uid); Navigator.pop(context);
    }, child: const Text('Ajouter'))]));
  }

  Widget _buildUserList({required bool isPendingOnly, required String filter, required bool isSuperAdmin}) {
    return StreamBuilder<List<AppUser>>(
      stream: filter == 'Tous' ? _authService.getAllUsers() : _authService.getUsersByGouvernorat(filter),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        var us = snapshot.data!;
        
        // FILTRAGE PROPRE :
        if (isPendingOnly) {
          // Uniquement ceux en attente
          us = us.where((u) => u.status == AccountStatus.pending).toList();
        } else {
          // Uniquement ceux déjà validés
          us = us.where((u) => u.status == AccountStatus.approved).toList();
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: us.length,
          itemBuilder: (context, i) => _buildUserCard(us[i], isSuperAdmin),
        );
      },
    );
  }

  Widget _buildUserCard(AppUser u, bool isa) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(child: Text(u.initials)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u.fullName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                Text(u.role.name, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
          if (u.status == AccountStatus.pending) ...[
            IconButton(
              icon: const Icon(Icons.check_circle_outline, color: AppColors.success),
              onPressed: () async {
                await _authService.approveUser(u.uid);
              },
            ),
            IconButton(
              icon: const Icon(Icons.cancel_outlined, color: AppColors.danger),
              onPressed: () async {
                await _authService.rejectUser(u.uid);
              },
            ),
          ] else ...[
            _buildStatusBadge(u.status),
            if (u.uid != Supabase.instance.client.auth.currentUser?.id)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: AppColors.textMuted),
                color: AppColors.cardDarkElevated,
                onSelected: (val) {
                  if (val == 'delete') _removeMember(u);
                  if (val == 'group') _changeGroup(u);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'group', child: Row(children: [Icon(Icons.swap_horiz_rounded, size: 18, color: Colors.white), SizedBox(width: 10), Text('Changer de groupe', style: TextStyle(color: Colors.white))])),
                  const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.person_remove_rounded, size: 18, color: AppColors.danger), SizedBox(width: 10), Text('Supprimer du groupe', style: TextStyle(color: AppColors.danger))])),
                ],
              ),
          ],
        ],
      ),
    );
  }

  void _removeMember(AppUser user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: const Text('Supprimer le membre ?', style: TextStyle(color: Colors.white)),
        content: Text('Voulez-vous retirer ${user.firstName} du groupe ?', style: const TextStyle(color: AppColors.textMuted)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer', style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );

    if (confirm == true) {
      await Supabase.instance.client.from('profiles').update({'group_id': null, 'status': AccountStatus.pending.name}).eq('id', user.uid);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Membre retiré du groupe')));
    }
  }

  void _changeGroup(AppUser user) async {
    final groups = await _groupService.getGroups().first;
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: const Text('Transférer vers un groupe', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: groups.length,
            itemBuilder: (context, i) {
              final g = groups[i];
              return ListTile(
                title: Text(g.name, style: const TextStyle(color: Colors.white)),
                onTap: () async {
                  await Supabase.instance.client.from('profiles').update({'group_id': g.id, 'group_name': g.name}).eq('id', user.uid);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Membre transféré vers ${g.name}')));
                  }
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(AccountStatus s) {
    Color c = s == AccountStatus.approved ? AppColors.success : (s == AccountStatus.pending ? AppColors.warning : AppColors.danger);
    return Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: c.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)), child: Text(s.name.toUpperCase(), style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.bold)));
  }

  Widget _buildGroupsList() {
    return StreamBuilder<List<HuntingGroup>>(
      stream: _groupService.getGroups(),
      builder: (context, sn) {
        // Toujours afficher le bouton de création, même en cas d'erreur
        final groups = sn.data ?? [];
        final hasError = sn.hasError;

        return Column(
          children: [
            // Bouton de création toujours visible en haut
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _showCreateGroupDialog(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Créer un nouveau groupe', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
            ),
            if (hasError)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Erreur: ${sn.error}', style: const TextStyle(color: AppColors.danger)),
              ),
            if (!sn.hasData && !hasError)
              const Center(child: CircularProgressIndicator()),
            if (groups.isEmpty && sn.hasData)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text('Aucun groupe pour le moment.', style: TextStyle(color: AppColors.textMuted)),
              ),
            if (groups.isNotEmpty)
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: groups.length,
                  itemBuilder: (context, i) {
                    final g = groups[i];
                    return ListTile(
                      title: Text(g.name, style: const TextStyle(color: Colors.white)),
                      subtitle: Text(g.gouvernorat, style: const TextStyle(color: AppColors.textMuted)),
                      trailing: g.chefUid == null
                        ? ElevatedButton(onPressed: () => _showAddChefDialog(context, g), child: const Text('Add Chef'))
                        : Text(g.chefName ?? 'Chef', style: const TextStyle(color: Colors.white70)),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  void _showAddChefDialog(BuildContext context, HuntingGroup g) {
    final firstNameCtrl = TextEditingController();
    final lastNameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.cardDark,
          title: Text('Assigner un chef à "${g.name}"', style: const TextStyle(fontSize: 18)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: firstNameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Prénom', hintText: 'ex: Mohamed'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: lastNameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Nom', hintText: 'ex: Ben Ali'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: emailCtrl,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email', hintText: 'ex: chef@email.com'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: passwordCtrl,
                  style: const TextStyle(color: Colors.white),
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Mot de passe', hintText: 'Min. 6 caractères'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: isLoading ? null : () async {
                if (emailCtrl.text.isEmpty || passwordCtrl.text.isEmpty) return;
                setDialogState(() => isLoading = true);
                try {
                  final ch = await _authService.signUpWithEmail(
                    email: emailCtrl.text,
                    password: passwordCtrl.text,
                    firstName: firstNameCtrl.text,
                    lastName: lastNameCtrl.text,
                    phone: 'N/A',
                    gouvernorat: g.gouvernorat,
                    groupId: g.id,
                    groupName: g.name,
                  );
                  await _authService.approveUser(ch.uid);
                  await _groupService.assignChef(g.id, ch.uid, ch.fullName);
                  if (context.mounted) Navigator.pop(context);
                } catch (e) {
                  setDialogState(() => isLoading = false);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.danger),
                    );
                  }
                }
              },
              child: isLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Créer le chef'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTab() {
    final versionController = TextEditingController();

    return FutureBuilder<String>(
      future: _settingsService.getAppVersion(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final currentVersion = snapshot.data ?? '1.0.0';
        versionController.text = currentVersion;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Paramètres de l\'application',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            Card(
              color: AppColors.cardDark,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(BoxIcons.bx_info_circle, color: AppColors.secondary),
                        SizedBox(width: 12),
                        Text(
                          'Version de l\'application',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Ce numéro sera affiché aux utilisateurs pour les informer des mises à jour.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: versionController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Numéro de version',
                        hintText: 'ex: 1.2.5',
                        prefixIcon: Icon(BoxIcons.bx_code_block),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (versionController.text.isNotEmpty) {
                            await _settingsService.updateAppVersion(versionController.text);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Version mise à jour avec succès !'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Enregistrer les modifications'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAdminLessonsList(String groupId) {
    return StreamBuilder<List<Lesson>>(
      stream: _lessonService.getLessons(groupId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final lessons = snapshot.data!;
        if (lessons.isEmpty) return const Center(child: Text('Aucun cours disponible', style: TextStyle(color: AppColors.textMuted)));
        
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: lessons.length,
          itemBuilder: (context, i) {
            final l = lessons[i];
            return Card(
              color: AppColors.cardDark,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                title: Text(l.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: Text('${l.category} • ${DateFormat('dd/MM/yyyy').format(l.createdAt)}'),
                leading: l.imageUrl != null 
                  ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(l.imageUrl!, width: 50, height: 50, fit: BoxFit.cover))
                  : const Icon(BoxIcons.bx_book_open, color: AppColors.primary),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                  onPressed: () => _lessonService.deleteLesson(l.id),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showCreateLessonDialog(BuildContext context, AppUser user) {
    final t = TextEditingController(); 
    final c = TextEditingController(); 
    final v = TextEditingController();
    String cat = 'Chasse'; 
    Uint8List? imgBytes; 
    bool isLoading = false;

    showDialog(
      context: context, 
      builder: (context) => StatefulBuilder(
        builder: (context, st) => AlertDialog(
          backgroundColor: AppColors.cardDark, 
          title: const Text('Publier un cours'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min, 
              children: [
                DropdownButton<String>(
                  value: cat, 
                  isExpanded: true, 
                  dropdownColor: AppColors.cardDark, 
                  items: ['Chasse', 'Tir', 'Sécurité', 'Législation', 'Nature'].map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(color: Colors.white)))).toList(), 
                  onChanged: (v) => st(() => cat = v!)
                ),
                TextField(controller: t, decoration: const InputDecoration(hintText: 'Titre du cours')),
                TextField(controller: c, maxLines: 4, decoration: const InputDecoration(hintText: 'Contenu / Description')),
                TextField(controller: v, decoration: const InputDecoration(hintText: 'URL Vidéo (optionnel)')),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () async { 
                    final i = await _picker.pickImage(source: ImageSource.gallery); 
                    if (i != null) {
                      final bytes = await i.readAsBytes();
                      st(() => imgBytes = bytes);
                    } 
                  }, 
                  child: Container(
                    height: 100, width: double.infinity, 
                    decoration: BoxDecoration(color: AppColors.backgroundDark, borderRadius: BorderRadius.circular(12)), 
                    child: imgBytes != null 
                      ? Image.memory(imgBytes!, fit: BoxFit.cover) 
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo, color: AppColors.textMuted),
                            Text('Ajouter une image', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                          ],
                        )
                  )
                ),
              ]
            )
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: isLoading ? null : () async {
                if (t.text.isEmpty || c.text.isEmpty) return;
                st(() => isLoading = true);
                
                String? imgUrl;
                if (imgBytes != null) {
                  final fileName = 'lesson_${DateTime.now().millisecondsSinceEpoch}.jpg';
                  imgUrl = await _lessonService.uploadLessonMedia(imgBytes!, fileName, 'image');
                }

                final lesson = Lesson(
                  id: '', 
                  title: t.text,
                  content: c.text,
                  imageUrl: imgUrl,
                  videoUrl: v.text.isEmpty ? null : v.text,
                  category: cat,
                  authorId: user.uid,
                  groupId: user.groupId!,
                  createdAt: DateTime.now(),
                );

                await _lessonService.createLesson(lesson);
                
                // Notification
                await _notificationService.notifyGroup(
                  groupId: user.groupId!, 
                  title: 'Nouveau cours disponible 📚', 
                  body: '${t.text} (${cat})', 
                  type: NotificationType.news
                );
                
                if (context.mounted) Navigator.pop(context);
              }, 
              child: isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Publier')
            ),
          ],
        )
      )
    );
  }

  Widget _buildAdminReclamationsList(String groupId) {
    return StreamBuilder<List<Reclamation>>(
      stream: _reclamationService.getGroupReclamations(groupId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final recs = snapshot.data!;
        if (recs.isEmpty) return const Center(child: Text('Aucune réclamation', style: TextStyle(color: AppColors.textMuted)));
        
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: recs.length,
          itemBuilder: (context, i) {
            final r = recs[i];
            Color priorityColor = r.priority == ReclamationPriority.high ? AppColors.danger : (r.priority == ReclamationPriority.medium ? AppColors.warning : AppColors.success);
            
            return Card(
              color: AppColors.cardDark,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ExpansionTile(
                leading: Icon(Icons.report_problem_outlined, color: priorityColor),
                title: Text(r.subject, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: Text('De: ${r.userName} • ${DateFormat('dd/MM HH:mm').format(r.createdAt)}', style: const TextStyle(fontSize: 12)),
                trailing: _buildReclamationStatusBadge(r.status),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Description:', style: TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(r.description, style: const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (r.status != ReclamationStatus.resolved)
                              TextButton.icon(
                                icon: const Icon(Icons.check_circle_outline, size: 18),
                                label: const Text('Marquer comme résolu'),
                                onPressed: () => _reclamationService.updateStatus(r.id, ReclamationStatus.resolved),
                              ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20),
                              onPressed: () => _reclamationService.deleteReclamation(r.id),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReclamationStatusBadge(ReclamationStatus s) {
    Color c = s == ReclamationStatus.resolved ? AppColors.success : (s == ReclamationStatus.open ? AppColors.danger : AppColors.warning);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(s.name.toUpperCase(), style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
