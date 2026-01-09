import 'package:uuid/uuid.dart';
import '../models/user_model.dart';
import 'supabase_service.dart';
import 'log_service.dart';

/// Työntekijöiden Supabase-palvelu.
/// Toimii kaikilla alustoilla ilman C++ SDK -riippuvuuksia.
class EmployeeService {
  final SupabaseService _supabaseService;
  final LogService _logService;
  const Uuid _uuid = Uuid();

  EmployeeService()
      : _supabaseService = SupabaseService.instance,
        _logService = LogService.instance;

  /// Hae kaikki työntekijät (vain superAdmin).
  Future<List<User>> getAllEmployees() async {
    final documents = await _supabaseService.getTable('profiles');
    return documents.map((doc) => User.fromMap(doc)).toList();
  }

  /// Hae työntekijät yrityksen mukaan.
  Future<List<User>> getEmployeesByCompany(String companyId) async {
    final documents = await _supabaseService.getDocumentsWhere('profiles', 'company_id', companyId);
    return documents.map((doc) => User.fromMap(doc)).toList();
  }

  /// Hae työntekijä ID:llä.
  Future<User?> getEmployee(String userId) async {
    final doc = await _supabaseService.getDocument('profiles', userId);
    if (doc != null) {
      return User.fromMap(doc);
    }
    return null;
  }

  /// Hae työntekijä sähköpostilla.
  Future<User?> getEmployeeByEmail(String email) async {
    final documents = await _supabaseService.getTable('profiles');
    final matching = documents.where((doc) => doc['email'] == email).toList();
    if (matching.isNotEmpty) {
      return User.fromMap(matching.first);
    }
    return null;
  }

  /// Luo uusi työntekijä.
  /// Palauttaa luodun työntekijän.
  Future<User> createEmployee(
    User user, {
    required String creatorId,
    required String creatorName,
  }) async {
    // Tarkista onko sähköposti jo käytössä
    final existing = await getEmployeeByEmail(user.email);
    if (existing != null) {
      throw Exception('Sähköpostiosoite on jo käytössä');
    }

    // Lisää ID jos tyhjä
    final employeeId = user.id.isEmpty ? _uuid.v4() : user.id;
    final newUser = User(
      id: employeeId,
      email: user.email,
      firstName: user.firstName,
      lastName: user.lastName,
      phone: user.phone,
      address: user.address,
      postalCode: user.postalCode,
      city: user.city,
      role: user.role,
      companyId: user.companyId,
      isActive: user.isActive,
      createdAt: DateTime.now(),
    );

    await _supabaseService.insertDocument('profiles', newUser.toMap());

    // Kirjaa lokiin
    await _logService.log(
      userId: creatorId,
      userName: creatorName,
      companyId: user.companyId,
      action: LogAction.create,
      entityType: 'employee',
      entityId: employeeId,
      details: 'Lisätty työntekijä: ${newUser.fullName} (${newUser.role.displayName})',
    );

    return newUser;
  }

  /// Päivitä työntekijä.
  Future<void> updateEmployee(
    String userId,
    Map<String, dynamic> data, {
    required String updaterId,
    required String updaterName,
    required String companyId,
  }) async {
    final employee = await getEmployee(userId);
    if (employee == null) {
      throw Exception('Työntekijää ei löydy');
    }

    await _supabaseService.updateDocument('profiles', userId, data);

    // Kirjaa lokiin
    await _logService.log(
      userId: updaterId,
      userName: updaterName,
      companyId: companyId,
      action: LogAction.update,
      entityType: 'employee',
      entityId: userId,
      details: 'Päivitetty työntekijää: ${employee.fullName}',
    );
  }

  /// Poista työntekijä.
  Future<void> deleteEmployee(
    String userId, {
    required String deleterId,
    required String deleterName,
    required String companyId,
  }) async {
    final employee = await getEmployee(userId);
    if (employee == null) {
      throw Exception('Työntekijää ei löydy');
    }

    await _supabaseService.deleteDocument('profiles', userId);

    // Kirjaa lokiin
    await _logService.log(
      userId: deleterId,
      userName: deleterName,
      companyId: companyId,
      action: LogAction.delete,
      entityType: 'employee',
      entityId: userId,
      details: 'Poistettu työntekijä: ${employee.fullName}',
    );
  }

  /// Aktivoi tai deaktivoi työntekijä.
  Future<void> toggleEmployeeStatus(
    String userId,
    bool isActive, {
    required String updaterId,
    required String updaterName,
    required String companyId,
  }) async {
    final employee = await getEmployee(userId);
    if (employee == null) {
      throw Exception('Työntekijää ei löydy');
    }

    await _supabaseService.updateDocument('profiles', userId, {
      'is_active': isActive,
    });

    // Kirjaa lokiin
    await _logService.log(
      userId: updaterId,
      userName: updaterName,
      companyId: companyId,
      action: LogAction.update,
      entityType: 'employee_status',
      entityId: userId,
      details: isActive
          ? 'Aktivoitu työntekijä: ${employee.fullName}'
          : 'Deaktivoitu työntekijä: ${employee.fullName}',
    );
  }

  /// Laske yrityksen työntekijöiden määrä.
  Future<int> getEmployeeCount(String companyId) async {
    final employees = await getEmployeesByCompany(companyId);
    return employees.length;
  }

  /// Hae aktiiviset työntekijät.
  Future<List<User>> getActiveEmployees(String companyId) async {
    final employees = await getEmployeesByCompany(companyId);
    return employees.where((e) => e.isActive).toList();
  }

  /// Hae työntekijät roolin mukaan.
  Future<List<User>> getEmployeesByRole(String companyId, UserRole role) async {
    final employees = await getEmployeesByCompany(companyId);
    return employees.where((e) => e.role == role).toList();
  }

  /// Hae työntekijän yritys.
  Future<Company?> getEmployeeCompany(String userId) async {
    final user = await getEmployee(userId);
    if (user == null || user.companyId.isEmpty) return null;

    final companyDoc = await _supabaseService.getDocument('companies', user.companyId);
    if (companyDoc != null) {
      return Company.fromMap(companyDoc);
    }
    return null;
  }
}
