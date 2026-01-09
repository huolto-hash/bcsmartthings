import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

/// Pilvitallennus-palvelu (Supabase Storage).
/// Tukee tiedostojen latausta, lataamista ja poistoa.
class StorageService {
  // Supabase Storage -konfiguraatio
  static const String storageUrl = 'https://xjbmmmktywjhvkhqewzd.supabase.co/storage/v1/object';

  // Singleton
  static final StorageService instance = StorageService._();
  StorageService._();

  /// Hae Supabase Storage -asiakas
  SupabaseClient get client => Supabase.instance.client;

  /// Hae bucketit
  Future<List<String>> getBuckets() async {
    final response = await client.storage.listBuckets();
    return response.map((bucket) => bucket.name).toList();
  }

  /// Luo uusi bucket
  Future<void> createBucket(String bucketName) async {
    await client.storage.createBucket(bucketName);
  }

  /// Lataa tiedosto
  /// Palauttaa tiedoston public URL
  Future<String> uploadFile(
    String bucket,
    String path,
    String fileName,
    List<int> bytes, {
    String contentType = 'application/octet-stream',
  }) async {
    final filePath = '$path/$fileName';
    
    await client.storage.from(bucket).upload(
      filePath,
      bytes,
      fileOptions: FileOptions(contentType: contentType),
    );

    // Palauta public URL
    return getPublicUrl(bucket, filePath);
  }

  /// Lataa kuva ja palauta URL
  Future<String> uploadImage(
    String bucket,
    String folder,
    String fileName,
    List<int> bytes,
  ) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final uniqueFileName = '${timestamp}_$fileName';
    return uploadFile(bucket, folder, uniqueFileName, bytes, contentType: 'image/*');
  }

  /// Lataa yrityksen logo
  Future<String?> uploadCompanyLogo(String companyId, List<int> bytes, String fileName) async {
    try {
      return await uploadImage('company-logos', companyId, fileName, bytes);
    } catch (e) {
      return null;
    }
  }

  /// Lataa lomakkeen liite
  Future<String?> uploadFormAttachment(String companyId, String formId, List<int> bytes, String fileName) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final uniqueFileName = '${timestamp}_$fileName';
      return await uploadFile('form-attachments', '$companyId/$formId', uniqueFileName, bytes);
    } catch (e) {
      return null;
    }
  }

  /// Lataa tehtävän liite
  Future<String?> uploadTaskAttachment(String companyId, String taskId, List<int> bytes, String fileName) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final uniqueFileName = '${timestamp}_$fileName';
      return await uploadFile('task-attachments', '$companyId/$taskId', uniqueFileName, bytes);
    } catch (e) {
      return null;
    }
  }

  /// Hae public URL
  String getPublicUrl(String bucket, String path) {
    return client.storage.from(bucket).getPublicUrl(path);
  }

  /// Poista tiedosto
  Future<void> deleteFile(String bucket, String path) async {
    await client.storage.from(bucket).remove([path]);
  }

  /// Poista kansio
  Future<void> deleteFolder(String bucket, String path) async {
    final files = await client.storage.from(bucket).list(path: path);
    final paths = files.map((file) => '$path/${file.name}').toList();
    if (paths.isNotEmpty) {
      await client.storage.from(bucket).remove(paths);
    }
  }

  /// Lataa tiedosto
  Future<List<int>> downloadFile(String bucket, String path) async {
    final response = await client.storage.from(bucket).download(path);
    return response;
  }

  /// Listaa tiedostot kansiosta
  Future<List<StorageFile>> listFiles(String bucket, String path) async {
    final files = await client.storage.from(bucket).list(path: path);
    return files.map((file) => StorageFile(
      name: file.name,
      path: '$path/${file.name}',
      size: file.metadata?.size ?? 0,
      createdAt: file.createdAt,
    )).toList();
  }
}

/// Storage-tiedoston malli
class StorageFile {
  final String name;
  final String path;
  final int size;
  final DateTime? createdAt;

  StorageFile({
    required this.name,
    required this.path,
    required this.size,
    this.createdAt,
  });

  String get sizeString {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
