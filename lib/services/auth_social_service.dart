import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The button is hidden until its sign-in works: the stores turn down apps with
/// buttons that only say "coming soon".
const kGoogleSignInReady = false;
const kAppleSignInReady = false;

class SocialAuthService {
  static final _supabase = Supabase.instance.client;
  static bool _googleInitialized = false;

  // ---------- GOOGLE ----------
  static Future<void> signInWithGoogle() async {
    const webClientId = 'YOUR_WEB_CLIENT_ID.apps.googleusercontent.com';
    const iosClientId = 'YOUR_IOS_CLIENT_ID.apps.googleusercontent.com';

    final googleSignIn = GoogleSignIn.instance;
    if (!_googleInitialized) {
      await googleSignIn.initialize(
        clientId: Platform.isIOS ? iosClientId : null,
        serverClientId: webClientId,
      );
      _googleInitialized = true;
    }

    final googleUser = await googleSignIn.authenticate();
    final idToken = googleUser.authentication.idToken;
    if (idToken == null) throw Exception('No Google ID token found.');

    await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
    );
  }

  // ---------- APPLE (iOS) ----------
  static Future<void> signInWithApple() async {
    final rawNonce = _supabase.auth.generateRawNonce();
    final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();

    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: hashedNonce,
    );

    final idToken = credential.identityToken;
    if (idToken == null) throw Exception('No Apple ID token found.');

    await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.apple,
      idToken: idToken,
      nonce: rawNonce,
    );

    // Apple only sends the name on the FIRST sign-in, so save it now.
    final name = [credential.givenName, credential.familyName]
        .where((e) => e != null && e.isNotEmpty)
        .join(' ');
    if (name.isNotEmpty) {
      await _supabase.auth.updateUser(UserAttributes(data: {'full_name': name}));
    }
  }
}