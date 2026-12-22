import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartbudget_bf/main.dart';
import 'package:smartbudget_bf/services/security_service.dart';

void main() {
  group('Tests cryptographiques SHA-256 & HMAC-SHA256', () {
    test('SHA-256 produit un condensat standard de 64 caractères hex', () {
      const expectedEmptySha256 =
          'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855';
      expect(SecurityService.sha256Hex(''), expectedEmptySha256);
      expect(SecurityService.sha256Hex('SmartBudget BF').length, 64);
    });

    test('HMAC-SHA256 détecte la moindre altération (1 caractère)', () {
      final sig1 = SecurityService.hmacSha256Hex('tx:1500:alimentation');
      final sig2 = SecurityService.hmacSha256Hex('tx:1501:alimentation');
      expect(sig1.length, 64);
      expect(sig1, isNot(equals(sig2)));
    });

    test('Comparaison en temps constant valide les digests identiques', () {
      final d1 = SecurityService.sha256Hex('payload-integral');
      final d2 = SecurityService.sha256Hex('payload-integral');
      final d3 = SecurityService.sha256Hex('payload-altere');
      expect(SecurityService.constantTimeEquals(d1, d2), isTrue);
      expect(SecurityService.constantTimeEquals(d1, d3), isFalse);
      expect(SecurityService.constantTimeEquals(d1, 'court'), isFalse);
    });
  });

  group('Tests anti-tampering & intégrité des données', () {
    test('Enveloppe scellée HMAC-SHA256 accepte les données intactes', () {
      final payload = {
        'uid': 'user_123',
        'monthlyBudget': 50000,
        'currency': 'FCFA',
      };
      final sealed = SecurityService.sealPayload(payload);
      final verified = SecurityService.verifyAndUnseal(sealed);

      expect(verified, isNotNull);
      expect(verified!['monthlyBudget'], 50000);
      expect(verified['uid'], 'user_123');
    });

    test('Enveloppe scellée rejette toute modification locale (tampering)', () {
      final sealed = SecurityService.sealPayload({
        'uid': 'user_123',
        'monthlyBudget': 50000,
      });
      final tampered = sealed.replaceFirst('50000', '999999');

      expect(SecurityService.verifyAndUnseal(tampered), isNull);
    });

    test('Empreinte intégrité de transaction change si le montant change', () {
      final date = DateTime.utc(2026, 12, 21, 10, 0);
      final h1 = SecurityService.transactionIntegrityHash(
        id: 'tx-1',
        title: 'Riz gras',
        amount: 1500,
        categoryId: 'alimentation',
        type: 'expense',
        date: date,
      );
      final h2 = SecurityService.transactionIntegrityHash(
        id: 'tx-1',
        title: 'Riz gras',
        amount: 15000,
        categoryId: 'alimentation',
        type: 'expense',
        date: date,
      );
      expect(h1, isNot(equals(h2)));
    });

    test('Vérification d\'intégrité de configuration détecte le repackaging', () {
      expect(
        SecurityService.verifyConfigIntegrity(
          expectedProjectId: 'smartbudget-cda9b',
          actualProjectId: 'smartbudget-cda9b',
          expectedBundleId: 'com.smartbudgetbf.smartbudget_bf',
          actualBundleId: 'com.smartbudgetbf.smartbudget_bf',
        ),
        isTrue,
      );
      expect(
        SecurityService.verifyConfigIntegrity(
          expectedProjectId: 'smartbudget-cda9b',
          actualProjectId: 'smartbudget-clone',
          expectedBundleId: 'com.smartbudgetbf.smartbudget_bf',
          actualBundleId: 'com.smartbudgetbf.smartbudget_bf',
        ),
        isFalse,
      );
    });
  });

  group('Tests de validation et assainissement des entrées', () {
    test('Assainissement supprime les balises HTML et caractères de contrôle', () {
      final cleaned = SecurityService.sanitizeText(
        '  <b>Riz\x00 gras</b>\n\t <script>alert(1)</script> ',
      );
      expect(cleaned, 'Riz gras alert(1)');
      expect(cleaned.contains('<'), isFalse);
      expect(cleaned.contains('\x00'), isFalse);
    });

    test('Validation des montants rejette les valeurs nulles, négatives ou infinies', () {
      expect(SecurityService.isValidAmount(1500), isTrue);
      expect(SecurityService.isValidAmount(0), isFalse);
      expect(SecurityService.isValidAmount(-500), isFalse);
      expect(SecurityService.isValidAmount(double.nan), isFalse);
      expect(SecurityService.isValidAmount(double.infinity), isFalse);
      expect(SecurityService.isValidAmount(2000000000), isFalse);
    });

    test('Validation email et robustesse mot de passe', () {
      expect(SecurityService.isValidEmail('etudiant@smartbudget.bf'), isTrue);
      expect(SecurityService.isValidEmail('invalide@@bf'), isFalse);

      expect(SecurityService.validatePasswordStrength('12345'), isNotNull);
      expect(SecurityService.validatePasswordStrength('abcdefgh'), isNotNull);
      expect(SecurityService.validatePasswordStrength('Budget2026'), isNull);
    });
  });

  group('Tests de masquage d\'erreurs UI (zéro fuite de code)', () {
    testWidgets('buildSafeErrorWidget masque totalement l\'exception et la stack trace',
        (WidgetTester tester) async {
      final details = FlutterErrorDetails(
        exception: Exception('SECRET_INTERNAL_STACK_TRACE_42'),
        library: 'smartbudget_internal.dart',
      );

      await tester.pumpWidget(
        MaterialApp(home: buildSafeErrorWidget(details)),
      );

      expect(find.text('Une erreur inattendue est survenue'), findsOneWidget);
      expect(find.textContaining('SECRET_INTERNAL_STACK_TRACE_42'), findsNothing);
      expect(find.textContaining('smartbudget_internal.dart'), findsNothing);
    });
  });
}
