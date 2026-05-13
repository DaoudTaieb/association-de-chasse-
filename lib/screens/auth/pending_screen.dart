import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../services/auth_service.dart';

class PendingScreen extends StatelessWidget {
  const PendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.darkGradient),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Icon
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.secondary.withValues(alpha: 0.1),
                      border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3), width: 2),
                    ),
                    child: const Icon(Icons.hourglass_top_rounded, size: 56, color: AppColors.secondary),
                  ).animate()
                      .fadeIn(duration: 800.ms)
                      .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.0, 1.0), duration: 800.ms),

                  const SizedBox(height: 32),

                  Text(
                    'Inscription en attente',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(color: AppColors.secondary),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(duration: 600.ms, delay: 200.ms),

                  const SizedBox(height: 16),

                  Text(
                    'Votre demande d\'inscription a été envoyée avec succès.\n\nL\'administrateur de votre gouvernorat doit valider votre compte avant que vous puissiez accéder à l\'application.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(duration: 600.ms, delay: 400.ms),

                  const SizedBox(height: 32),

                  // Status card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.cardDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.cardDarkElevated),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10, height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.warning,
                                boxShadow: [BoxShadow(color: AppColors.warning.withValues(alpha: 0.5), blurRadius: 6)],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text('Statut : En attente de validation', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.warning, fontSize: 14)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(color: AppColors.cardDarkElevated),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.notifications_active_outlined, size: 18, color: AppColors.textMuted),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Vous recevrez une notification dès que votre compte sera activé.',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 600.ms, delay: 600.ms).slideY(begin: 0.1, end: 0),

                  const SizedBox(height: 40),

                  // Logout button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await authService.signOut();
                        if (context.mounted) {
                          Navigator.pushReplacementNamed(context, '/login');
                        }
                      },
                      icon: const Icon(Icons.logout_rounded, color: AppColors.textSecondary),
                      label: const Text('Se déconnecter', style: TextStyle(color: AppColors.textSecondary)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.cardDarkElevated),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ).animate().fadeIn(duration: 600.ms, delay: 800.ms),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
