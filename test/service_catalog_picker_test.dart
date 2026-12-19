import 'package:blotpay/widgets/service_catalog_picker.dart';
import 'package:blotpay/widgets/service_catalog_image.dart';
import 'package:blotpay/widgets/virtual_card_panel.dart';
import 'package:blotpay/widgets/card_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'destination picker validates, searches and selects with country flags',
    (tester) async {
      final key = GlobalKey<FormState>();
      String? choice;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: key,
              child: ServiceCatalogPicker(
                label: 'Destination',
                items: const [
                  {'code': 'NG', 'name': 'Nigeria', 'flag_emoji': '🇳🇬'},
                  {'code': 'GB', 'name': 'United Kingdom'},
                ],
                value: null,
                idOf: (i) => i['code'],
                nameOf: (i) => i['name'],
                country: true,
                onChanged: (value) => choice = value,
              ),
            ),
          ),
        ),
      );
      expect(key.currentState!.validate(), isFalse);
      await tester.pump();
      await tester.tap(find.text('Choose destination').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Nigeria');
      await tester.pumpAndSettle();
      expect(find.text('United Kingdom'), findsNothing);
      expect(find.text('🇳🇬'), findsOneWidget);
      await tester.tap(find.widgetWithText(ListTile, 'Nigeria'));
      await tester.pumpAndSettle();
      expect(choice, 'NG');
      expect(key.currentState!.validate(), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('backend regional marker prevents a false national flag', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ServiceCatalogImage(
          item: {'code': 'AS', 'is_regional': true},
          name: 'Regional plan',
          country: true,
        ),
      ),
    );
    expect(find.byIcon(Icons.public), findsOneWidget);
    expect(find.text('🇦🇸'), findsNothing);
  });

  testWidgets(
    'failed Mastercard stays masked and cannot be funded at narrow width',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: VirtualCardPanel(
                card: const {
                  'brand': 'MASTERCARD',
                  'status': 'failed',
                  'card_name': 'Test Customer',
                  'card_number': '5555555555554444',
                  'cvv': '123',
                  'expiry': '10/29',
                },
                onFund: () {},
                onRefresh: () {},
                onClose: () {},
              ),
            ),
          ),
        ),
      );
      expect(find.byType(CardNetwork), findsOneWidget);
      expect(find.text('5555555555554444'), findsNothing);
      expect(find.text('123'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Fund card'),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
