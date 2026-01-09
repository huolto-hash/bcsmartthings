import '../models/user_model.dart';
import 'supabase_service.dart';

/// Työntekijöiden Supabase-palvelu.
/// Toimii kaikilla alustoilla ilman C++ SDK -riippuvuuksia.
class EmployeeService {
  final SupabaseService _supabaseService;

  EmployeeService() : _supabaseService = SupabaseService.instance;

  /// Hae kaikki työntekijät.
  Future<List<User>> getAllEmployees() async {
    final documents = await _supabaseService.getTable('users');
    return documents.map((doc) => User.fromMap(doc)).toList();
  }

  /// Hae työntekijät yrityksen mukaan.
  Future<List<User>> getEmployeesByCompany(String companyId) async {
    final documents = await _supabaseService.getDocumentsWhere('users', 'company_id', companyId);
    return documents.map((doc) => User.fromMap(doc)).toList();
  }

  /// Hae työntekijä ID:llä.
  Future<User?> getEmployee(String userId) async {
    final doc = await _supabaseService.getDocument('users', userId);
    if (doc != null) {
      return User.fromMap(doc);
    }
    return null;
  }

  /// Luo uusi työntekijä.
  Future<void> createEmployee(User user) async {
    await _supabaseService.insertDocument('users', user.toMap());
  }

  /// Päivitä työntekijä.
  Future<void> updateEmployee(String userId, Map<String, dynamic> data) async {
    await _supabaseService.updateDocument('users', userId, data);
  }

  /// Poista työntekijä.
  Future<void> deleteEmployee(String userId) async {
    await _supabaseService.deleteDocument('users', userId);
  }
}
