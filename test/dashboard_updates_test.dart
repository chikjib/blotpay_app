import 'package:blotpay/models/User/user_model.dart';
import 'package:blotpay/screens/DashboardPage/dashboard_widgets/wallet_card.dart';
import 'package:blotpay/screens/ServicesPage/services_page.dart';
import 'package:blotpay/widgets/avatar_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Account account(String? number, [String? bank]) => Account(
  bankCode: null,
  bankName: bank,
  accountName: 'Test User',
  accountNumber: number,
);

void main() {
  test('prefers valid PalmPay accounts and falls back to 9Payment', () {
    final banks = VirtualAccount(
      palmpayAccount: [account(''), account('1234567890')],
      ninepaymentAccount: [account('0987654321', '9Payment')],
    );
    expect(preferredFundingAccount(banks)?.accountNumber, '1234567890');
    expect(preferredFundingAccount(banks)?.bankName, 'PalmPay');
    expect(
      preferredFundingAccount(
        VirtualAccount(
          palmpayAccount: [account(' null ')],
          ninepaymentAccount: banks.ninepaymentAccount,
        ),
      )?.accountNumber,
      '0987654321',
    );
    expect(preferredFundingAccount(null), isNull);
    expect(
      preferredFundingAccount(
        VirtualAccount(palmpayAccount: [], ninepaymentAccount: []),
      ),
      isNull,
    );
  });

  testWidgets(
    'services grid renders and scrolls on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: ServicesPage())),
      );
      expect(find.text('Services'), findsOneWidget);
      expect(find.text('Airtime'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Airtime 2 Cash'), 200);
      expect(find.text('Airtime 2 Cash'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'avatar picker offers fifteen choices and dismisses without a photo',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  expect(await chooseAvatar(context), isNull);
                },
                child: const Text('Choose'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      expect(find.text('Choose Avatar'), findsOneWidget);
      expect(
        find
            .byType(CustomPaint)
            .evaluate()
            .where(
              (element) =>
                  (element.widget as CustomPaint).painter is AvatarPainter,
            )
            .length,
        15,
      );
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Choose Avatar'), findsNothing);
    },
  );
}
