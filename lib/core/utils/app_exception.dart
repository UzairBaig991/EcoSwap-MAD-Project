import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

/// A user-presentable error.
class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

/// Converts any thrown error (Firebase or otherwise) into a short message that
/// can be shown to the user.
String friendlyError(Object error) {
  if (error is AppException) return error.message;

  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'That email address looks invalid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Incorrect email or password. If you signed up with Google, use "Continue with Google".';
      case 'email-already-in-use':
        return 'An account already exists for this email. Try signing in instead.';
      case 'weak-password':
        return 'Please choose a stronger password (at least 6 characters).';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled in the Firebase console (Authentication > Sign-in method).';
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
        return 'Sign-in was cancelled.';
      case 'popup-blocked':
        return 'The sign-in popup was blocked by your browser. Allow popups and try again.';
      case 'requires-recent-login':
        return 'Please sign out and sign in again to do this.';
    }
    return error.message ?? 'Authentication failed (${error.code}).';
  }

  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'Permission denied by the database. Make sure the Firestore rules from '
            'firestore.rules are published in the Firebase console.';
      case 'unavailable':
        return 'The server is unreachable. Check your internet connection.';
      case 'not-found':
        return 'This item no longer exists.';
      case 'failed-precondition':
        return error.message ?? 'The database needs an index for this query.';
      case 'resource-exhausted':
        return 'Daily database quota reached. Please try again later.';
      case 'invalid-argument':
        return 'The data is too large or invalid. Try using fewer or smaller photos.';
    }
    return error.message ?? 'Something went wrong (${error.code}).';
  }

  if (error is PlatformException) {
    switch (error.code) {
      case 'camera_access_denied':
        return 'Camera access is turned off. Allow it for EcoSwap in your phone settings.';
      case 'photo_access_denied':
        return 'Photo access is turned off. Allow it for EcoSwap in your phone settings.';
      case 'no_available_camera':
        return 'No camera was found on this device.';
    }
    return error.message ?? 'Something went wrong on this device (${error.code}).';
  }

  if (error is TimeoutException) {
    return 'This is taking too long. Check your internet connection and try again.';
  }

  final text = error.toString().replaceFirst('Exception: ', '');
  return text.isEmpty ? 'Something went wrong. Please try again.' : text;
}
