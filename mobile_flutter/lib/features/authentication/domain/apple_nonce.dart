import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

const String _kNonceAlphabet =
    '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';

class AppleNoncePair {
  const AppleNoncePair({required this.rawNonce, required this.hashedNonce});

  final String rawNonce;
  final String hashedNonce;
}

/// Generates a cryptographically secure random nonce (default 32 chars) and
/// its SHA-256 hex digest for Sign in with Apple + Supabase `signInWithIdToken`.
AppleNoncePair generateAppleNoncePair({int length = 32, Random? random}) {
  final rng = random ?? Random.secure();
  final rawNonce = List<String>.generate(
    length,
    (_) => _kNonceAlphabet[rng.nextInt(_kNonceAlphabet.length)],
  ).join();
  final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();
  return AppleNoncePair(rawNonce: rawNonce, hashedNonce: hashedNonce);
}
