import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Ambiente do build. Definido na compilação:
///   flutter build web --dart-define=APP_ENV=prod
/// Sem a flag, usa o ambiente de desenvolvimento.
const String kAppEnv = String.fromEnvironment('APP_ENV', defaultValue: 'dev');

class DefaultFirebaseOptions {
  static bool get isProd => kAppEnv == 'prod';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return isProd ? prod : dev;
    throw UnsupportedError('Primeira Descida está configurado só para a web.');
  }

  /// Desenvolvimento: projeto `primeira-descida`.
  static const FirebaseOptions dev = FirebaseOptions(
    apiKey: 'AIzaSyBd300ZWLHVY5UOj9T3JdZ32pGrTy98OzE',
    appId: '1:437184155529:web:f8847453658b64cad39b58',
    messagingSenderId: '437184155529',
    projectId: 'primeira-descida',
    authDomain: 'primeira-descida.firebaseapp.com',
    storageBucket: 'primeira-descida.firebasestorage.app',
    measurementId: 'G-20GNBY9V9Z',
  );

  /// Produção: projeto `primeira-descida-prod`.
  static const FirebaseOptions prod = FirebaseOptions(
    apiKey: 'AIzaSyBwNPckwx6Gqjk4HW0lekQyiRr5bnF_6cM',
    appId: '1:1011686800621:web:69c3f82032d680e39420e4',
    messagingSenderId: '1011686800621',
    projectId: 'primeira-descida-prod',
    authDomain: 'primeira-descida-prod.firebaseapp.com',
    storageBucket: 'primeira-descida-prod.firebasestorage.app',
  );
}
