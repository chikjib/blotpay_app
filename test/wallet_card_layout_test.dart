import 'package:blotpay/models/User/user_model.dart';
import 'package:blotpay/screens/DashboardPage/dashboard_widgets/wallet_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final user = UserModel.fromJson({
    'data': {
      'wallet_balance': '1234567.89',
      'virtual_account': {
        'ninepayment_account': [
          {'bankName': '9Payment Service Bank', 'accountNumber': '5841462404'},
        ],
      },
    },
  });

  Future<void> renderCard(
    WidgetTester tester, {
    double width = 390,
    double textScale = 1,
    bool visible = false,
    UserModel? cardUser,
    VoidCallback? onToggle,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                WalletCard(
                  user: cardUser,
                  toggleVisibility: visible,
                  onToggle: onToggle ?? () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('groups account details below balance and aligns actions', (
    tester,
  ) async {
    var toggled = false;
    await renderCard(tester, cardUser: user, onToggle: () => toggled = true);
    final add = tester.getRect(find.widgetWithText(TextButton, 'Add Funds'));
    final upgrade = tester.getRect(
      find.widgetWithText(TextButton, 'Instant Funding'),
    );
    expect(upgrade.top, add.top);
    expect(add.width, upgrade.width);
    expect(
      tester.getTopLeft(find.text('9Payment Service Bank')).dy,
      greaterThan(tester.getBottomLeft(find.text('*******')).dy),
    );
    expect(find.text('5841462404'), findsOneWidget);
    await tester.tap(find.byTooltip('Show balance'));
    expect(toggled, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('account copy keeps the correct number', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });
    await renderCard(tester, cardUser: user);
    await tester.tap(find.byTooltip('Copy account number'));
    await tester.pump();
    expect(copied, '5841462404');
    expect(find.text('Account number copied'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('fits a narrow screen at text scale $scale', (tester) async {
      await renderCard(
        tester,
        width: 320,
        textScale: scale,
        cardUser: user,
        visible: true,
      );
      expect(find.text('₦1,234,567.89'), findsOneWidget);
      expect(find.text('Add Funds'), findsOneWidget);
      expect(find.text('Instant Funding'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('loading and missing account states fit', (tester) async {
    await renderCard(tester, width: 320);
    expect(find.byTooltip('Copy account number'), findsNothing);
    expect(tester.takeException(), isNull);
    await renderCard(tester, width: 320, cardUser: UserModel());
    expect(find.text('*******'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
