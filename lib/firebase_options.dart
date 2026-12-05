import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

/// Firebase configuration generated from android/app/google-services.json
/// for project "greensnapprototype".
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD9R2oMAKJFYWN_mRrJMJ9_4OYEHKYGjfY',
    appId: '1:851599697685:android:ade1b23e31552b94b62b1c',
    messagingSenderId: '851599697685',
    projectId: 'greensnapprototype',
    storageBucket: 'greensnapprototype.firebasestorage.app',
  );
}
