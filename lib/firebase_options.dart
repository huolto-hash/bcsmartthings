import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

/// Firebase-asetukset eri alustoille.
class DefaultFirebaseOptions {
  /// Palauttaa nykyisen alustan Firebase-asetukset.
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return ios;
    }
    if (defaultTargetPlatform == TargetPlatform.windows) {
      return windows;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions have not been configured for this platform.',
    );
  }

  /// Web-alustan Firebase-asetukset.
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCywhoMP255cPXGO72xEgufGv-N1lHB7UI',
    appId: '1:1022468826970:web:77c7e6e54d1c7d8b373563',
    messagingSenderId: '1022468826970',
    projectId: 'bc-smart-things',
    authDomain: 'bc-smart-things.firebaseapp.com',
    storageBucket: 'bc-smart-things.firebasestorage.app',
  );

  /// Android-alustan Firebase-asetukset.
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCywhoMP255cPXGO72xEgufGv-N1lHB7UI',
    appId: '1:1022468826970:android:8f9a3b41c7d4a63f373563',
    messagingSenderId: '1022468826970',
    projectId: 'bc-smart-things',
    authDomain: 'bc-smart-things.firebaseapp.com',
    storageBucket: 'bc-smart-things.firebasestorage.app',
  );

  /// iOS-alustan Firebase-asetukset.
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCywhoMP255cPXGO72xEgufGv-N1lHB7UI',
    appId: '1:1022468826970:ios:77c7e6e54d1c7d8b373563',
    messagingSenderId: '1022468826970',
    projectId: 'bc-smart-things',
    authDomain: 'bc-smart-things.firebaseapp.com',
    storageBucket: 'bc-smart-things.firebasestorage.app',
    iosBundleId: 'com.example.bcSmartThings',
  );

  /// Windows-alustan Firebase-asetukset.
  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyCywhoMP255cPXGO72xEgufGv-N1lHB7UI',
    appId: '1:1022468826970:web:77c7e6e54d1c7d8b373563',
    messagingSenderId: '1022468826970',
    projectId: 'bc-smart-things',
    authDomain: 'bc-smart-things.firebaseapp.com',
    storageBucket: 'bc-smart-things.firebasestorage.app',
  );
}
