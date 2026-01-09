import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/user_model.dart';

/// Firebase REST API -palvelu.
/// Toimii kaikilla alustoilla ilman C++ SDK -riippuvuuksia.
class FirebaseRestService {
  // Firebase konfiguraatio
  static const String projectId = 'bc-smart-things';
  static const String apiKey = 'AIzaSyCywhoMP255cPXGO72xEgufGv-N1lHB7UI';
  static const String baseUrl = 'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)';
  static const String authUrl = 'https://identitytoolkit.googleapis.com/v1/accounts';

  // Singleton
  static final FirebaseRestService instance = FirebaseRestService._();
  FirebaseRestService._();

  String? _idToken;
  String? _localId;

  // ===============================
  // AUTENTIKAATIO (Firebase Auth REST API)
  // ===============================

  /// Kirjaudu sisään sähköpostilla ja salasanalla
  Future<User?> signInWithEmailAndPassword(String email, String password) async {
    final url = Uri.parse('$authUrl:signInWithPassword?key=$apiKey');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
        'returnSecureToken': true,
      }),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw FirebaseAuthException(error['error']['message'] ?? 'Kirjautuminen epäonnistui');
    }

    final data = jsonDecode(response.body);
    _idToken = data['idToken'];
    _localId = data['localId'];

    // Haetaan käyttäjän tiedot Firestoresta
    final userDoc = await getDocument('users', _localId!);
    if (userDoc != null) {
      return User.fromMap(userDoc);
    }

    // Jos käyttäjädokumenttia ei ole, luodaan perustiedot
    return User(
      id: _localId!,
      email: email,
      firstName: email.split('@').first,
      lastName: '',
      role: UserRole.employee,
      companyId: '',
      isActive: true,
    );
  }

  /// Rekisteröi uusi käyttäjä
  Future<User?> createUserWithEmailAndPassword(String email, String password, String firstName, String lastName) async {
    final url = Uri.parse('$authUrl:signUp?key=$apiKey');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
        'returnSecureToken': true,
      }),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw FirebaseAuthException(error['error']['message'] ?? 'Rekisteröinti epäonnistui');
    }

    final data = jsonDecode(response.body);
    _idToken = data['idToken'];
    _localId = data['localId'];

    return User(
      id: _localId!,
      email: email,
      firstName: firstName,
      lastName: lastName,
      role: UserRole.employee,
      companyId: '',
      isActive: true,
    );
  }

  /// Kirjaudu ulos
  void signOut() {
    _idToken = null;
    _localId = null;
  }

  /// Onko käyttäjä kirjautunut sisään
  bool get isAuthenticated => _idToken != null;

  String? get idToken => _idToken;
  String? get localId => _localId;

  // ===============================
  // FIRESTORE (Firestore REST API)
  // ===============================

  Future<Map<String, dynamic>?> _executeRequest(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    if (_idToken == null) {
      throw FirebaseAuthException('Ei kirjautunut sisään');
    }

    final url = Uri.parse('$baseUrl/documents/$path');
    
    http.Response response;
    
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $_idToken',
    };

    switch (method.toUpperCase()) {
      case 'GET':
        response = await http.get(url, headers: headers);
        break;
      case 'POST':
        response = await http.post(url, headers: headers, body: jsonEncode(body));
        break;
      case 'PATCH':
        response = await http.patch(url, headers: headers, body: jsonEncode(body));
        break;
      case 'DELETE':
        response = await http.delete(url, headers: headers);
        break;
      default:
        throw ArgumentError('Tuntematon HTTP-metodi: $method');
    }

    if (response.statusCode >= 400) {
      final error = jsonDecode(response.body);
      throw FirebaseException(error['error'] ?? 'Pyyntö epäonnistui');
    }

    if (response.body.isEmpty || response.body == 'null') {
      return null;
    }

    return jsonDecode(response.body);
  }

  /// Hae dokumentti
  Future<Map<String, dynamic>?> getDocument(String collection, String documentId) async {
    final path = '$collection/$documentId';
    final result = await _executeRequest('GET', path);
    return _parseDocument(result);
  }

  /// Hae kaikki dokumentit kokoelmasta
  Future<List<Map<String, dynamic>>> getCollection(String collection) async {
    final url = Uri.parse('$baseUrl/documents/$collection');
    
    if (_idToken == null) {
      throw FirebaseAuthException('Ei kirjautunut sisään');
    }

    final response = await http.get(
      url,
      headers: {'Authorization': 'Bearer $_idToken'},
    );

    if (response.statusCode >= 400) {
      throw FirebaseException('Kokoelman haku epäonnistui');
    }

    final data = jsonDecode(response.body);
    final documents = data['documents'] as List? ?? [];
    
    return documents.map((doc) => _parseDocument({'fields': doc.get('fields'), 'name': doc.get('name')})!).toList();
  }

  /// Luo tai päivitä dokumentti
  Future<void> setDocument(String collection, String documentId, Map<String, dynamic> data) async {
    final path = '$collection/$documentId';
    final fields = _toFirestoreFormat(data);
    await _executeRequest('POST', path, body: {'fields': fields});
  }

  /// Päivitä dokumentti
  Future<void> updateDocument(String collection, String documentId, Map<String, dynamic> data) async {
    final path = '$collection/$documentId';
    final fields = _toFirestoreFormat(data);
    await _executeRequest('PATCH', path, body: {'fields': fields});
  }

  /// Poista dokumentti
  Future<void> deleteDocument(String collection, String documentId) async {
    final path = '$collection/$documentId';
    await _executeRequest('DELETE', path);
  }

  /// Lisää dokumentti (uusi ID)
  Future<String> addDocument(String collection, Map<String, dynamic> data) async {
    final url = Uri.parse('$baseUrl/documents/$collection');
    
    if (_idToken == null) {
      throw FirebaseAuthException('Ei kirjautunut sisään');
    }

    final fields = _toFirestoreFormat(data);
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_idToken',
      },
      body: jsonEncode({'fields': fields}),
    );

    if (response.statusCode >= 400) {
      throw FirebaseException('Dokumentin luonti epäonnistui');
    }

    final result = jsonDecode(response.body);
    // Palauta dokumentin nimi polusta
    final name = result['name'] as String;
    return name.split('/').last;
  }

  // ===============================
  // APUMETODIT
  // ===============================

  Map<String, dynamic>? _parseDocument(Map<String, dynamic>? data) {
    if (data == null || !data.containsKey('fields')) return null;
    
    final fields = data['fields'] as Map<String, dynamic>;
    final result = <String, dynamic>{};
    
    for (final entry in fields.entries) {
      result[entry.key] = _parseFirestoreValue(entry.value);
    }
    
    return result;
  }

  dynamic _parseFirestoreValue(dynamic value) {
    if (value is Map) {
      if (value.containsKey('stringValue')) return value['stringValue'];
      if (value.containsKey('integerValue')) return int.parse(value['integerValue'].toString());
      if (value.containsKey('doubleValue')) return double.parse(value['doubleValue'].toString());
      if (value.containsKey('booleanValue')) return value['booleanValue'];
      if (value.containsKey('nullValue')) return null;
      if (value.containsKey('arrayValue')) {
        final arr = value['arrayValue']['values'] as List? ?? [];
        return arr.map(_parseFirestoreValue).toList();
      }
      if (value.containsKey('mapValue')) {
        final map = value['mapValue']['fields'] as Map<String, dynamic>? ?? {};
        final parsed = <String, dynamic>{};
        for (final e in map.entries) {
          parsed[e.key] = _parseFirestoreValue(e.value);
        }
        return parsed;
      }
    }
    return value;
  }

  Map<String, dynamic> _toFirestoreFormat(Map<String, dynamic> data) {
    final result = <String, dynamic>{};
    
    for (final entry in data.entries) {
      result[entry.key] = _toFirestoreValue(entry.value);
    }
    
    return result;
  }

  dynamic _toFirestoreValue(dynamic value) {
    if (value == null) return {'nullValue': null};
    if (value is String) return {'stringValue': value};
    if (value is int) return {'integerValue': value.toString()};
    if (value is double) return {'doubleValue': value};
    if (value is bool) return {'booleanValue': value};
    if (value is List) {
      return {
        'arrayValue': {
          'values': value.map(_toFirestoreValue).toList()
        }
      };
    }
    if (value is Map) {
      return {
        'mapValue': {
          'fields': _toFirestoreFormat(Map<String, dynamic>.from(value))
        }
      };
    }
    return {'stringValue': value.toString()};
  }
}

/// Firebase Auth -virhe
class FirebaseAuthException implements Exception {
  final String message;
  FirebaseAuthException(this.message);
  
  @override
  String toString() => message;
}

/// Firebase Database -virhe
class FirebaseException implements Exception {
  final String message;
  FirebaseException(this.message);
  
  @override
  String toString() => message;
}
