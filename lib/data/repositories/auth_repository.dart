import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/utils/app_exception.dart';
import '../../firebase_options.dart';
import '../models/user_model.dart';

class AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  AuthRepository(this._auth, this._db);

  bool _googleInitialized = false;

  /// Name typed on the sign-up form. The app notices the new account before
  /// [register] can save the name, so it is kept here for whichever call
  /// creates the profile first.
  String? _pendingName;

  /// Profile creations in progress, so one account is never created twice.
  final _ensuring = <String, Future<void>>{};

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signInWithEmail(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    await ensureUserDocument(cred.user!);
  }

  Future<void> register({required String name, required String email, required String password}) async {
    _pendingName = name.trim();
    final User user;
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      user = cred.user!;
      await ensureUserDocument(user);
    } finally {
      _pendingName = null;
    }
    await user.updateDisplayName(name.trim());
    try {
      await user.sendEmailVerification();
    } catch (e) {
      debugPrint('Verification email not sent: $e');
    }
  }

  Future<void> signInWithGoogle() async {
    UserCredential cred;
    if (kIsWeb) {
      final provider = GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'});
      cred = await _auth.signInWithPopup(provider);
    } else {
      final google = GoogleSignIn.instance;
      if (!_googleInitialized) {
        await google.initialize(
          serverClientId: DefaultFirebaseOptions.googleWebClientId,
          clientId: defaultTargetPlatform == TargetPlatform.iOS
              ? DefaultFirebaseOptions.googleIosClientId
              : null,
        );
        _googleInitialized = true;
      }
      try {
        final account = await google.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null) {
          throw const AppException('Google did not return an ID token. Please try again.');
        }
        cred = await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) {
          throw const AppException('Sign-in was cancelled.');
        }
        throw AppException(
          'Google sign-in failed (${e.code.name}). On Android, make sure this '
          "computer's SHA-1 key is added to the Firebase project.",
        );
      }
    }
    await ensureUserDocument(cred.user!);
  }

  Future<void> sendPasswordReset(String email) => _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> resendVerificationEmail() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  Future<bool> reloadEmailVerified() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> signOut() async {
    if (!kIsWeb && _googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }

  /// Creates the `users/{uid}` profile document if it does not exist yet.
  Future<void> ensureUserDocument(User user) =>
      _ensuring[user.uid] ??= _createProfileIfMissing(user).whenComplete(() {
        _ensuring.remove(user.uid);
      });

  Future<void> _createProfileIfMissing(User user) async {
    final ref = _db.collection('users').doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;

    final name =
        _pendingName ??
        user.displayName ??
        (user.email != null ? user.email!.split('@').first : 'EcoSwapper');

    final profile = UserModel(
      uid: user.uid,
      email: user.email ?? '',
      displayName: name,
      photoUrl: user.photoURL,
      createdAt: DateTime.now(),
    );
    await ref.set(profile.toNewDocument());
  }
}
