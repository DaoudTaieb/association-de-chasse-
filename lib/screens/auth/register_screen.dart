import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';


import '../../services/auth_service.dart';
import '../../services/group_service.dart';
import '../../models/group_model.dart';
import '../../models/app_user_model.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _licenseController = TextEditingController();
  final AuthService _authService = AuthService();
  final GroupService _groupService = GroupService();

  HuntingGroup? _selectedGroup;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  UserRole _selectedRole = UserRole.member;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _licenseController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedGroup == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner votre groupe'), backgroundColor: AppColors.danger),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authService.signUpWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        phone: _phoneController.text.trim(),
        gouvernorat: _selectedGroup!.gouvernorat,
        groupId: _selectedGroup!.id,
        groupName: _selectedGroup!.name,
        licenseNumber: _selectedRole == UserRole.guest 
            ? null 
            : (_licenseController.text.trim().isNotEmpty ? _licenseController.text.trim() : null),
        role: _selectedRole,
      );

      if (mounted) {
        Navigator.pushReplacementNamed(context, '/pending');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.darkGradient),
        child: SafeArea(
          child: Column(
            children: [
              // App bar
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    Text('Créer un compte', style: Theme.of(context).textTheme.headlineMedium),
                  ],
                ),
              ).animate().fadeIn(duration: 500.ms),

              // Form
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Info banner
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.info.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline_rounded, color: AppColors.info, size: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Votre inscription sera validée par l\'administrateur de votre gouvernorat.',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.info),
                                ),
                              ),
                            ],
                          ),
                        ).animate().fadeIn(duration: 500.ms, delay: 100.ms),

                        const SizedBox(height: 24),

                        // Type de compte
                        Text('Type de compte', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.secondary, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _buildRoleOption(UserRole.member, 'Chasseur', Icons.sports_kabaddi_rounded),
                            const SizedBox(width: 12),
                            _buildRoleOption(UserRole.guest, 'Invité', Icons.remove_red_eye_outlined),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // Identité
                        Text('Identité', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.secondary, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _firstNameController,
                                style: const TextStyle(color: AppColors.textPrimary),
                                decoration: const InputDecoration(hintText: 'Prénom', prefixIcon: Icon(Icons.person_outline)),
                                validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _lastNameController,
                                style: const TextStyle(color: AppColors.textPrimary),
                                decoration: const InputDecoration(hintText: 'Nom', prefixIcon: Icon(Icons.person_outline)),
                                validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: const InputDecoration(hintText: 'Téléphone', prefixIcon: Icon(Icons.phone_outlined)),
                          validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
                        ),

                        const SizedBox(height: 16),

                        if (_selectedRole == UserRole.member) ...[
                          TextFormField(
                            controller: _licenseController,
                            style: const TextStyle(color: AppColors.textPrimary),
                            decoration: const InputDecoration(hintText: 'N° Permis de chasse (optionnel)', prefixIcon: Icon(Icons.badge_outlined)),
                          ),
                          const SizedBox(height: 24),
                        ],

                        // Groupe (remplace Gouvernorat)
                        Text('Groupe / Association', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.secondary, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),

                        StreamBuilder<List<HuntingGroup>>(
                          stream: _groupService.getGroups(),
                          builder: (context, snapshot) {
                            final groups = snapshot.data ?? [];
                            return DropdownButtonFormField<String>(
                              value: _selectedGroup?.id,
                              decoration: const InputDecoration(
                                hintText: 'Choisir votre association',
                                prefixIcon: Icon(Icons.groups_outlined),
                              ),
                              dropdownColor: AppColors.cardDark,
                              style: const TextStyle(color: AppColors.textPrimary),
                              items: groups.map((g) => DropdownMenuItem(
                                value: g.id,
                                child: Text('${g.name} (${g.gouvernorat})'),
                              )).toList(),
                              onChanged: (id) {
                                setState(() {
                                  _selectedGroup = groups.firstWhere((g) => g.id == id);
                                });
                              },
                              validator: (v) => v == null ? 'Veuillez choisir un groupe' : null,
                            );
                          },
                        ),

                        const SizedBox(height: 24),

                        // Connexion
                        Text('Connexion', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.secondary, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: const InputDecoration(hintText: 'Adresse email', prefixIcon: Icon(Icons.email_outlined)),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Requis';
                            if (!v.contains('@')) return 'Email invalide';
                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Mot de passe',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Requis';
                            if (v.length < 6) return 'Minimum 6 caractères';
                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirm,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Confirmer le mot de passe',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                              onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                            ),
                          ),
                          validator: (v) {
                            if (v != _passwordController.text) return 'Les mots de passe ne correspondent pas';
                            return null;
                          },
                        ),

                        const SizedBox(height: 32),

                        // Submit button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _handleRegister,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: _isLoading
                                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)))
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.person_add_rounded, size: 20),
                                      const SizedBox(width: 10),
                                      Text("S'inscrire", style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _buildRoleOption(UserRole role, String label, IconData icon) {
    final isSelected = _selectedRole == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedRole = role),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withValues(alpha: 0.2) : AppColors.cardDark,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.cardDarkElevated,
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? AppColors.secondary : AppColors.textMuted),
              const SizedBox(height: 8),
              Text(label, style: TextStyle(color: isSelected ? Colors.white : AppColors.textSecondary, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
            ],
          ),
        ),
      ),
    );
  }
}
