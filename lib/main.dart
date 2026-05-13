import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/supabase_config.dart';
import 'config/theme.dart';
import 'services/setup_service.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/pending_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/admin/admin_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  // 1. Tester la connexion
  try {
    await Supabase.instance.client.from('profiles').select().limit(1);
    debugPrint('✅ Connexion Supabase réussie !');
  } catch (e) {
    debugPrint('❌ Erreur de connexion Supabase : $e');
  }

  // 2. Créer le super admin au premier lancement
  try {
    final setup = SetupService();
    final result = await setup.createSuperAdmin(
      email: 'admin@chasse.com',
      password: '123456',
      firstName: 'Administrateur',
      lastName: 'Chasse',
      phone: '+216 00 000 000',
    );
    debugPrint('Setup: $result');
  } catch (e) {
    debugPrint('Setup déjà fait ou erreur: $e');
  }

  runApp(const AssociationChasseApp());
}

class AssociationChasseApp extends StatelessWidget {
  const AssociationChasseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Association de Chasse',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/pending': (context) => const PendingScreen(),
        '/home': (context) => const HomeScreen(),
        '/admin': (context) => const AdminScreen(),
      },
    );
  }
}
