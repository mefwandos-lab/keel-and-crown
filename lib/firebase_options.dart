// Firebase settings for project keel-and-crown-app. These values are
// public identifiers (they ship inside every app build); access to data
// is controlled by firestore.rules and storage.rules.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'Keel & Crown runs on iOS and Android only. For a preview '
          'elsewhere, run with --dart-define=KC_DEMO=true.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBuDZrm4_93VCMPsfFQF6LkHIAbiiVO3xA',
    appId: '1:762139409988:android:c99252f7c2c1cf2cc30611',
    messagingSenderId: '762139409988',
    projectId: 'keel-and-crown-app',
    storageBucket: 'keel-and-crown-app.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBIqi0VJEt8q8y_yhF-SjXpzFZiYiq0yzw',
    appId: '1:762139409988:ios:9fd86e5aafc240a5c30611',
    messagingSenderId: '762139409988',
    projectId: 'keel-and-crown-app',
    storageBucket: 'keel-and-crown-app.firebasestorage.app',
    iosClientId:
        '762139409988-7u0cecn4i325262n5be9mrl1emg7v95g.apps.googleusercontent.com',
    iosBundleId: 'com.keelandcrown.keelCrown',
  );
}
