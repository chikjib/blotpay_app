import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:blotpay/widgets/virtual_card_landing.dart';

void main() {
  for (final scale in [1.0, 1.5]) {
    testWidgets(
      'card landing fits narrow screen at scale $scale and opens creation',
      (tester) async {
        tester.view.resetPhysicalSize();
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var created = false;
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(320, 900),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: VirtualCardLanding(
                      onCreate: () => created = true,
                      onRefresh: () {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text('Get your\nBlotpay Card'), findsOneWidget);
        expect(find.byType(TextFormField), findsNothing);
        await tester.ensureVisible(find.text('Create Card'));
        await tester.tap(find.text('Create Card'));
        expect(created, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
