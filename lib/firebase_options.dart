import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    throw UnsupportedError('Primeira Descida está configurado só para a web.');
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBd300ZWLHVY5UOj9T3JdZ32pGrTy98OzE',
    appId: '1:437184155529:web:f8847453658b64cad39b58',
    messagingSenderId: '437184155529',
    projectId: 'primeira-descida',
    authDomain: 'primeira-descida.firebaseapp.com',
    storageBucket: 'primeira-descida.firebasestorage.app',
    measurementId: 'G-20GNBY9V9Z',
  );
}
