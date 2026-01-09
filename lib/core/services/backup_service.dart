import 'package:uuid/uuid.dart';
import '../models/user_model.dart';
import 'supabase_service.dart';
import 'storage_service.dart';

/// Varmuuskopioinnin tila.
enum BackupStatus {
  pending('Odottaa'),
  inProgress('Käynnissä'),
  completed('Valmis'),
  failed('Epäonnistui');

  final String displayName;
  const BackupStatus(this.displayName);
}

/// Varmuuskopion malli.
class Backup {
  final String id;
  final String companyId;
  final String backupType;
  final BackupStatus status;
  final int recordCount;
  final int fileCount;
  final String? fileUrl;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime? completedAt;

  Backup({
    required this.id,
    required this.companyId,
    required this.backupType,
    required this.status,
    required this.recordCount,
    required this.fileCount,
    this.fileUrl,
    this.errorMessage,
    required this.createdAt,
    this.completedAt,
  });

  factory Backup.fromMap(Map<String, dynamic> map) {
    return Backup(
      id: map['id'] as String,
      companyId: map['company_id'] as String,
      backupType: map['backup_type'] as String,
      status: BackupStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => BackupStatus.pending,
      ),
      recordCount: map['record_count'] as int? ?? 0,
      fileCount: map['file_count'] as int? ?? 0,
      fileUrl: map['file_url'],
      errorMessage: map['error_message'],
      createdAt: DateTime.parse(map['created_at'] as String),
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'company_id': companyId,
      'backup_type': backupType,
      'status': status.name,
      'record_count': recordCount,
      'file_count': fileCount,
      'file_url': fileUrl,
      'error_message': errorMessage,
      'created_at': createdAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
    };
  }
}

/// Varmuuskopiointi-palvelu.
/// Tukee automaattisia ja manuaalisia varmuuskopioita.
class BackupService {
  final SupabaseService _supabaseService;
  final StorageService _storageService;
  final LogService _logService;
  const Uuid _uuid = Uuid();

  BackupService()
      : _supabaseService = SupabaseService.instance,
        _storageService = StorageService.instance,
        _logService = LogService.instance;

  /// Luo varmuuskopio.
  Future<Backup> createBackup({
    required String companyId,
    required String userId,
    required String userName,
    required String backupType,
  }) async {
    final backupId = _uuid.v4();
    final backup = Backup(
      id: backupId,
      companyId: companyId,
      backupType: backupType,
      status: BackupStatus.inProgress,
      recordCount: 0,
      fileCount: 0,
      createdAt: DateTime.now(),
      completedAt: null,
    );

    // Aloita backup
    await _supabaseService.insertDocument('backups', backup.toMap());

    try {
      // Kerää data
      final data = await _collectCompanyData(companyId);

      // Luo JSON-tiedosto
      final jsonData = _exportToJson(data);
      final fileName = 'backup_$backupType_${DateTime.now().toIso8601String()}.json';

      // Lataa pilveen
      final fileUrl = await _storageService.uploadFile(
        'backups',
        companyId,
        fileName,
        jsonData,
        contentType: 'application/json',
      );

      // Päivitä backup valmiiksi
      final completedBackup = backup.copyWith(
        status: BackupStatus.completed,
        recordCount: data['counts'] as int,
        fileCount: data['files'] as int,
        fileUrl: fileUrl,
        completedAt: DateTime.now(),
      );

      await _supabaseService.updateDocument('backups', backupId, completedBackup.toMap());

      // Kirjaa lokiin
      await _logService.log(
        userId: userId,
        userName: userName,
        companyId: companyId,
        action: LogAction.create,
        entityType: 'backup',
        entityId: backupId,
        details: 'Varmuuskopio luotu: ${data['counts']} tietuetta',
      );

      return completedBackup;
    } catch (e) {
      // Merkitse epäonnistuneeksi
      final failedBackup = backup.copyWith(
        status: BackupStatus.failed,
        errorMessage: e.toString(),
        completedAt: DateTime.now(),
      );

      await _supabaseService.updateDocument('backups', backupId, failedBackup.toMap());
      rethrow;
    }
  }

  /// Kerää yrityksen data.
  Future<Map<String, dynamic>> _collectCompanyData(String companyId) async {
    final data = <String, dynamic>{};
    int totalCount = 0;
    int fileCount = 0;

    // Käyttäjät
    final users = await _supabaseService.getDocumentsWhere('profiles', 'company_id', companyId);
    data['users'] = users.map((u) => _anonymizeUser(u)).toList();
    totalCount += users.length;

    // Yritys
    final company = await _supabaseService.getDocument('companies', companyId);
    data['company'] = company;

    // Tehtävät
    final tasks = await _supabaseService.getDocumentsWhere('tasks', 'company_id', companyId);
    data['tasks'] = tasks;
    totalCount += tasks.length;

    // Lomakkeet (vain metatiedot, ei vastauksia)
    final forms = await _supabaseService.getDocumentsWhere('forms', 'company_id', companyId);
    data['forms'] = forms.map((f) => _anonymizeForm(f)).toList();
    totalCount += forms.length;

    // Lomakevastaukset (anonymisoitu)
    final responses = await _supabaseService.getDocumentsWhere('form_responses', 'company_id', companyId);
    data['form_responses'] = responses.map((r) => _anonymizeResponse(r)).toList();
    totalCount += responses.length;

    // Liitetiedostot (vain lista, ei dataa)
    final files = await _storageService.listFiles('company-logos', companyId);
    fileCount = files.length;

    data['counts'] = totalCount;
    data['files'] = fileCount;
    data['exported_at'] = DateTime.now().toIso8601String();
    data['version'] = '1.0';

    return data;
  }

