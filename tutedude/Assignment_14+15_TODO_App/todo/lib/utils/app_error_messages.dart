import 'package:firebase_auth/firebase_auth.dart';

/// Converts internal SDK failures into safe, actionable messages for users.
/// Never display raw exception text, stack traces, document paths or SDK codes.
class AppErrorMessages {
  AppErrorMessages._();

  static String from(
    Object error, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          return 'The email address or password is incorrect. Check your details and try again.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'user-disabled':
          return 'This account is currently disabled. Please contact support.';
        case 'email-already-in-use':
          return 'An account already exists with this email address. Try signing in instead.';
        case 'weak-password':
          return 'Choose a stronger password with at least 6 characters.';
        case 'too-many-requests':
          return 'Too many attempts were made. Please wait a while and try again.';
        case 'network-request-failed':
          return 'Could not connect. Check your internet connection and try again.';
        case 'operation-not-allowed':
          return 'This sign-in method is temporarily unavailable. Please contact support.';
        case 'requires-recent-login':
          return 'For your security, sign in again before making this change.';
        case 'account-exists-with-different-credential':
          return 'An account already exists with this email using a different sign-in method.';
        default:
          return fallback;
      }
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to complete this action. Check your access or contact the group administrator.';
        case 'unauthenticated':
          return 'Your session has expired. Please sign in again.';
        case 'unavailable':
        case 'network-request-failed':
          return 'The service is temporarily unavailable. Check your connection and try again.';
        case 'deadline-exceeded':
          return 'The request took too long. Please try again.';
        case 'resource-exhausted':
          return 'The service is receiving too many requests. Please try again shortly.';
        case 'not-found':
          return 'The requested item could not be found. It may have been deleted.';
        case 'already-exists':
          return 'This item already exists.';
        case 'failed-precondition':
          return 'This action cannot be completed in the current state. Refresh and try again.';
        case 'cancelled':
          return 'The operation was cancelled. You can try again.';
        default:
          return fallback;
      }
    }

    return fallback;
  }

  static String passwordResetGenericSuccess() =>
      'If an account exists for this email address, a password recovery link will be sent.';
}
