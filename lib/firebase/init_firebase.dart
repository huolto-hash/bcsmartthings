import 'package:flutter/foundation.dart';
import '../core/models/user_model.dart';
import '../core/services/firebase_rest_service.dart';

/// Alustaa Firebase-datan sovellukselle.
/// Käyttää REST API:ta Windowsilla ja webissä.
Future<void> initializeFirebaseData() async {
  // REST-palvelun käyttöönotto
  final restService = FirebaseRestService.instance;

  // Määritellään demo-käyttäjät
  final demoUsers = [
    {
      'email': 'admin@tuusula.fi',
      'password': 'admin123',
      'firstName': 'Järjestelmä',
      'lastName': 'Ylläpitäjä',
      'role': 'superAdmin',
      'companyId': 'company-tuusula',
      'id': 'user-001',
    },
    {
      'email': 'admin@abc.fi',
      'password': 'admin123',
      'firstName': 'Matti',
      'lastName': 'Meikäläinen',
      'role': 'companyAdmin',
      'companyId': 'company-001',
      'id': 'user-002',
    },
    {
      'email': 'employee@abc.fi',
      'password': 'employee123',
      'firstName': 'Liisa',
      'lastName': 'Virtanen',
      'role': 'employee',
      'companyId': 'company-001',
      'id': 'user-003',
    },
  ];

  // Luo käyttäjät Firebase Auth:iin ja Firestoreen
  for (final userData in demoUsers) {
    try {
      // Yritä kirjautua sisään ensin
      await restService.signInWithEmailAndPassword(
        userData['email'] as String,
        userData['password'] as String,
      );
      
      // Kirjautuminen onnistui, käyttäjä on jo olemassa
      debugPrint('Käyttäjä on jo olemassa: ${userData['email']}');
      
    } on FirebaseAuthException catch (e) {
      if (e.message == 'EMAIL_NOT_FOUND' || e.message == 'INVALID_PASSWORD') {
        // Käyttäjää ei löydy, luodaan uusi
        debugPrint('Luodaan käyttäjä: ${userData['email']}');
        
        try {
          await restService.createUserWithEmailAndPassword(
            userData['email'] as String,
            userData['password'] as String,
            userData['firstName'] as String,
            userData['lastName'] as String,
          );
          
          // Luo käyttäjädokumentti Firestoreen
          final userDoc = {
            'id': restService.localId,
            'email': userData['email'],
            'firstName': userData['firstName'],
            'lastName': userData['lastName'],
            'role': userData['role'],
            'companyId': userData['companyId'],
            'isActive': true,
            'createdAt': DateTime.now().toIso8601String(),
          };
          
          await restService.setDocument('users', userData['id'] as String, userDoc);
          debugPrint('Käyttäjä luotu: ${userData['email']}');
          
        } catch (createError) {
          debugPrint('Virhe käyttäjää luodessa: $createError');
        }
      } else {
        debugPrint('Virhe: ${e.message}');
      }
    } catch (e) {
      debugPrint('Odottamaton virhe: $e');
    }
  }

  debugPrint('Käyttäjät tarkistettu!');

  // Luo companies-kokoelma
  try {
    // Tarkista onko yritykset jo olemassa
    await restService.getDocument('companies', 'company-tuusula');
  } catch (e) {
    // Luo yritykset
    await restService.setDocument('companies', 'company-tuusula', {
      'name': 'Tuusulan Kylmähuolto Oy',
      'isActive': true,
      'enabledFeatures': [],
      'createdAt': DateTime.now().toIso8601String(),
    });
    
    await restService.setDocument('companies', 'company-001', {
      'name': 'ABC Oy',
      'isActive': true,
      'enabledFeatures': ['forms', 'tasks'],
      'createdAt': DateTime.now().toIso8601String(),
    });
    
    debugPrint('Yritykset luotu!');
  }

  // Kirjaudu ulos
  restService.signOut();
  
  debugPrint('Firebase alustus valmis!');
}
