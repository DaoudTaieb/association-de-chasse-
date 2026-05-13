import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _checkAuthAndNavigate();
  }

  Future<void> _checkAuthAndNavigate() async {
    await Future.delayed(const Duration(milliseconds: 3000));
    if (!mounted) return;

    final session = Supabase.instance.client.auth.currentSession;
    if (session != null) {
      // Utilisateur déjà connecté → aller directement à l'accueil
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      // Pas de session → page de connexion
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0A1A0C),
              Color(0xFF0D2B10),
              Color(0xFF0A1A0C),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Background pattern - subtle tree rings
            ...List.generate(3, (index) {
              return Positioned(
                top: MediaQuery.of(context).size.height * 0.2 +
                    (index * 80).toDouble(),
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 200 + (index * 100).toDouble(),
                    height: 200 + (index * 100).toDouble(),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.06 - (index * 0.015)),
                        width: 1,
                      ),
                    ),
                  ),
                ),
              )
                  .animate()
                  .scale(
                    begin: const Offset(0.8, 0.8),
                    end: const Offset(1.0, 1.0),
                    duration: 2000.ms,
                    curve: Curves.easeOut,
                    delay: Duration(milliseconds: index * 200),
                  )
                  .fadeIn(
                    duration: 1500.ms,
                    delay: Duration(milliseconds: index * 200),
                  );
            }),

            // Main content
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo icon
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.primaryGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.4),
                          blurRadius: 30,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.forest_rounded,
                      size: 56,
                      color: Colors.white,
                    ),
                  )
                      .animate()
                      .scale(
                        begin: const Offset(0.0, 0.0),
                        end: const Offset(1.0, 1.0),
                        duration: 800.ms,
                        curve: Curves.elasticOut,
                      )
                      .fadeIn(duration: 600.ms),

                  const SizedBox(height: 32),

                  // App title
                  Text(
                    'ASSOCIATION',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          letterSpacing: 8,
                          fontWeight: FontWeight.w300,
                          color: AppColors.textSecondary,
                        ),
                  )
                      .animate()
                      .fadeIn(duration: 800.ms, delay: 400.ms)
                      .slideY(begin: 0.3, end: 0, duration: 800.ms, delay: 400.ms),

                  const SizedBox(height: 4),

                  Text(
                    'DE CHASSE',
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          letterSpacing: 6,
                          fontWeight: FontWeight.w800,
                          color: AppColors.secondary,
                        ),
                  )
                      .animate()
                      .fadeIn(duration: 800.ms, delay: 600.ms)
                      .slideY(begin: 0.3, end: 0, duration: 800.ms, delay: 600.ms),

                  const SizedBox(height: 16),

                  // Decorative line
                  Container(
                    width: 60,
                    height: 3,
                    decoration: BoxDecoration(
                      gradient: AppColors.goldGradient,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 800.ms, delay: 800.ms)
                      .scaleX(begin: 0, end: 1, duration: 800.ms, delay: 800.ms),

                  const SizedBox(height: 16),

                  Text(
                    'Gérez votre passion',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: AppColors.textMuted,
                        ),
                  )
                      .animate()
                      .fadeIn(duration: 800.ms, delay: 1000.ms),
                ],
              ),
            ),

            // Bottom loading indicator
            Positioned(
              bottom: 80,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.secondary.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Chargement...',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                          letterSpacing: 2,
                        ),
                  ),
                ],
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 1200.ms),
            ),
          ],
        ),
      ),
    );
  }
}
