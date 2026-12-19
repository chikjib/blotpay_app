import 'dart:async';
import 'package:blotpay/widgets/funding_amount_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'keypad supports correction, minimum amount, and one submission',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var submissions = 0;
      String? value;
      final pending = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          home: FundingAmountPage(
            title: 'Instant Funding',
            minimumAmount: 100,
            onSubmit: (amount) {
              submissions++;
              value = amount;
              return pending.future;
            },
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Continue'));
      expect(submissions, 0);
      for (final digit in ['5', '0', '1']) {
        await tester.tap(find.text(digit));
        await tester.pump();
      }
      await tester.tap(find.bySemanticsLabel('Delete digit'));
      await tester.pump();
      expect(find.text('₦50.00'), findsOneWidget);
      await tester.tap(find.text('0'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Continue'));
      await tester.pump();
      expect(value, '500');
      expect(submissions, 1);
      await tester.tap(find.text('1'));
      await tester.pump();
      expect(find.text('₦500.00'), findsOneWidget);
      pending.complete();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('keypad remains accessible on a small screen', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: FundingAmountPage(
          title: 'Instant Funding',
          minimumAmount: 100,
          onSubmit: (_) async {},
        ),
      ),
    );
    expect(find.byType(TextFormField), findsNothing);
    await tester.ensureVisible(find.bySemanticsLabel('Continue'));
    expect(tester.takeException(), isNull);
  });
}
