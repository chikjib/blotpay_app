import 'package:blotpay/widgets/virtual_card_panel.dart';
import 'package:blotpay/widgets/card_funding_dialog.dart';
import 'package:blotpay/screens/services/payvessel_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FundingApi extends PayvesselApi {
  int gets = 0;
  final List<Map<String, dynamic>> payments = [];
  bool loseFirstResponse = false;
  bool serverFailure = false;
  @override
  Future<Map<String, dynamic>> getObject(
    String path, {
    BuildContext? context,
  }) async {
    gets++;
    return {
      'data': {
        'pricing_token': 'test-quote',
        'wallet_balance_ngn': '10000.00',
        'amount_usd': '2.00',
        'exchange_rate': '1500.00',
        'fee_ngn': '100.00',
        'total_ngn': '3100.00',
      },
    };
  }

  @override
  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> payload,
    BuildContext context,
  ) async {
    payments.add(payload);
    if (loseFirstResponse && payments.length == 1) {
      if (serverFailure) {
        throw PayvesselApiException('Temporary server failure', {}, 500);
      }
      throw Exception('Connection lost');
    }
    return {
      'data': {
        'reference': 'fund-test',
        'status': 'confirmed',
        'message': 'USD 2.00 added to your virtual card.',
      },
    };
  }
}

Future<void> authorizeFunding(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Pay ₦3100.00 & fund card'));
  await tester.tap(find.text('Pay ₦3100.00 & fund card'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  expect(find.text('Authorize Transaction'), findsOneWidget);
  for (final digit in ['1', '2', '3', '4']) {
    final key = find.widgetWithText(ElevatedButton, digit);
    await tester.ensureVisible(key);
    await tester.tap(key);
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  const card = {
    'id': 'card-test',
    'reference': 'request-test',
    'status': 'ACTIVE',
    'brand': 'VISA',
    'balance': '2.00',
    'card_name': 'Test Customer',
    'card_number': '4111 1111 1111 1234',
    'cvv': '987',
    'expiry': '10/29',
  };
  testWidgets(
    'issued card design shows live values, hides credentials and offers funding at mobile width',
    (tester) async {
      tester.view.physicalSize = const Size(360, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var funded = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: VirtualCardPanel(
                card: card,
                onFund: () => funded = true,
                onRefresh: () {},
                onClose: () {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('\$2.00'), findsOneWidget);
      expect(find.text('Test Customer'), findsOneWidget);
      expect(find.text('4111 1111 1111 1234'), findsNothing);
      expect(find.text('987'), findsNothing);
      await tester.tap(find.text('Fund card'));
      expect(funded, isTrue);
      await tester.ensureVisible(find.text('Show details'));
      await tester.tap(find.text('Show details'));
      await tester.pumpAndSettle();
      expect(find.text('4111 1111 1111 1234'), findsOneWidget);
      expect(find.text('987'), findsOneWidget);
      expect(find.byTooltip('Copy Card number'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('funding validates the minimum before obtaining a quote', (
    tester,
  ) async {
    final api = FundingApi();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CardFundingDialog(
            reference: 'request-test',
            api: api,
            session: {},
            onFunded: () async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('₦3100.00'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '1.99');
    await tester.tap(find.text('Review price'));
    await tester.pumpAndSettle();
    expect(find.text('The minimum funding amount is \$2.00.'), findsOneWidget);
    expect(api.gets, 1);
    expect(api.payments, isEmpty);
  });

  testWidgets('card funding waits for authorization and can be cancelled', (
    tester,
  ) async {
    final api = FundingApi();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CardFundingDialog(
            reference: 'request-test',
            api: api,
            session: {},
            onFunded: () async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tester.ensureVisible(find.text('Pay ₦3100.00 & fund card'));
    await tester.tap(find.text('Pay ₦3100.00 & fund card'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Authorize Transaction'), findsOneWidget);
    expect(api.payments, isEmpty);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Authorize Transaction'), findsNothing);
    expect(api.payments, isEmpty);
  });

  testWidgets('funding can retry an error from the authorization screen', (
    tester,
  ) async {
    final api = FundingApi()..loseFirstResponse = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CardFundingDialog(
            reference: 'request-test',
            api: api,
            session: {},
            onFunded: () async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await authorizeFunding(tester);
    expect(api.payments.length, 1);
    expect(find.text('Authorize Transaction'), findsOneWidget);
    for (final digit in ['1', '2', '3', '4']) {
      final key = find.widgetWithText(ElevatedButton, digit);
      await tester.ensureVisible(key);
      await tester.tap(key);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(api.payments.length, 2);
    expect(api.payments[0]['pricing_token'], api.payments[1]['pricing_token']);
    expect(find.text('Authorize Transaction'), findsNothing);
    expect(find.text('USD 2.00 added to your virtual card.'), findsOneWidget);
  });

  testWidgets(
    'uncertain response retains the same payment token when funding dialog reopens',
    (tester) async {
      final api = FundingApi()..loseFirstResponse = true;
      final session = <String, dynamic>{};
      Widget dialog(Key key) => MaterialApp(
        home: Scaffold(
          body: CardFundingDialog(
            key: key,
            reference: 'request-test',
            api: api,
            session: session,
            onFunded: () async {},
          ),
        ),
      );
      await tester.pumpWidget(dialog(const ValueKey('first')));
      await tester.pumpAndSettle();
      await authorizeFunding(tester);
      expect(api.payments.length, 1);
      expect(api.payments.single['transaction_pin'], '1234');
      await tester.ensureVisible(find.byIcon(Icons.close));
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      await tester.pumpWidget(dialog(const ValueKey('reopened')));
      await tester.pumpAndSettle();
      expect(api.gets, 1);
      await authorizeFunding(tester);
      expect(api.payments.length, 2);
      expect(
        api.payments[0]['pricing_token'],
        api.payments[1]['pricing_token'],
      );
      expect(find.text('USD 2.00 added to your virtual card.'), findsOneWidget);
      expect(session.containsKey('transaction_pin'), isFalse);
    },
  );
  testWidgets(
    'HTTP 500 preserves the same payment token when funding dialog reopens',
    (tester) async {
      final api = FundingApi()
        ..loseFirstResponse = true
        ..serverFailure = true;
      final session = <String, dynamic>{};
      Widget dialog(Key key) => MaterialApp(
        home: Scaffold(
          body: CardFundingDialog(
            key: key,
            reference: 'request-test',
            api: api,
            session: session,
            onFunded: () async {},
          ),
        ),
      );
      await tester.pumpWidget(dialog(const ValueKey('first')));
      await tester.pumpAndSettle();
      await authorizeFunding(tester);
      expect(api.payments.length, 1);
      expect(api.payments.single['transaction_pin'], '1234');
      await tester.ensureVisible(find.byIcon(Icons.close));
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      await tester.pumpWidget(dialog(const ValueKey('reopened')));
      await tester.pumpAndSettle();
      expect(api.gets, 1);
      await authorizeFunding(tester);
      expect(api.payments.length, 2);
      expect(
        api.payments[0]['pricing_token'],
        api.payments[1]['pricing_token'],
      );
      expect(find.text('USD 2.00 added to your virtual card.'), findsOneWidget);
      expect(session.containsKey('transaction_pin'), isFalse);
    },
  );
}
