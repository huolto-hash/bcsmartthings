import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import 'supabase_service.dart';

/// Käyttöoikeustarkistukset
class PermissionService {
  /// Onko käyttäjällä oikeus hallita yrityksiä
  static bool canManageCompanies(UserRole role) {
    return role == UserRole.superAdmin;
  }

  /// Onko käyttäjällä oikeus päivittää yrityksen tietoja
  static bool canUpdateCompany(UserRole role) {
    return role == UserRole.superAdmin || role == UserRole.companyAdmin;
  }

  /// Onko käyttäjällä oikeus lisätä työntekijöitä
  static bool canAddEmployees(UserRole role) {
    return role == UserRole.superAdmin || role == UserRole.companyAdmin;
  }

  /// Onko käyttäjällä oikeus käyttää lomakkeita
  static bool canUseForms(UserRole role, Set<CompanyFeature> features) {
    return role != UserRole.superAdmin && features.contains(CompanyFeature.forms);
  }

  /// Onko käyttäjällä oikeus käyttää tehtävälistaa
  static bool canUseTasks(UserRole role, Set<CompanyFeature> features) {
    return role != UserRole.superAdmin && features.contains(CompanyFeature.tasks);
  }

  /// Onko käyttäjällä oikeus nähdä yrityksen henkilöstö
  static bool canViewEmployees(UserRole role) {
    return role == UserRole.superAdmin || role == UserRole.companyAdmin || role == UserRole.employee;
  }

  /// Onko käyttäjä yrityksen omistaja (company admin tai super admin)
  static bool isCompanyOwner(UserRole role) {
    return role == UserRole.superAdmin || role == UserRole.companyAdmin;
  }

  /// Onko super admin (Tuusulan Kylmähuolto Oy)
  static bool isSuperAdmin(UserRole role) {
    return role == UserRole.superAdmin;
  }
}

/// Auth-tila
class AuthState {
  final User? user;
  final Company? company;
  final bool isLoading;
  final String? error;

  const AuthState({
    this.user,
    this.company,
    this.isLoading = false,
    this.error,
  });

  bool get isAuthenticated => user != null;
  bool get isSuperAdmin => user?.role == UserRole.superAdmin;
  bool get canManageCompanies => user != null && PermissionService.canManageCompanies(user!.role);
  bool get canUseForms => user != null && PermissionService.canUseForms(user!.role, company?.enabledFeatures ?? {});
  bool get canUseTasks => user != null && PermissionService.canUseTasks(user!.role, company?.enabledFeatures ?? {});

  AuthState copyWith({
    User? user,
    Company? company,
    bool? isLoading,
    String? error,
  }) {
    return AuthState(
      user: user ?? this.user,
      company: company ?? this.company,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

/// Auth-provider Riverpodille
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});

class AuthNotifier extends StateNotifier<AuthState> {
  late final SupabaseService _supabaseService;

  AuthNotifier() : super(const AuthState()) {
    _supabaseService = SupabaseService.instance;
    _initAuthListener();
  }

  void _initAuthListener() {
    // Kuunnellaan auth-tilan muutoksia
    _supabaseService.client.auth.onAuthStateChange.listen((event) {
      if (event.session == null) {
        state = const AuthState();
      } else {
        // Käyttäjä on kirjautunut, haetaan profiili
        _loadUserProfile(event.session!.user.id);
      }
    });
  }

  Future<void> _loadUserProfile(String userId) async {
    try {
      final userData = await _supabaseService._getUserProfile(userId);
      if (userData != null) {
        state = state.copyWith(user: userData);
        
        // Hae yrityksen tiedot jos companyId on asetettu
        if (userData.companyId.isNotEmpty) {
          final companyData = await _supabaseService.getDocument('companies', userData.companyId);
          if (companyData != null) {
            state = state.copyWith(
              company: Company.fromMap(companyData),
            );
          }
        }
      }
    } catch (e) {
      // Profiilia ei löydy, käytetään perustietoja
      final currentUser = _supabaseService.currentUser;
      if (currentUser != null) {
        state = state.copyWith(
          user: User(
            id: currentUser.id,
            email: currentUser.email ?? '',
            firstName: currentUser.email?.split('@').first ?? '',
            lastName: '',
            role: UserRole.employee,
            companyId: '',
            isActive: true,
          ),
        );
      }
    }
  }

  /// Kirjautuminen Supabase Auth:lla
  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final user = await _supabaseService.signInWithEmailAndPassword(email, password);
      state = state.copyWith(
        user: user,
        isLoading: false,
      );
    } on SupabaseAuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _getErrorMessage(e.message),
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Kirjautuminen epäonnistui',
      );
    }
  }

  String _getErrorMessage(String? code) {
    switch (code) {
      case 'invalid_email':
        return 'Sähköpostiosoite on virheellinen';
      case 'user_disabled':
        return 'Käyttäjätili on poistettu käytöstä';
      case 'user_not_found':
        return 'Käyttäjää ei löydy';
      case 'invalid_password':
        return 'Väärä salasana';
      case 'email_not_confirmed':
        return 'Vahvista sähköpostiosoite ensin';
      default:
        return code ?? 'Kirjautuminen epäonnistui';
    }
  }

  /// Uloskirjautuminen
  Future<void> logout() async {
    await _supabaseService.signOut();
    state = const AuthState();
  }
}
