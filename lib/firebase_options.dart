import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'JeevanRakshak is configured for Android and iOS only in this workspace.',
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA2zn7RwiVAL-cx1olAYOn6a6pv0V2gV8A',
    appId: '1:436771666468:android:4c0bad26c7b84e6a3e76b1',
    messagingSenderId: '436771666468',
    projectId: 'jeevanrakshak-18812',
    databaseURL:
        'https://jeevanrakshak-18812-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'jeevanrakshak-18812.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAhvIZ44Z0D8fHhxY4juonVqTuR6EGnXPk',
    appId: '1:436771666468:ios:ff217ad521dc18083e76b1',
    messagingSenderId: '436771666468',
    projectId: 'jeevanrakshak-18812',
    databaseURL:
        'https://jeevanrakshak-18812-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'jeevanrakshak-18812.firebasestorage.app',
    iosBundleId: 'com.jeevanrakshak',
  );
}
