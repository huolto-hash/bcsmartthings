import '../models/user_model.dart';
import 'supabase_service.dart';
import 'storage_service.dart';

/// Yritysten Supabase-palvelu.
/// Toimii kaikilla alustoilla ilman C++ SDK -riippuvuuksia.
class CompanyService {
  final SupabaseService _supabaseService;
  final StorageService _storageService;

  CompanyService()
      : _supabaseService = SupabaseService.instance,
        _storageService = StorageService.instance;

  /// Hae kaikki yritykset.
  Future<List<Company>> getAllCompanies() async {
    final documents = await _supabaseService.getTable('companies');
    return documents.map((doc) => Company.fromMap(doc)).toList();
  }

  /// Hae yritys ID:llä.
  Future<Company?> getCompany(String companyId) async {
    final doc = await _supabaseService.getDocument('companies', companyId);
    if (doc != null) {
      return Company.fromMap(doc);
    }
    return null;
  }

  /// Hae yritys käyttäjän ID:llä.
  Future<Company?> getCompanyByUser(String userId) async {
    // Haetaan ensin käyttäjän profiili
    final userDoc = await _supabaseService.getDocument('profiles', userId);
    if (userDoc == null) return null;
    
    final companyId = userDoc['company_id'] as String?;
    if (companyId == null || companyId.isEmpty) return null;
    
    return getCompany(companyId);
  }

  /// Luo uusi yritys.
  Future<void> createCompany(Company company) async {
    await _supabaseService.insertDocument('companies', company.toMap());
  }

  /// Päivitä yritys.
  Future<void> updateCompany(String companyId, Map<String, dynamic> data) async {
    data['updated_at'] = DateTime.now().toIso8601String();
    await _supabaseService.updateDocument('companies', companyId, data);
  }

  /// Päivitä yrityksen kaikki tiedot.
  Future<void> updateCompanyFull(String companyId, Company company) async {
    final data = company.toMap();
    data['updated_at'] = DateTime.now().toIso8601String();
    await _supabaseService.updateDocument('companies', companyId, data);
  }

  /// Päivitä yrityksen logo.
  Future<String?> updateLogo(String companyId, List<int> bytes, String fileName) async {
    final logoUrl = await _supabaseService._getUserProfile(companyId) as String?;
    // Poista vanha logo
    if (logoUrl != null) {
      try {
        final oldPath = Uri.parse(logoUrl).pathSegments.last;
        await _storageService.deleteFile('company-logos', oldPath);
      } catch (e) {
        // Vanhaa logoa ei löydy, jatketaan
      }
    }
    
    // Lataa uusi logo
    final newLogoUrl = await _storageService.uploadCompanyLogo(companyId, bytes, fileName);
    
    // Päivitä yrityksen tietoihin
    if (newLogoUrl != null) {
      await updateCompany(companyId, {'logo_url': newLogoUrl});
    }
    
    return newLogoUrl;
  }

  /// Poista yritys.
  Future<void> deleteCompany(String companyId) async {
    // Poista logo
    await _storageService.deleteFolder('company-logos', companyId);
    // Poista yritys
    await _supabaseService.deleteDocument('companies', companyId);
  }

  /// Laske yrityksen tilastoja.
  Future<CompanyStats> getCompanyStats(String companyId) async {
    final company = await getCompany(companyId);
    if (company == null) throw Exception('Yritystä ei löydy');

    // Laske työntekijät
    final users = await _supabaseService.getDocumentsWhere('profiles', 'company_id', companyId);
    final employeeCount = users.length;

    // Laske tehtävät
    final tasks = await _supabaseService.getDocumentsWhere('tasks', 'company_id', companyId);
    final taskCount = tasks.length;

    // Laske lomakkeet
    final forms = await _supabaseService.getDocumentsWhere('forms', 'company_id', companyId);
    final formCount = forms.length;

    return CompanyStats(
      companyId: companyId,
      employeeCount: employeeCount,
      taskCount: taskCount,
      formCount: formCount,
    );
  }
}

/// Yrityksen tilastot.
class CompanyStats {
  final String companyId;
  final int employeeCount;
  final int taskCount;
  final int formCount;

  CompanyStats({
    required this.companyId,
    required this.employeeCount,
    required this.taskCount,
    required this.formCount,
  });

  int get totalCount => employeeCount + taskCount + formCount;
}
