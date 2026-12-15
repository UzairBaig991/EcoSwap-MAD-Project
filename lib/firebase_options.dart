import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase configuration for EcoSwap.
///
/// * Web: read from environment variables when the app is built. On Vercel they
///   are set under Settings > Environment Variables; on a computer they come
///   from the `.env` file (see `.env.example`):
///   `flutter run -d chrome --dart-define-from-file=.env`
/// * Android and iOS: the same values as `android/app/google-services.json` and
///   `ios/Runner/GoogleService-Info.plist`.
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

  static const FirebaseOptions _web = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_APP_ID'),
    messagingSenderId: String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID'),
    projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
    authDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
    storageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
  );

  static FirebaseOptions get web {
    if (_web.apiKey.isEmpty || _web.appId.isEmpty || _web.projectId.isEmpty) {
      throw StateError(
        'The Firebase environment variables are missing. '
        'Build with --dart-define-from-file=.env (see .env.example).',
      );
    }
    return _web;
  }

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
