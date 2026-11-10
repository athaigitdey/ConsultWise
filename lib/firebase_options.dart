import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] 
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDhf_mQ5VS_8ZyJfN0cOBPjeHIJhVS7JRQ',
    appId: '1:190847399886:web:7226dcb7edb5024ea49d9f',
    messagingSenderId: '190847399886',
    projectId: 'consultation-university',
    authDomain: 'consultation-university.firebaseapp.com',
    storageBucket: 'consultation-university.firebasestorage.app',
    measurementId: 'G-GNC2S6HXHY',
  );
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDC7nB_CyajNnMX_ANZPIvglnZrbsxsd-s',
    appId: '1:190847399886:android:1de8b9fd20adf7c3a49d9f',
    messagingSenderId: '190847399886',
    projectId: 'consultation-university',
    storageBucket: 'consultation-university.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDgZZNNvTDy8Sd7Kni6MtNzyNilF0MYobI',
    appId: '1:190847399886:ios:077375ba3a8533b5a49d9f',
    messagingSenderId: '190847399886',
    projectId: 'consultation-university',
    storageBucket: 'consultation-university.firebasestorage.app',
    iosBundleId: 'com.example.consultationApp',
  );
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDgZZNNvTDy8Sd7Kni6MtNzyNilF0MYobI',
    appId: '1:190847399886:ios:077375ba3a8533b5a49d9f',
    messagingSenderId: '190847399886',
    projectId: 'consultation-university',
    storageBucket: 'consultation-university.firebasestorage.app',
    iosBundleId: 'com.example.consultationApp',
  );
  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDhf_mQ5VS_8ZyJfN0cOBPjeHIJhVS7JRQ',
    appId: '1:190847399886:web:9944bf478e5a3a7da49d9f',
    messagingSenderId: '190847399886',
    projectId: 'consultation-university',
    authDomain: 'consultation-university.firebaseapp.com',
    storageBucket: 'consultation-university.firebasestorage.app',
    measurementId: 'G-4BVV53MQ4W',
  );
}
