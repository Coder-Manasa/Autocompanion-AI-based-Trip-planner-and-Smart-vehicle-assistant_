import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Mirrors the existing AutoCompanion Firebase project configuration.
/// Run `flutterfire configure` locally if adding custom Android/iOS SHA fingerprints.
class DefaultFirebaseOptions {
  static const String firestoreDatabaseId =
      'ai-studio-c805048c-a341-4385-9133-b06e5e2ac387';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return web;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDPUeakb2Uo7LxOlhr72OpKSmBOgQemSCc',
    appId: '1:387369171492:web:699f7539fe4bb9cc4db6b1',
    messagingSenderId: '387369171492',
    projectId: 'vehicle-authentication-acc85',
    authDomain: 'vehicle-authentication-acc85.firebaseapp.com',
    storageBucket: 'vehicle-authentication-acc85.firebasestorage.app',
  );
}
