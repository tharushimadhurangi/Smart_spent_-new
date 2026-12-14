import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccountDeletionService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  // Enable only after backend deployment and testing.
  static const bool backendReady = false;

  bool _isDeleting = false;

  bool get isDeleting => _isDeleting;

  User get currentUser {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Please sign in first.');
    }

    return user;
  }

  bool get supportsPasswordAuthentication {
    return _auth.currentUser?.providerData.any(
          (provider) => provider.providerId == 'password',
        ) ??
        false;
  }

  Future<void> reauthenticateWithPassword(
    String password,
  ) async {
    final user = currentUser;
    final email = user.email;

    if (email == null || email.isEmpty) {
      throw StateError('Email address unavailable.');
    }

    if (password.isEmpty) {
      throw ArgumentError('Password is required.');
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );

    await user.reauthenticateWithCredential(credential);
  }

  Future<void> clearLocalUserData(String uid) async {
    final prefs = await SharedPreferences.getInstance();

    final keys = [
      'smartspent_transactions_user_$uid',
      'smartspent_bank_accounts_v2_user_$uid',
      'smartspent_custom_categories_user_$uid',
      'smartspent_firestore_migrated_$uid',
      'smartspent_bank_accounts_migrated_$uid',
      'smartspent_categories_migrated_$uid',
    ];

    for (final key in keys) {
      final removed = await prefs.remove(key);

      if (!removed && prefs.containsKey(key)) {
        throw StateError(
          'Local data cleanup could not be completed.',
        );
      }
    }
  }

  Future<void> deleteAccount({
    required String confirmation,
    required String password,
  }) async {
    if (!backendReady) {
      throw StateError(
        'Account deletion backend is not available yet.',
      );
    }

    if (_isDeleting) {
      throw StateError('Deletion is already in progress.');
    }

    if (confirmation.trim() != 'DELETE') {
      throw ArgumentError('Type DELETE to confirm.');
    }

    if (password.isEmpty) {
      throw ArgumentError('Password is required.');
    }

    if (!supportsPasswordAuthentication) {
      throw StateError(
        'Additional identity verification is required.',
      );
    }

    final user = currentUser;
    final uid = user.uid;

    _isDeleting = true;

    try {
      await reauthenticateWithPassword(password);

      if (_auth.currentUser?.uid != uid) {
        throw StateError('Authentication session changed.');
      }

      await user.getIdToken(true);

      if (_auth.currentUser?.uid != uid) {
        throw StateError('Authentication session changed.');
      }

      final callable = _functions.httpsCallable(
        'deleteUserAccount',
        options: HttpsCallableOptions(
          timeout: const Duration(minutes: 5),
        ),
      );

      final result = await callable.call({
        'confirmation': 'DELETE',
        'expectedUid': uid,
      });

      final data = result.data;

      if (data is! Map || data['success'] != true) {
        throw StateError(
          'Account deletion has not been confirmed.',
        );
      }

      try {
        await clearLocalUserData(uid);
      } catch (_) {
        throw StateError(
          'Server deletion was confirmed, but local '
          'data cleanup failed. Please contact support.',
        );
      } finally {
        if (_auth.currentUser?.uid == uid) {
          await _auth.signOut();
        }
      }
    } finally {
      _isDeleting = false;
    }
  }

  String getErrorMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect password.';

        case 'requires-recent-login':
          return 'Please sign in again.';

        case 'network-request-failed':
          return 'Check your internet connection.';

        case 'too-many-requests':
          return 'Too many attempts. Try again later.';

        default:
          return 'Authentication failed.';
      }
    }

    if (error is FirebaseFunctionsException) {
      switch (error.code) {
        case 'unauthenticated':
          return 'Please sign in again.';

        case 'permission-denied':
          return 'Deletion request is not authorized.';

        case 'not-found':
        case 'unimplemented':
          return 'Deletion service is unavailable.';

        case 'deadline-exceeded':
        case 'unavailable':
        case 'internal':
          return 'Deletion status could not be confirmed. '
              'Contact support before retrying.';

        default:
          return 'Account deletion could not be confirmed.';
      }
    }

    if (error is StateError) {
      return error.message.toString();
    }

    if (error is ArgumentError) {
      return error.message.toString();
    }

    return 'An unexpected error occurred.';
  }
}