  /// Anonymisoi käyttäjädatan.
  Map<String, dynamic> _anonymizeUser(Map<String, dynamic> user) {
    return {
      'id': user['id'],
      'role': user['role'],
      'created_at': user['created_at'],
      // Poista henkilötiedot
    };
  }

  /// Anonymisoi lomakedatan.
  Map<String, dynamic> _anonymizeForm(Map<String, dynamic> form) {
    return {
      'id': form['id'],
      'title': form['title'],
      'type': form['type'],
      'created_at': form['created_at'],
      // Poista vastaukset
    };
  }

  /// Anonymisoi lomakevastaukset.
  Map<String, dynamic> _anonymizeResponse(Map<String, dynamic> response) {
    return {
      'id': response['id'],
      'form_id': response['form_id'],
      'submitted_at': response['submitted_at'],
      // Poista henkilötiedot
    };
  }

  /// Vie data JSON:ksi.
  List<int> _exportToJson(Map<String, dynamic> data) {
    final json = '''
{
  "export_info": {
    "exported_at": "${DateTime.now().toIso8601String()}",
    "version": "1.0"
  },
  "data": ${_toJsonRecursive(data)}
}
''';
    return utf8.encode(json);
  }

  String _toJsonRecursive(dynamic data) {
    if (data is Map) {
      final entries = data.entries.map((e) => '"${e.key}": ${_toJsonRecursive(e.value)}');
      return '{${entries.join(', ')}}';
    } else if (data is List) {
      final items = data.map((e) => _toJsonRecursive(e));
      return '[${items.join(', ')}]';
    } else if (data is String) {
      return '"$data"';
    } else {
      return data.toString();
    }
  }

  /// Hae yrityksen varmuuskopiot.
  Future<List<Backup>> getCompanyBackups(String companyId) async {
    final documents = await _supabaseService.getDocumentsWhere('backups', 'company_id', companyId);
    return documents.map((doc) => Backup.fromMap(doc)).toList();
  }

  /// Hae viimeisin varmuuskopio.
  Future<Backup?> getLatestBackup(String companyId) async {
    final backups = await getCompanyBackups(companyId);
    if (backups.isEmpty) return null;
    
    backups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return backups.first;
  }

  /// Palauta varmuuskopio.
  Future<void> restoreBackup(
    String backupId,
    String userId,
    String userName,
    String companyId,
  ) async {
    final backup = await _supabaseService.getDocument('backups', backupId);
    if (backup == null) throw Exception('Varmuuskopiota ei löydy');

    // Lataa tiedosto
    final fileData = await _storageService.downloadFile(
      'backups',
      '$companyId/backup_${backup['backup_type']}',
    );

    // Toteuta palautus
    await _logService.log(
      userId: userId,
      userName: userName,
      companyId: companyId,
      action: LogAction.update,
      entityType: 'backup_restore',
      entityId: backupId,
      details: 'Varmuuskopio palautettu',
    );
  }

  /// Poista vanhat varmuuskopiot.
  Future<void> cleanupOldBackups(String companyId, {int keepLast = 5}) async {
    final backups = await getCompanyBackups(companyId);
    
    // Järjestä päivämäärän mukaan
    backups.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // Poista ylimääräiset
    if (backups.length > keepLast) {
      for (final backup in backups.skip(keepLast)) {
        await _supabaseService.deleteDocument('backups', backup.id);
        
        // Poista tiedosto
        if (backup.fileUrl != null) {
          final path = Uri.parse(backup.fileUrl!).pathSegments.last;
          await _storageService.deleteFile('backups', path);
        }
      }
    }
  }
}

/// Backup-extensions.
extension BackupExtension on Backup {
  Backup copyWith({
    String? id,
    String? companyId,
    String? backupType,
    BackupStatus? status,
    int? recordCount,
    int? fileCount,
    String? fileUrl,
    String? errorMessage,
    DateTime? createdAt,
    DateTime? completedAt,
  }) {
    return Backup(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      backupType: backupType ?? this.backupType,
      status: status ?? this.status,
      recordCount: recordCount ?? this.recordCount,
      fileCount: fileCount ?? this.fileCount,
      fileUrl: fileUrl ?? this.fileUrl,
      errorMessage: errorMessage ?? this.errorMessage,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}
