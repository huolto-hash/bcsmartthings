import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

/// Supabase-palvelu.
/// Toimii kaikilla alustoilla ilman C++ SDK -riippuvuuksia.
class SupabaseService {
  // Supabase-konfiguraatio
  // Nämä asetukset löytyvät Supabase-projektin asetuksista
  static const String supabaseUrl = 'https://xjbmmmktywjhvkhqewzd.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_IZ1Ymf_HvW6E8zVY-e4O1A_t299O5Na';

  // Singleton
  static final SupabaseService instance = SupabaseService._();
  SupabaseService._();

  /// Alusta Supabase
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }

  /// Hae Supabase-asiakas
  SupabaseClient get client => Supabase.instance.client;

  // ===============================
  // AUTENTIKAATIO (Supabase Auth)
  // ===============================

  /// Kirjaudu sisään sähköpostilla ja salasanalla
  Future<User?> signInWithEmailAndPassword(String email, String password) async {
    final response = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    if (response.user == null) {
      throw SupabaseAuthException('Kirjautuminen epäonnistui');
    }

    // Haetaan käyttäjän tiedot profiles-taulusta
    final userData = await _getUserProfile(response.user!.id);
    if (userData != null) {
      return userData;
    }

    // Jos profiilia ei ole, luodaan perustiedot
    return User(
      id: response.user!.id,
      email: email,
      firstName: email.split('@').first,
      lastName: '',
      role: UserRole.employee,
      companyId: '',
      isActive: true,
    );
  }

  /// Rekisteröi uusi käyttäjä
  Future<User?> createUserWithEmailAndPassword(
    String email,
    String password,
    String firstName,
    String lastName,
  ) async {
    final response = await client.auth.signUp(
      email: email,
      password: password,
    );

    if (response.user == null) {
      throw SupabaseAuthException('Rekisteröinti epäonnistui');
    }

    return User(
      id: response.user!.id,
      email: email,
      firstName: firstName,
      lastName: lastName,
      role: UserRole.employee,
      companyId: '',
      isActive: true,
    );
  }

  /// Kirjaudu ulos
  Future<void> signOut() async {
    await client.auth.signOut();
  }

  /// Onko käyttäjä kirjautunut sisään
  bool get isAuthenticated => client.auth.currentUser != null;

  /// Nykyinen käyttäjä
  User? get currentUser => client.auth.currentUser;

  /// Auth-tila muutosten kuuntelija
  Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange.map((event) {
        if (event.session == null) {
          return const AuthState.unauthenticated();
        }
        return const AuthState.authenticated();
      });

  // ===============================
  // TIETOKANTA (Supabase PostgREST)
  // ===============================

  /// Hae kaikki dokumentit taulusta
  Future<List<Map<String, dynamic>>> getTable(String table) async {
    final response = await client.from(table).select();
    return List<Map<String, dynamic>>.from(response);
  }

  /// Hae dokumentti ID:llä
  Future<Map<String, dynamic>?> getDocument(String table, String documentId) async {
    final response = await client.from(table).select().eq('id', documentId).maybeSingle();
    return response;
  }

  /// Hae dokumentit ehdolla
  Future<List<Map<String, dynamic>>> getDocumentsWhere(
    String table,
    String column,
    dynamic value,
  ) async {
    final response = await client.from(table).select().eq(column, value);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Luo tai päivitä dokumentti
  Future<void> upsertDocument(String table, Map<String, dynamic> data) async {
    await client.from(table).upsert(data);
  }

  /// Luo uusi dokumentti
  Future<String> insertDocument(String table, Map<String, dynamic> data) async {
    final response = await client.from(table).insert(data).select('id').single();
    return response['id'] as String;
  }

  /// Päivitä dokumentti
  Future<void> updateDocument(
    String table,
    String documentId,
    Map<String, dynamic> data,
  ) async {
    await client.from(table).update(data).eq('id', documentId);
  }

  /// Poista dokumentti
  Future<void> deleteDocument(String table, String documentId) async {
    await client.from(table).delete().eq('id', documentId);
  }

  // ===============================
  // APUMETODIT
  // ===============================

  /// Hae käyttäjän profiili
  Future<User?> _getUserProfile(String userId) async {
    final response = await client.from('profiles').select().eq('id', userId).maybeSingle();
    if (response == null) return null;

    return User(
      id: response['id'] as String,
      email: response['email'] as String,
      firstName: response['first_name'] as String,
      lastName: response['last_name'] as String,
      role: UserRole.values.firstWhere(
        (e) => e.name == response['role'],
        orElse: () => UserRole.employee,
      ),
      companyId: response['company_id'] as String? ?? '',
      isActive: response['is_active'] as bool? ?? true,
      createdAt: response['created_at'] != null
          ? DateTime.parse(response['created_at'] as String)
          : DateTime.now(),
    );
  }
}

/// Supabase Auth -virhe
class SupabaseAuthException implements Exception {
  final String message;
  SupabaseAuthException(this.message);

  @override
  String toString() => message;
}

/// Supabase Database -virhe
class SupabaseException implements Exception {
  final String message;
  SupabaseException(this.message);

  @override
  String toString() => message;
}
