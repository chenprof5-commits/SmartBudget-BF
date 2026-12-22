import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// Service de sécurité globale de SmartBudget BF :
/// - Empreintes cryptographiques SHA-256 et signatures d'intégrité HMAC-SHA256
/// - Détection d'altération (anti-tampering) des données et de la configuration
/// - Validation et assainissement strict des entrées utilisateur
class SecurityService {
  SecurityService._();

  static const String _appIntegritySalt =
      'SmartBudgetBF::v1::com.smartbudgetbf.smartbudget_bf::integrity';
  static const double maxAllowedAmountFcfa = 1000000000.0; // 1 milliard FCFA

  /// Calcule le condensat cryptographique SHA-256 (hexadécimal) d'une chaîne.
  static String sha256Hex(String input) {
    final bytes = utf8.encode(input);
    return sha256.convert(bytes).toString();
  }

  /// Calcule une signature d'intégrité HMAC-SHA256 pour un payload donné.
  static String hmacSha256Hex(String payload, {String? secret}) {
    final keyBytes = utf8.encode(secret ?? _appIntegritySalt);
    final dataBytes = utf8.encode(payload);
    final hmac = Hmac(sha256, keyBytes);
    return hmac.convert(dataBytes).toString();
  }

  /// Comparaison en temps constant pour prévenir les attaques temporelles (timing attacks).
  static bool constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Scelle un objet JSON avec une signature HMAC-SHA256 afin de détecter
  /// toute modification locale non autorisée (reverse engineering / tampering).
  static String sealPayload(Map<String, dynamic> data, {String? secret}) {
    final canonicalJson = jsonEncode(_canonicalizeMap(data));
    final signature = hmacSha256Hex(canonicalJson, secret: secret);
    return jsonEncode({
      'alg': 'HMAC-SHA256',
      'data': data,
      'sig': signature,
    });
  }

  /// Vérifie la signature HMAC-SHA256 d'une enveloppe scellée et retourne les données,
  /// ou `null` si le contenu a été altéré ou corrompu.
  static Map<String, dynamic>? verifyAndUnseal(
    String sealedJson, {
    String? secret,
  }) {
    try {
      final decoded = jsonDecode(sealedJson);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['alg'] != 'HMAC-SHA256') return null;

      final data = decoded['data'];
      final sig = decoded['sig'];
      if (data is! Map<String, dynamic> || sig is! String || sig.length != 64) {
        return null;
      }

      final canonicalJson = jsonEncode(_canonicalizeMap(data));
      final expectedSig = hmacSha256Hex(canonicalJson, secret: secret);
      if (!constantTimeEquals(sig, expectedSig)) {
        return null;
      }
      return data;
    } catch (_) {
      return null;
    }
  }

  /// Génère une empreinte SHA-256 canonique d'une transaction financière
  /// pour vérifier qu'elle n'a pas été modifiée entre le client et le stockage.
  static String transactionIntegrityHash({
    required String id,
    required String title,
    required double amount,
    required String categoryId,
    required String type,
    required DateTime date,
  }) {
    final canonical =
        '$id|${title.trim()}|${amount.toStringAsFixed(2)}|$categoryId|$type|${date.toUtc().toIso8601String()}';
    return hmacSha256Hex(canonical);
  }

  /// Vérifie l'intégrité des paramètres critiques de l'application au runtime.
  static bool verifyConfigIntegrity({
    required String expectedProjectId,
    required String actualProjectId,
    required String expectedBundleId,
    required String actualBundleId,
  }) {
    final expectedDigest =
        sha256Hex('$expectedProjectId::$expectedBundleId::$_appIntegritySalt');
    final actualDigest =
        sha256Hex('$actualProjectId::$actualBundleId::$_appIntegritySalt');
    return constantTimeEquals(expectedDigest, actualDigest);
  }

  /// Indique si l'application s'exécute dans un environnement de débogage.
  static bool get isDebugEnvironment => kDebugMode;

  /// Assainit une entrée texte : supprime les caractères de contrôle, balises HTML
  /// et limite la longueur pour prévenir les injections et abus de mémoire.
  static String sanitizeText(String input, {int maxLength = 120}) {
    var cleaned = input
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.length > maxLength) {
      cleaned = cleaned.substring(0, maxLength).trim();
    }
    return cleaned;
  }

  /// Valide un montant financier en FCFA (fini, strictement positif et borné).
  static bool isValidAmount(double amount) {
    if (amount.isNaN || amount.isInfinite) return false;
    return amount > 0 && amount <= maxAllowedAmountFcfa;
  }

  /// Vérifie la syntaxe d'une adresse e-mail.
  static bool isValidEmail(String email) {
    final trimmed = email.trim();
    if (trimmed.isEmpty || trimmed.length > 254) return false;
    return RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$')
        .hasMatch(trimmed);
  }

  /// Valide la robustesse d'un mot de passe lors de l'inscription.
  /// Retourne `null` si valide, sinon un message d'erreur explicite en français.
  static String? validatePasswordStrength(String password) {
    if (password.length < 8) {
      return 'Le mot de passe doit contenir au moins 8 caractères.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'[0-9]').hasMatch(password)) {
      return 'Le mot de passe doit contenir au moins une lettre et un chiffre.';
    }
    return null;
  }

  static Map<String, dynamic> _canonicalizeMap(Map<String, dynamic> map) {
    final sortedKeys = map.keys.toList()..sort();
    final result = <String, dynamic>{};
    for (final key in sortedKeys) {
      final value = map[key];
      if (value is Map<String, dynamic>) {
        result[key] = _canonicalizeMap(value);
      } else if (value is List) {
        result[key] = value
            .map((e) => e is Map<String, dynamic> ? _canonicalizeMap(e) : e)
            .toList();
      } else {
        result[key] = value;
      }
    }
    return result;
  }
}
