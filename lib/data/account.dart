import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../l10n/strings.dart';
import 'firestore_backend.dart';
import 'workspaces.dart';

class OwnedWorkspaceException implements Exception {}

/// Sign-in through Firebase, with Google or an email and password.
/// Google uses google_sign_in on Android and Firebase's popup on the web.
abstract final class Account {
  /// Other platforms have no Firebase configuration and keep data on the device.
  static bool get supported =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.android;

  static FirebaseAuth get _auth => FirebaseAuth.instance;

  /// Call once, after Firebase is initialised.
  static Future<void> init() async {
    if (!kIsWeb) await GoogleSignIn.instance.initialize();
  }

  static bool _isCancel(Object e) =>
      (e is GoogleSignInException &&
          e.code == GoogleSignInExceptionCode.canceled) ||
      (e is FirebaseAuthException &&
          (e.code == 'popup-closed-by-user' ||
              e.code == 'cancelled-popup-request'));

  static Future<AuthCredential> _googleCredential() async {
    final account = await GoogleSignIn.instance.authenticate();
    return GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
  }

  /// Returns false if the user closed the Google dialog.
  static Future<bool> signIn() async {
    try {
      if (kIsWeb) {
        await _auth.signInWithPopup(GoogleAuthProvider());
      } else {
        await _auth.signInWithCredential(await _googleCredential());
      }
      return true;
    } catch (e) {
      if (_isCancel(e)) return false;
      rethrow;
    }
  }

  /// Returns false while changes are still waiting to be uploaded, so they aren't lost.
  static Future<bool> signOut() async {
    if (!await FirestoreBackend.flush()) return false;
    if (!kIsWeb) await GoogleSignIn.instance.signOut();
    await _auth.signOut();
    return true;
  }

  static bool _hasProvider(String id) =>
      _auth.currentUser?.providerData.any((p) => p.providerId == id) ?? false;

  static bool get usesGoogle => _hasProvider(GoogleAuthProvider.PROVIDER_ID);
  static bool get usesPassword => _hasProvider(EmailAuthProvider.PROVIDER_ID);

  /// Email accounts whose address hasn't been confirmed yet.
  static bool get needsVerification =>
      usesPassword && !(_auth.currentUser?.emailVerified ?? true);

  /// Firebase's emails go out in the app's language.
  static Future<void> _useAppLanguage() => _auth.setLanguageCode(S.lang.name);

  static Future<void> signInWithEmail(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  /// Also sends the confirmation email; failing to send it doesn't undo the sign-up.
  static Future<void> createAccount(String email, String password) async {
    await _useAppLanguage();
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    try {
      await result.user?.sendEmailVerification();
    } catch (e) {
      debugPrint('Could not send the confirmation email: $e');
    }
  }

  static Future<void> resendVerification() async {
    await _useAppLanguage();
    await _auth.currentUser?.sendEmailVerification();
  }

  /// Picks up a confirmation made in the email app since the last start.
  static Future<void> refreshUser() async {
    try {
      await _auth.currentUser?.reload();
    } catch (e) {
      debugPrint('Could not refresh the user: $e');
    }
  }

  /// Firebase doesn't reveal whether an account exists, so callers can't either.
  static Future<void> sendPasswordReset(String email) async {
    await _useAppLanguage();
    await _auth.sendPasswordResetEmail(email: email);
  }

  static bool isWrongPassword(Object e) =>
      e is FirebaseAuthException &&
      (e.code == 'invalid-credential' || e.code == 'wrong-password');

  /// User-facing text for a sign-in or account error.
  static String messageFor(Object e) => switch (e) {
    FirebaseAuthException(
      code: 'invalid-credential' || 'wrong-password' || 'user-not-found',
    ) =>
      S.wrongCredentials,
    FirebaseAuthException(code: 'invalid-email') => S.emailInvalid,
    FirebaseAuthException(code: 'email-already-in-use') => S.emailInUse,
    FirebaseAuthException(
      code: 'weak-password' || 'password-does-not-meet-requirements',
    ) =>
      S.weakPassword,
    FirebaseAuthException(code: 'too-many-requests') => S.tooManyRequests,
    FirebaseAuthException(code: 'network-request-failed') => S.noConnection,
    _ => '${S.signInFailed}\n$e',
  };

  /// Deletes the user's data and account after they confirm who they are: with Google,
  /// or with [password] for email accounts. Returns false if they cancel.
  static Future<bool> deleteAccount({String? password}) async {
    final user = _auth.currentUser!;
    final workspaces = Workspaces(user.uid);
    final memberships = await workspaces.list();
    if (memberships.any((workspace) => workspace.isOwner)) {
      throw OwnedWorkspaceException();
    }
    try {
      if (password != null) {
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: user.email!, password: password),
        );
      } else if (kIsWeb) {
        await user.reauthenticateWithPopup(GoogleAuthProvider());
      } else {
        await user.reauthenticateWithCredential(await _googleCredential());
      }
    } catch (e) {
      if (_isCancel(e)) return false;
      rethrow;
    }
    if (!await FirestoreBackend.flush()) {
      throw StateError('Pending data has not synced.');
    }
    for (final workspace in memberships) {
      await workspaces.removeMember(workspace.id, user.uid);
    }
    await FirestoreBackend(user.uid).deleteAll();
    await user.delete();
    if (!kIsWeb) await GoogleSignIn.instance.signOut();
    return true;
  }
}
