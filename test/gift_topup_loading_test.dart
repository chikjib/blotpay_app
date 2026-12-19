import 'dart:async';
import 'dart:convert';
import 'package:blotpay/screens/ServicesPage/payvessel_service_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'catalogue and products show a loader, with top-ups selected before packs',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({'token': 'test'});
      SharedPreferences.setMockInitialValues({});
      final catalogue = Completer<http.Response>();
      final products = Completer<http.Response>();
      http.Response response(dynamic data) => http.Response(
        jsonEncode({'data': data}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
      final client = MockClient((request) async {
        if (request.url.queryParameters.containsKey('operator_id'))
          return products.future;
        if (request.url.queryParameters.containsKey('country_code'))
          return response([
            {'id': 'game', 'name': 'Test game'},
          ]);
        if (request.url.path.endsWith('/orders/')) return response([]);
        return catalogue.future;
      });
      await http.runWithClient(() async {
        await tester.pumpWidget(
          const MaterialApp(
            home: PayvesselServicePage(service: PayvesselService.giftCard),
          ),
        );
        await tester.pump();
        expect(find.text('Loading games & gift cards…'), findsOneWidget);
        catalogue.complete(
          response([
            {'code': 'ALL', 'name': 'All regions'},
          ]),
        );
        await tester.pumpAndSettle();
        expect(find.text('Loading games & gift cards…'), findsNothing);
        await tester.ensureVisible(find.text('Test game'));
        await tester.tap(find.text('Test game'));
        await tester.pump();
        expect(find.text('Loading games & gift cards…'), findsOneWidget);
        products.complete(
          response([
            {
              'id': 'pack',
              'name': 'Bundle',
              'line_id': 'line',
              'line_name': 'Game',
              'kind': 'pack',
              'ngn': 200,
              'requirements': [],
            },
            {
              'id': 'amount',
              'name': '100 coins',
              'line_id': 'line',
              'line_name': 'Game',
              'kind': 'amount',
              'ngn': 100,
              'requirements': [],
            },
          ]),
        );
        await tester.pumpAndSettle();
        expect(find.text('Loading games & gift cards…'), findsNothing);
        final topups = find.widgetWithText(ChoiceChip, 'Top-up amounts (1)');
        final packs = find.widgetWithText(ChoiceChip, 'Packs & bundles (1)');
        expect(tester.widget<ChoiceChip>(topups).selected, isTrue);
        expect(tester.widget<ChoiceChip>(packs).selected, isFalse);
        expect(find.text('100 coins'), findsOneWidget);
        expect(find.text('Bundle'), findsNothing);
        expect(tester.takeException(), isNull);
      }, () => client);
    },
  );
}
