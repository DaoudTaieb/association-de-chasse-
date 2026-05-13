import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/theme.dart';
import '../../models/app_user_model.dart';
import '../../services/auth_service.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  final AuthService _authService = AuthService();
  String _searchQuery = '';
  String _selectedFilter = 'Tous';
  final _filters = ['Tous', 'Chef', 'Membres'];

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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  _buildSearchBar(),
                  _buildFilters(),
                  Expanded(child: _buildMembersList(groupId, userSnap.data)),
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
      child: Text('Membres', style: Theme.of(context).textTheme.displayMedium),
    ).animate().fadeIn(duration: 500.ms);
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: TextField(
        onChanged: (v) => setState(() => _searchQuery = v),
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: 'Rechercher un membre...',
          prefixIcon: const Icon(BoxIcons.bx_search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(icon: const Icon(Icons.clear_rounded), onPressed: () => setState(() => _searchQuery = ''))
              : null,
        ),
      ),
    ).animate().fadeIn(duration: 500.ms, delay: 100.ms);
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _filters.length,
        itemBuilder: (context, i) {
          final isSelected = _filters[i] == _selectedFilter;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = _filters[i]),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.cardDark,
                borderRadius: BorderRadius.circular(10),
                border: isSelected ? null : Border.all(color: AppColors.cardDarkElevated),
              ),
              child: Text(_filters[i], style: TextStyle(fontSize: 13, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500, color: isSelected ? Colors.white : AppColors.textMuted)),
            ),
          );
        },
      ),
    ).animate().fadeIn(duration: 500.ms, delay: 200.ms);
  }

  Widget _buildMembersList(String groupId, AppUser? currentUser) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Supabase.instance.client
          .from('profiles')
          .stream(primaryKey: ['id'])
          .map((data) => data
              .where((row) =>
                  row['group_id'] == groupId &&
                  row['status'] == 'approved')
              .toList()),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Erreur : ${snapshot.error}', style: const TextStyle(color: AppColors.danger, fontSize: 12)));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data ?? [];
        
        var members = docs.where((m) {
          final fullName = '${m['first_name'] ?? ''} ${m['last_name'] ?? ''}'.toLowerCase();
          final role = m['role'] ?? 'member';
          if (_searchQuery.isNotEmpty && !fullName.contains(_searchQuery.toLowerCase())) return false;
          if (_selectedFilter == 'Chef' && role != 'admin' && role != 'superAdmin') return false;
          if (_selectedFilter == 'Membres' && role != 'member') return false;
          return true;
        }).toList();

        if (members.isEmpty) {
          return const Center(child: Text('Aucun membre trouvé', style: TextStyle(color: AppColors.textMuted)));
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
          itemCount: members.length,
          itemBuilder: (context, i) => _buildMemberCard(context, members[i], i, currentUser),
        );
      },
    );
  }

  Widget _buildMemberCard(BuildContext context, Map<String, dynamic> m, int index, AppUser? currentUser) {
    final firstName = m['first_name'] ?? '';
    final lastName = m['last_name'] ?? '';
    final initials = '${firstName.isNotEmpty ? firstName[0] : ''}${lastName.isNotEmpty ? lastName[0] : ''}'.toUpperCase();
    final role = m['role'] ?? 'member';
    final isMe = m['id'] == currentUser?.uid;
    final isChef = role == 'admin' || role == 'superAdmin';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: AppColors.cardDark, borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isChef ? AppColors.secondary : AppColors.primary,
          child: Text(initials, style: TextStyle(color: isChef ? Colors.black : Colors.white)),
        ),
        title: Text('$firstName $lastName', style: const TextStyle(color: Colors.white)),
        subtitle: Text(role == 'superAdmin' ? 'Super Admin' : (role == 'admin' ? 'Chef' : 'Membre'), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        trailing: (currentUser?.isSuperAdmin == true && !isMe) 
          ? PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: AppColors.textMuted),
              color: AppColors.cardDarkElevated,
              onSelected: (val) {
                if (val == 'delete') _removeMember(m);
                if (val == 'group') _changeGroup(m);
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'group', child: Row(children: [Icon(Icons.swap_horiz_rounded, size: 18, color: Colors.white), SizedBox(width: 10), Text('Changer de groupe')])),
                const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.person_remove_rounded, size: 18, color: AppColors.danger), SizedBox(width: 10), Text('Supprimer', style: TextStyle(color: AppColors.danger))])),
              ],
            )
          : null,
      ),
    ).animate().fadeIn(duration: 400.ms, delay: Duration(milliseconds: 100 + index * 50));
  }

  void _removeMember(Map<String, dynamic> member) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: const Text('Supprimer ?', style: TextStyle(color: Colors.white)),
        content: Text('Retirer ${member['first_name']} du groupe ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirmer', style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );

    if (confirm == true) {
      await Supabase.instance.client.from('profiles').update({'group_id': null, 'status': 'pending'}).eq('id', member['id']);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Membre retiré')));
    }
  }

  void _changeGroup(Map<String, dynamic> member) async {
    final groups = await Supabase.instance.client.from('groups').select();
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: const Text('Changer de groupe', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: groups.length,
            itemBuilder: (context, i) => ListTile(
              title: Text(groups[i]['name'], style: const TextStyle(color: Colors.white)),
              onTap: () async {
                await Supabase.instance.client.from('profiles').update({'group_id': groups[i]['id']}).eq('id', member['id']);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Groupe mis à jour')));
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}
