import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/theme.dart';
import '../../models/app_user_model.dart';
import '../../services/auth_service.dart';
import '../../services/hunting_service.dart';
import '../../services/reclamation_service.dart';
import '../../services/settings_service.dart';
import '../../models/reclamation_model.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final HuntingService _huntingService = HuntingService();
  final ReclamationService _reclamationService = ReclamationService();
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512, maxHeight: 512, imageQuality: 75,
      );
      if (image != null) {
        setState(() => _isUploading = true);
        final bytes = await image.readAsBytes();
        await _authService.updateProfileImage(bytes);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo mise à jour !')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e'), backgroundColor: AppColors.danger));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _editPersonalInfo(AppUser user) {
    final f = TextEditingController(text: user.firstName);
    final l = TextEditingController(text: user.lastName);
    final p = TextEditingController(text: user.phone);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: const Text('Modifier mes infos', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: f, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Prénom')),
            const SizedBox(height: 8),
            TextField(controller: l, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Nom')),
            const SizedBox(height: 8),
            TextField(controller: p, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Téléphone')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              await _authService.updateUserInfo(user.uid, {
                'firstName': f.text,
                'lastName': l.text,
                'phone': p.text,
              });
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  void _editLicense(AppUser user) {
    final c = TextEditingController(text: user.licenseNumber);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: const Text('Permis de chasse', style: TextStyle(color: Colors.white)),
        content: TextField(controller: c, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'N° de permis')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              await _authService.updateUserInfo(user.uid, {'licenseNumber': c.text});
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );
  }

  void _editCotisation(AppUser user) {
    final c = TextEditingController(text: user.cotisationStatus);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: const Text('Statut Cotisation', style: TextStyle(color: Colors.white)),
        content: TextField(controller: c, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'ex: À jour, En retard')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              await _authService.updateUserInfo(user.uid, {'cotisation_status': c.text});
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );
  }

  void _editAssurance(AppUser user) {
    final c = TextEditingController(text: user.assuranceStatus);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: const Text('Validité Assurance', style: TextStyle(color: Colors.white)),
        content: TextField(controller: c, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'ex: 2025-2026')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              await _authService.updateUserInfo(user.uid, {'assurance_status': c.text});
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );
  }

  void _toggleNotifications() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notifications mises à jour')));
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: const Text('Choisir la langue', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: const Text('Français', style: TextStyle(color: Colors.white)), leading: const Icon(Icons.language, color: AppColors.secondary), onTap: () => Navigator.pop(context)),
            ListTile(title: const Text('العربية', style: TextStyle(color: Colors.white)), leading: const Icon(Icons.language, color: AppColors.secondary), onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }

  void _toggleTheme() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Le mode sombre est activé par défaut')));
  }

  void _showReclamationDialog(AppUser user) {
    final s = TextEditingController();
    final d = TextEditingController();
    ReclamationPriority p = ReclamationPriority.medium;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, st) => AlertDialog(
          backgroundColor: AppColors.cardDark,
          title: const Text('Signaler un problème', style: TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButton<ReclamationPriority>(
                  value: p,
                  isExpanded: true,
                  dropdownColor: AppColors.cardDark,
                  items: ReclamationPriority.values.map((v) => DropdownMenuItem(value: v, child: Text(v.name.toUpperCase(), style: const TextStyle(color: Colors.white)))).toList(),
                  onChanged: (v) => st(() => p = v!),
                ),
                TextField(controller: s, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Sujet')),
                const SizedBox(height: 8),
                TextField(controller: d, maxLines: 3, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Description du problème')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: () async {
                if (s.text.isNotEmpty && d.text.isNotEmpty) {
                  final rec = Reclamation(
                    id: '',
                    userId: user.uid,
                    userName: user.fullName,
                    subject: s.text,
                    description: d.text,
                    priority: p,
                    groupId: user.groupId!,
                    createdAt: DateTime.now(),
                  );
                  await _reclamationService.submitReclamation(rec);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Réclamation envoyée !'), backgroundColor: AppColors.success));
                  }
                }
              },
              child: const Text('Envoyer'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _authService.appUserStream(),
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null) return const Center(child: CircularProgressIndicator());

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(gradient: AppColors.darkGradient),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                child: Column(
                  children: [
                    _buildProfileHeader(context, user),
                    const SizedBox(height: 24),
                    _buildStatsCards(context, user.groupId ?? '', _huntingService),
                    const SizedBox(height: 24),
                    _buildMenuSection(context, 'Mon Compte', [
                      _MenuItem(Icons.person_outline_rounded, 'Informations personnelles', null, onTap: () => _editPersonalInfo(user)),
                      _MenuItem(Icons.badge_outlined, 'Permis de chasse', user.licenseNumber ?? 'À renseigner', onTap: () => _editLicense(user)),
                      _MenuItem(Icons.payment_rounded, 'Cotisation', user.cotisationStatus ?? 'À jour', onTap: () => user.isSuperAdmin ? _editCotisation(user) : null),
                      _MenuItem(Icons.security_rounded, 'Assurance', user.assuranceStatus ?? '2025-2026', onTap: () => user.isSuperAdmin ? _editAssurance(user) : null),
                    ]),
                    const SizedBox(height: 16),
                    _buildMenuSection(context, 'Paramètres', [
                      _MenuItem(Icons.notifications_outlined, 'Notifications', 'Activées', onTap: () => _toggleNotifications()),
                      _MenuItem(Icons.language_rounded, 'Langue', 'Français', onTap: () => _showLanguageDialog()),
                      _MenuItem(Icons.dark_mode_outlined, 'Thème sombre', 'Activé', onTap: () => _toggleTheme()),
                    ]),
                    const SizedBox(height: 16),
                    _buildMenuSection(context, 'Support', [
                      _MenuItem(Icons.report_problem_outlined, 'Signaler un problème', null, onTap: () => _showReclamationDialog(user)),
                      _MenuItem(Icons.help_outline_rounded, 'Aide & FAQ', null, onTap: () {}),
                    ]),
                    const SizedBox(height: 24),
                    _buildLogoutButton(context, _authService),
                    const SizedBox(height: 32),
                    FutureBuilder<String?>(
                      future: SettingsService().getSetting('app_version'),
                      builder: (context, snapshot) {
                        return Text(
                          'Version ${snapshot.data ?? "1.0.0"}',
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 12, letterSpacing: 1.1),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileHeader(BuildContext context, AppUser user) {
    return Column(
      children: [
        GestureDetector(
          onTap: _isUploading ? null : _pickAndUploadImage,
          child: Stack(
            children: [
              Container(
                width: 100, height: 100,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: AppColors.primaryGradient, border: Border.all(color: AppColors.secondary, width: 3)),
                child: ClipOval(
                  child: _isUploading 
                    ? const Center(child: CircularProgressIndicator(color: Colors.white))
                    : (user.profileImageUrl != null)
                      ? CachedNetworkImage(imageUrl: user.profileImageUrl!, fit: BoxFit.cover)
                      : Center(child: Text(user.initials, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white))),
                ),
              ),
              Positioned(bottom: 0, right: 0, child: Container(width: 32, height: 32, decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.secondary, border: Border.all(color: AppColors.backgroundDark, width: 3)), child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.black))),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(user.fullName, style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 4),
        Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)), child: Text(user.role.name == 'admin' ? 'Chef de groupe' : (user.role.name == 'superAdmin' ? 'Super Admin' : 'Membre'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.secondary))),
        const SizedBox(height: 6),
        Text(user.groupName ?? 'Aucun groupe', style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _buildStatsCards(BuildContext context, String groupId, HuntingService hs) {
    return Row(
      children: [
        Expanded(child: _buildStatItem(context, 'Membres', hs.getMemberCount(groupId))),
        const SizedBox(width: 12),
        Expanded(child: _buildStatItem(context, 'Prélèvements', hs.getHarvestCount(groupId))),
        const SizedBox(width: 12),
        Expanded(child: _buildStatItem(context, 'Battues', hs.getEventCount(groupId))),
      ],
    );
  }

  Widget _buildStatItem(BuildContext context, String label, Stream<int> stream) {
    return StreamBuilder<int>(stream: stream, builder: (context, snapshot) => Container(padding: const EdgeInsets.symmetric(vertical: 16), decoration: BoxDecoration(color: AppColors.cardDark, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.cardDarkElevated)), child: Column(children: [Text(snapshot.data?.toString() ?? '0', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.secondary, fontWeight: FontWeight.w800)), const SizedBox(height: 2), Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted))])));
  }

  Widget _buildMenuSection(BuildContext context, String title, List<_MenuItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.textMuted)),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(color: AppColors.cardDark, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.cardDarkElevated.withValues(alpha: 0.5))),
          child: Column(
            children: items.asMap().entries.map((e) {
              final item = e.value;
              return ListTile(
                leading: Icon(item.icon, color: AppColors.primaryLight, size: 22),
                title: Text(item.label, style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [if (item.value != null) Text(item.value!, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)), const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted)]),
                onTap: item.onTap,
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutButton(BuildContext context, AuthService as) {
    return SizedBox(width: double.infinity, height: 52, child: OutlinedButton.icon(onPressed: () async { await as.signOut(); if (context.mounted) Navigator.pushReplacementNamed(context, '/login'); }, icon: const Icon(Icons.logout_rounded, color: AppColors.danger), label: const Text('Se déconnecter', style: TextStyle(color: AppColors.danger))));
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;
  const _MenuItem(this.icon, this.label, this.value, {required this.onTap});
}
