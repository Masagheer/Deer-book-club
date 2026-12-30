import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/services/safety_service.dart';

// ─────────────────────────────── switches ───────────────────────────────
// A button only shows once its sign-in can work: the stores turn down apps
// with buttons that do nothing.

/// From Google Cloud > Google Auth Platform > Clients. These two names are not
/// secret. The Web one is what Supabase checks, on Android too. An iPhone also
/// needs the iOS one written backwards in ios/Runner/Info.plist
/// (CFBundleURLSchemes), or the app closes when Google opens.
const kGoogleWebClientId =
    '716254964705-7ni287mlmils5f83ttn3a9ganc2ckfbo.apps.googleusercontent.com';
const kGoogleIosClientId =
    '716254964705-2mc53erjaobd6jmbraaobtqf49s19ti4.apps.googleusercontent.com';

/// True once "Sign in with Apple" is ticked for com.deerbookclub.app in the
/// Apple Developer account, and Apple is switched on in Supabase.
const kAppleSignInReady = false;

/// Which buttons this phone gets.
///
/// Apple is for iPhones and iPads only. Google waits for Apple there, because
/// Apple refuses apps that offer Google without it (rule 4.8).
({bool google, bool apple}) socialSignInFor(
  TargetPlatform platform, {
  String webClientId = kGoogleWebClientId,
  String iosClientId = kGoogleIosClientId,
  bool appleReady = kAppleSignInReady,
}) =>
    switch (platform) {
      TargetPlatform.android => (google: webClientId.isNotEmpty, apple: false),
      TargetPlatform.iOS => (
          google:
              appleReady && webClientId.isNotEmpty && iosClientId.isNotEmpty,
          apple: appleReady,
        ),
      _ => (google: false, apple: false),
    };

/// The person closed Google's or Apple's window. Nothing went wrong.
class SocialSignInCancelled implements Exception {
  const SocialSignInCancelled();
}

class SocialAuthService {
  SocialAuthService._();

  static GoTrueClient get _auth => Supabase.instance.client.auth;

  // Lets Supabase check that a token was made for this app, just now. Google's
  // package takes it once per launch, Apple gets a new one every time.
  static String? _googleNonce;

  static String _hash(String nonce) =>
      sha256.convert(utf8.encode(nonce)).toString();

  // ---------- GOOGLE ----------
  static Future<void> signInWithGoogle() async {
    final google = GoogleSignIn.instance;
    var nonce = _googleNonce;
    if (nonce == null) {
      nonce = _auth.generateRawNonce();
      await google.initialize(
        clientId: defaultTargetPlatform == TargetPlatform.iOS
            ? kGoogleIosClientId
            : null,
        serverClientId: kGoogleWebClientId,
        nonce: _hash(nonce),
      );
      _googleNonce = nonce;
    }

    final GoogleSignInAccount account;
    try {
      account = await google.authenticate();
    } on GoogleSignInException catch (e) {
      // Android also says "canceled" when the app's SHA-1 is missing in Google
      // Cloud, so keep the details in the log.
      debugPrint('GOOGLE SIGN-IN: ${e.code} ${e.description}');
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const SocialSignInCancelled();
      }
      rethrow;
    }

    final idToken = account.authentication.idToken;
    if (idToken == null) throw Exception('No Google ID token found.');
    await _auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      nonce: nonce,
    );

    // Supabase keeps the login from here. Forgetting Google's side makes it ask
    // which account to use next time, which "Add account" needs.
    try {
      await google.signOut();
    } catch (e) {
      debugPrint('GOOGLE SIGN-OUT: $e');
    }
  }

  // ---------- APPLE (iPhone and iPad) ----------
  static Future<void> signInWithApple() async {
    final nonce = _auth.generateRawNonce();
    final credential = await _askApple(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: _hash(nonce),
    );

    final idToken = credential.identityToken;
    if (idToken == null) throw Exception('No Apple ID token found.');
    await _auth.signInWithIdToken(
      provider: OAuthProvider.apple,
      idToken: idToken,
      nonce: nonce,
    );

    // Apple only sends the name the first time. It is used to suggest a
    // username, so a failure here must not stop the sign-in.
    final name = [credential.givenName, credential.familyName]
        .where((e) => e != null && e.isNotEmpty)
        .join(' ');
    if (name.isEmpty) return;
    try {
      await _auth.updateUser(UserAttributes(data: {'full_name': name}));
    } catch (e) {
      debugPrint('APPLE NAME: $e');
    }
  }

  static Future<AuthorizationCredentialAppleID> _askApple({
    List<AppleIDAuthorizationScopes> scopes = const [],
    String? nonce,
  }) async {
    try {
      return await SignInWithApple.getAppleIDCredential(
          scopes: scopes, nonce: nonce);
    } on SignInWithAppleAuthorizationException catch (e) {
      debugPrint('APPLE SIGN-IN: ${e.code} ${e.message}');
      if (e.code == AuthorizationErrorCode.canceled) {
        throw const SocialSignInCancelled();
      }
      rethrow;
    }
  }

  /// Apple wants an app to give up its access when an account is deleted. That
  /// takes a fresh code from Apple, which the delete-account function trades in.
  ///
  /// Null when the account has no Apple sign-in, this phone can't ask Apple, or
  /// Apple didn't answer: the account must still be deleted then. Throws
  /// [SocialSignInCancelled] when the person changed their mind.
  static Future<String?> appleCodeForDeletion() async {
    if (defaultTargetPlatform != TargetPlatform.iOS ||
        !signInMethods.contains('apple')) {
      return null;
    }
    try {
      return (await _askApple()).authorizationCode;
    } on SocialSignInCancelled {
      rethrow;
    } catch (e) {
      debugPrint('APPLE CODE: $e');
      return null;
    }
  }

  // ---------- THE ACCOUNT ----------

  /// 'email', 'google', 'apple': the ways into the current account.
  static List<String> get signInMethods {
    final meta = _auth.currentUser?.appMetadata;
    final all = meta?['providers'];
    if (all is List) return all.map((e) => '$e').toList();
    final one = meta?['provider'];
    return one is String ? [one] : const [];
  }

  /// Someone new came in through Google or Apple, which know no username. Their
  /// profile has a made-up one until they pick.
  static bool get needsUsername {
    final user = _auth.currentUser;
    if (user == null) return false;
    final name = user.userMetadata?['username'];
    return name is! String || name.trim().isEmpty;
  }

  /// Marks the username as picked, and the rules as agreed to.
  static Future<void> finishNewAccount(String username) => _auth.updateUser(
      UserAttributes(data: {'username': username, ...SafetyService.termsAccepted}));
}
