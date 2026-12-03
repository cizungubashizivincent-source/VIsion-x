import 'dart:convert';

import 'package:crypto/crypto.dart';

const _salt = 'visionx::local::v1::';

/// Hachage local des mots de passe (SHA-256 salé).
/// Les mots de passe ne sont jamais stockés en clair dans les données.
String hashPassword(String password) {
  final digest = sha256.convert(utf8.encode('$_salt${password.trim()}'));
  return digest.toString();
}

bool verifyPassword(String password, String hash) =>
    hashPassword(password) == hash;
