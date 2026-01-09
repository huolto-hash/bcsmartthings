import 'supabase_service.dart';

/// Lomakkeiden malli.
class FormTemplate {
  final String id;
  final String title;
  final String description;
  final String type;
  final String createdBy;
  final DateTime createdAt;
  final bool isActive;
  final String companyId;

  FormTemplate({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.createdBy,
    required this.createdAt,
    this.isActive = true,
    this.companyId = '',
  });

  factory FormTemplate.fromMap(Map<String, dynamic> map) {
    return FormTemplate(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      type: map['type'] as String,
      createdBy: map['created_by'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      isActive: map['is_active'] ?? true,
      companyId: map['company_id'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'type': type,
      'created_by': createdBy,
      'created_at': createdAt.toIso8601String(),
      'is_active': isActive,
      'company_id': companyId,
    };
  }
}

/// Lomakkeiden Supabase-palvelu.
/// Toimii kaikilla alustoilla ilman C++ SDK -riippuvuuksia.
class FormService {
  final SupabaseService _supabaseService;

  FormService() : _supabaseService = SupabaseService.instance;

  /// Hae kaikki lomakemallit.
  Future<List<FormTemplate>> getAllTemplates() async {
    final documents = await _supabaseService.getTable('forms');
    return documents.map((doc) => FormTemplate.fromMap(doc)).toList();
  }

  /// Hae lomakemalli ID:llä.
  Future<FormTemplate?> getTemplate(String templateId) async {
    final doc = await _supabaseService.getDocument('forms', templateId);
    if (doc != null) {
      return FormTemplate.fromMap(doc);
    }
    return null;
  }

  /// Luo uusi lomakemalli.
  Future<String> createTemplate(FormTemplate template) async {
    final id = template.id.isEmpty ? DateTime.now().millisecondsSinceEpoch.toString() : template.id;
    await _supabaseService.insertDocument('forms', template.toMap()..['id'] = id);
    return id;
  }

  /// Päivitä lomakemalli.
  Future<void> updateTemplate(String templateId, Map<String, dynamic> data) async {
    await _supabaseService.updateDocument('forms', templateId, data);
  }

  /// Poista lomakemalli.
  Future<void> deleteTemplate(String templateId) async {
    await _supabaseService.deleteDocument('forms', templateId);
  }
}
