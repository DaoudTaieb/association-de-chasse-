import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user_model.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Stream pour suivre l'état de connexion
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  /// Utilisateur Supabase actuel
  User? get currentUser => _supabase.auth.currentUser;

  /// Récupérer le profil AppUser depuis Supabase
  Future<AppUser?> getCurrentAppUser() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    final data = await _supabase
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (data != null) {
      return AppUser.fromMap(data);
    }
    return null;
  }

  /// Stream du profil AppUser (temps réel)
  Stream<AppUser?> appUserStream() {
    final user = _supabase.auth.currentUser;
    if (user == null) return Stream.value(null);

    return _supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('id', user.id)
        .map((data) {
          if (data.isNotEmpty) {
            return AppUser.fromMap(data.first);
          }
          return null;
        });
  }

  /// Connexion avec email et mot de passe
  Future<AppUser?> signInWithEmail(String email, String password) async {
    final response = await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );

    if (response.user != null) {
      return await getCurrentAppUser();
    }
    return null;
  }

  /// Inscription avec email, mot de passe + création du profil
  Future<AppUser> signUpWithEmail({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
    required String gouvernorat,
    String? groupId,
    String? groupName,
    String? licenseNumber,
    UserRole role = UserRole.member,
  }) async {
    // 1. Créer le compte Supabase Auth
    final response = await _supabase.auth.signUp(
      email: email,
      password: password,
      data: {'display_name': '$firstName $lastName'},
    );

    final userId = response.user!.id;

    // 2. Créer/Mettre à jour le profil dans la table profiles
    final appUser = AppUser(
      uid: userId,
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
      gouvernorat: gouvernorat,
      groupId: groupId,
      groupName: groupName,
      role: role,
      status: AccountStatus.pending,
      licenseNumber: licenseNumber,
    );

    await _supabase
        .from('profiles')
        .upsert(appUser.toMap());

    return appUser;
  }

  /// Déconnexion
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // =============================================
  // GESTION ADMIN
  // =============================================

  /// Approuver un utilisateur (admin du gouvernorat)
  Future<void> approveUser(String userId) async {
    await _supabase
        .from('profiles')
        .update({'status': AccountStatus.approved.name})
        .eq('id', userId);
  }

  /// Refuser un utilisateur
  Future<void> rejectUser(String userId) async {
    await _supabase
        .from('profiles')
        .update({'status': AccountStatus.rejected.name})
        .eq('id', userId);
  }

  /// Promouvoir un utilisateur en admin de gouvernorat
  Future<void> promoteToAdmin(String userId) async {
    await _supabase
        .from('profiles')
        .update({'role': UserRole.admin.name})
        .eq('id', userId);
  }

  /// Récupérer les utilisateurs en attente pour un gouvernorat
  Stream<List<AppUser>> getPendingUsers(String gouvernorat) {
    return _supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .map((data) => data
            .where((row) =>
                row['gouvernorat']?.toString().toLowerCase() == gouvernorat.toLowerCase() &&
                row['status'] == AccountStatus.pending.name)
            .map((row) => AppUser.fromMap(row))
            .toList());
  }

  /// Récupérer tous les utilisateurs d'un gouvernorat
  Stream<List<AppUser>> getUsersByGouvernorat(String gouvernorat) {
    return _supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .map((data) => data
            .where((row) => row['gouvernorat']?.toString().toLowerCase() == gouvernorat.toLowerCase())
            .map((row) => AppUser.fromMap(row))
            .toList());
  }

  /// Récupérer TOUS les utilisateurs (super admin)
  Stream<List<AppUser>> getAllUsers() {
    return _supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .map((data) => data.map((row) => AppUser.fromMap(row)).toList());
  }

  /// Mettre à jour la photo de profil
  Future<void> updateProfileImage(Uint8List imageBytes) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final path = '${user.id}.jpg';

    // 1. Envoyer l'image vers Supabase Storage
    await _supabase.storage
        .from('user-photos')
        .uploadBinary(path, imageBytes, fileOptions: const FileOptions(upsert: true));

    // 2. Récupérer l'URL publique
    final downloadUrl = _supabase.storage
        .from('user-photos')
        .getPublicUrl(path);

    // 3. Mettre à jour le profil
    await _supabase
        .from('profiles')
        .update({'profile_image_url': downloadUrl})
        .eq('id', user.id);
  }

  /// Mettre à jour les infos génériques d'un utilisateur
  Future<void> updateUserInfo(String userId, Map<String, dynamic> data) async {
    // Convertir les clés camelCase en snake_case pour Supabase
    final snakeData = <String, dynamic>{};
    data.forEach((key, value) {
      snakeData[_toSnakeCase(key)] = value;
    });
    await _supabase.from('profiles').update(snakeData).eq('id', userId);
  }

  String _toSnakeCase(String input) {
    return input.replaceAllMapped(
      RegExp(r'[A-Z]'),
      (match) => '_${match.group(0)!.toLowerCase()}',
    );
  }
}
