import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:blotpay/widgets/saved_card_carousel.dart';
import 'package:blotpay/screens/DashboardPage/instant_funding_payment.dart';
import 'package:blotpay/screens/services/secure_auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/local_auth'),
          (call) async {
            if (call.method == 'getAvailableBiometrics') return ['fingerprint'];
            return true;
          },
        );
  });
  test(
    'enrolled devices enable login; only a verified PIN enables transactions',
    () async {
      await SecureAuthService.enableBiometricsByDefault();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('biometric_login_enabled'), true);
      expect(prefs.getBool('biometric_tx_enabled'), isNull);
      await SecureAuthService.enableBiometricsByDefault(verifiedPin: '4321');
      expect(prefs.getBool('biometric_tx_enabled'), true);
      expect(await SecureAuthService.getTransactionPin(), '4321');
    },
  );
  test('explicit biometric opt-outs remain disabled', () async {
    SharedPreferences.setMockInitialValues({
      'biometric_login_enabled': false,
      'biometric_tx_enabled': false,
    });
    await SecureAuthService.enableBiometricsByDefault(verifiedPin: '4321');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('biometric_login_enabled'), false);
    expect(prefs.getBool('biometric_tx_enabled'), false);
    expect(await SecureAuthService.getTransactionPin(), isNull);
  });
  testWidgets(
    'saved cards show actual holders, mask PAN and change selection on swipe',
    (tester) async {
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SavedCardCarousel(
              cards: const [
                {
                  'reference': 'a',
                  'card_name': 'Ada Okafor',
                  'card_number': '1234567890123456',
                  'brand': 'VISA',
                  'status': 'active',
                },
                {
                  'reference': 'b',
                  'card_name': 'Bola Ade',
                  'masked_pan': '•••• 9876',
                  'brand': 'MASTERCARD',
                  'status': 'confirmed',
                },
              ],
              onChanged: (value) => selected = value,
            ),
          ),
        ),
      );
      expect(find.text('Ada Okafor'), findsOneWidget);
      expect(find.textContaining('3456'), findsOneWidget);
      expect(find.text('1234567890123456'), findsNothing);
      await tester.drag(find.byType(PageView), const Offset(-700, 0));
      await tester.pumpAndSettle();
      expect(selected, 'b');
      expect(find.text('Bola Ade'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'funding step two displays returned bank details and exact amount',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: InstantFundingPayment(
            account: {
              'amount': '500.00',
              'account_number': '0123456789',
              'account_name': 'Blotpay Ada',
              'bank_name': 'PalmPay',
            },
          ),
        ),
      );
      expect(find.text('0123456789'), findsOneWidget);
      expect(find.text('Blotpay Ada'), findsOneWidget);
      expect(find.text('₦500.00'), findsOneWidget);
      expect(find.byTooltip('Copy Account number'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
