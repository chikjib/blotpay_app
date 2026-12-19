import 'package:blotpay/screens/DashboardPage/dashboard_widgets/quick_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'More expands and scrolls to the last service without collapsing',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SafeArea(child: QuickActions())),
        ),
      );
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();

      final sheet = find.byType(DraggableScrollableSheet);
      final initialHeight = tester.getSize(sheet).height;
      final scrollable = find.descendant(
        of: sheet,
        matching: find.byType(SingleChildScrollView),
      );

      await tester.drag(scrollable, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(tester.getSize(sheet).height, greaterThanOrEqualTo(initialHeight));

      await tester.drag(scrollable, const Offset(0, -700));
      await tester.pumpAndSettle();
      expect(find.text('PalmPay Account').hitTestable(), findsOneWidget);
      expect(tester.getSize(sheet).height, greaterThanOrEqualTo(initialHeight));

      await tester.drag(scrollable, const Offset(0, 350));
      await tester.pumpAndSettle();
      expect(tester.getSize(sheet).height, greaterThanOrEqualTo(initialHeight));
      expect(tester.takeException(), isNull);
    },
  );
}
