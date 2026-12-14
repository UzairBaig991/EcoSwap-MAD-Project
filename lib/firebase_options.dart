import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase configuration for project `ecoswap-cf004`.
///
/// Values come from `android/app/google-services.json` and
/// `ios/Runner/GoogleService-Info.plist`.
///
/// NOTE (web): the Firebase project has no Web app registered yet, so the web
/// build re-uses the Android app id. Auth and Firestore work with this, but
/// for production register a Web app in the Firebase console
/// (Project settings -> Your apps -> Add app -> Web) and paste its `appId` here.
class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static const String _projectId = 'ecoswap-cf004';
  static const String _senderId = '892620643197';
  static const String _storageBucket = 'ecoswap-cf004.firebasestorage.app';

  /// OAuth "web client" (client_type 3) - needed by Google Sign-In on Android.
  static const String googleWebClientId =
      '892620643197-2bvofdii5afgcdukmemgvs9tqi5bdhs5.apps.googleusercontent.com';

  /// OAuth iOS client - needed by Google Sign-In on iOS.
  static const String googleIosClientId =
      '892620643197-9go1j5723pm22k81alfhl6f9539nd2ks.apps.googleusercontent.com';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD6TsigHDexQW9PjvDHFpRKV4xc3lbVK-Q',
    appId: '1:892620643197:android:35de7701e6361e0892ca14',
    messagingSenderId: _senderId,
    projectId: _projectId,
    authDomain: 'ecoswap-cf004.firebaseapp.com',
    storageBucket: _storageBucket,
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD6TsigHDexQW9PjvDHFpRKV4xc3lbVK-Q',
    appId: '1:892620643197:android:35de7701e6361e0892ca14',
    messagingSenderId: _senderId,
    projectId: _projectId,
    storageBucket: _storageBucket,
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDjIC7LQ1q9sWMJSYUTurH_8pw8-ULNhKQ',
    appId: '1:892620643197:ios:acd0cb72e0f1451692ca14',
    messagingSenderId: _senderId,
    projectId: _projectId,
    storageBucket: _storageBucket,
    iosClientId: googleIosClientId,
    iosBundleId: 'com.ecoswap.app',
  );
}
