import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user_model.dart';

class SetupService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Créer le compte super admin (à exécuter une seule fois)
  Future<String> createSuperAdmin({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    // Vérifier s'il existe déjà un super admin
    final existing = await _supabase
        .from('profiles')
        .select()
        .eq('role', UserRole.superAdmin.name)
        .limit(1);

    if ((existing as List).isNotEmpty) {
      return 'Un super admin existe déjà : ${existing.first['email']}';
    }

    try {
      // Créer le compte Supabase Auth
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'display_name': '$firstName $lastName'},
      );

      final userId = response.user!.id;

      // Créer le profil dans la table profiles
      final superAdmin = AppUser(
        uid: userId,
        firstName: firstName,
        lastName: lastName,
        email: email,
        phone: phone,
        gouvernorat: 'Tous', // Super admin a accès à tous les gouvernorats
        role: UserRole.superAdmin,
        status: AccountStatus.approved,
      );

      await _supabase
          .from('profiles')
          .upsert(superAdmin.toMap());

      // Se déconnecter du super admin pour revenir à l'état précédent
      await _supabase.auth.signOut();

      return 'Super Admin créé avec succès !\nEmail: $email\nMot de passe: $password';
    } catch (e) {
      // Si l'erreur est que l'email existe déjà, mettre à jour le profil
      if (e.toString().contains('already registered') || e.toString().contains('User already registered')) {
        // Se connecter avec cet email
        final response = await _supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );

        final userId = response.user!.id;

        final superAdmin = AppUser(
          uid: userId,
          firstName: firstName,
          lastName: lastName,
          email: email,
          phone: phone,
          gouvernorat: 'Tous',
          role: UserRole.superAdmin,
          status: AccountStatus.approved,
        );

        await _supabase
            .from('profiles')
            .upsert(superAdmin.toMap());

        await _supabase.auth.signOut();

        return 'Compte existant promu Super Admin !\nEmail: $email';
      }
      rethrow;
    }
  }
}
