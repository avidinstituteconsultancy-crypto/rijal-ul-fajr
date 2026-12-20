import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return ios;
    }

    throw UnsupportedError(
      'Firebase is currently configured for iOS only.',
    );
  }

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAQAWWwn1q81Fy_3Ok4KJH5Eq4FdeoDA7s',
    appId: '1:311261239039:ios:ccdf7de90d476d8be69eca',
    messagingSenderId: '311261239039',
    projectId: 'rijal-ul-fajr-571ee',
    iosBundleId: 'com.aistudio.rijalAlFajr',
  );
}
