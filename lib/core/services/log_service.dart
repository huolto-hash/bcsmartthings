import '../models/user_model.dart';
import 'supabase_service.dart';

/// Lokitietojen malli.
class LogEntry {
  final String id;
  final String userId;
  final String userName;
  final String companyId;
  final LogAction action;
  final String entityType;
  final String entityId;
  final String? details;
  final DateTime createdAt;

  LogEntry({
    required this.id,
    required this.userId,
    required this.userName,
    required this.companyId,
    required this.action,
    required this.entityType,
    required this.entityId,
    this.details,
    required this.createdAt,
  });

  factory LogEntry.fromMap(Map<String, dynamic> map) {
    return LogEntry(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      userName: map['user_name'] as String,
      companyId: map['company_id'] as String,
      action: LogAction.values.firstWhere(
        (e) => e.name == map['action'],
        orElse: () => LogAction.view,
      ),
      entityType: map['entity_type'] as String,
      entityId: map['entity_id'] as String,
      details: map['details'],
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'user_name': userName,
      'company_id': companyId,
      'action': action.name,
      'entity_type': entityType,
      'entity_id': entityId,
      'details': details,
      'created_at': createdAt.toIso8601String(),
    };
  }

  String get actionText {
    switch (action) {
      case LogAction.create:
        return ' loi ';
      case LogAction.update:
        return ' päivitti ';
      case LogAction.delete:
        return ' poisti ';
      case LogAction.view:
        return ' katseli ';
      case LogAction.login:
        return ' kirjautui ';
      case LogAction.logout:
        return ' kirjautui ulos ';
      case LogAction.upload:
        return ' latasi ';
      case LogAction.download:
        return ' latasi tiedoston ';
    }
  }
}

/// Lokitustoiminnot.
enum LogAction {
  create,
  update,
  delete,
  view,
  login,
  logout,
  upload,
  download,
}

/// Logi-palvelu.
/// Kirjaa kaikki käyttäjien toiminnot.
class LogService {
  final SupabaseService _supabaseService;

  LogService() : _supabaseService = SupabaseService.instance;

  /// Kirjaa toiminto.
  Future<void> log({
    required String userId,
    required String userName,
    required String companyId,
    required LogAction action,
    required String entityType,
    required String entityId,
    String? details,
  }) async {
    final logEntry = LogEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      userName: userName,
      companyId: companyId,
      action: action,
      entityType: entityType,
      entityId: entityId,
      details: details,
      createdAt: DateTime.now(),
    );

    try {
      await _supabaseService.insertDocument('activity_log', logEntry.toMap());
    } catch (e) {
      // Loggaus ei saa kaataa sovellusta
      print('Log virhe: $e');
    }
  }

  /// Hae kaikki lokit (vain admin).
  Future<List<LogEntry>> getAllLogs() async {
    final documents = await _supabaseService.getTable('activity_log');
    return documents.map((doc) => LogEntry.fromMap(doc)).toList();
  }

  /// Hae yrityksen lokit.
  Future<List<LogEntry>> getCompanyLogs(String companyId) async {
    final documents = await _supabaseService.getDocumentsWhere(
      'activity_log',
      'company_id',
      companyId,
    );
    return documents.map((doc) => LogEntry.fromMap(doc)).toList();
  }

  /// Hae käyttäjän lokit.
  Future<List<LogEntry>> getUserLogs(String userId) async {
    final documents = await _supabaseService.getDocumentsWhere(
      'activity_log',
      'user_id',
      userId,
    );
    return documents.map((doc) => LogEntry.fromMap(doc)).toList();
  }

  /// Hae lokit aikaväliltä.
  Future<List<LogEntry>> getLogsByDateRange(
    String companyId,
    DateTime start,
    DateTime end,
  ) async {
    final allLogs = await getCompanyLogs(companyId);
    return allLogs
        .where((log) => log.createdAt.isAfter(start) && log.createdAt.isBefore(end))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Hae lokit entityn mukaan.
  Future<List<LogEntry>> getEntityLogs(String entityType, String entityId) async {
    final byEntity = await _supabaseService.getDocumentsWhere(
      'activity_log',
      'entity_id',
      entityId,
    );
    return byEntity.map((doc) => LogEntry.fromMap(doc)).toList();
  }

  /// Laske toiminnot.
  Future<Map<String, int>> getActivityCounts(String companyId) async {
    final logs = await getCompanyLogs(companyId);
    final counts = <String, int>{};
    
    for (final log in logs) {
      counts[log.action.name] = (counts[log.action.name] ?? 0) + 1;
    }
    
    return counts;
  }

  /// Hae viimeisimmät lokit.
  Future<List<LogEntry>> getRecentLogs(String companyId, {int limit = 20}) async {
    final logs = await getCompanyLogs(companyId);
    return logs
        .where((log) => log.createdAt.isAfter(DateTime.now().subtract(const Duration(days: 7))))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt))
      ..take(limit);
  }
}
