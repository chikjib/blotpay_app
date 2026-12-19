import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:blotpay/widgets/custom_text_field.dart';
import 'package:blotpay/widgets/custom_drop_down_field.dart';
import 'package:blotpay/providers/AuthProvider/auth_provider.dart';
import 'package:blotpay/screens/Authentication/login.dart';
import 'package:blotpay/screens/Authentication/register.dart';
import 'package:blotpay/screens/Authentication/forgot_password.dart';

void main() {
  testWidgets('text and dropdown controls have matching dimensions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Builder(
              builder: (context) => Column(
                children: [
                  customTextField(
                    title: 'Phone',
                    hint: 'Phone number',
                    myIcon: const Icon(Icons.phone),
                  ),
                  customDropDownField(
                    title: 'Network',
                    initialValue: 'MTN',
                    items: ['MTN'],
                    onChanged: (_) {},
                    context: context,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final fields = find.byType(InputDecorator);
    expect(fields, findsNWidgets(2));
    final text = tester.getSize(fields.at(0));
    final dropdown = tester.getSize(fields.at(1));
    expect(text.width, dropdown.width);
    expect(text.height, closeTo(dropdown.height, 1));
    expect(text.height, closeTo(56, 1));
    expect(tester.takeException(), isNull);
  });
  for (final page in [
    const LoginPage(),
    const RegisterPage(),
    const ForgotPasswordPage(),
  ]) {
    testWidgets('${page.runtimeType} fits narrow screen with keyboard', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AuthenticationProvider(),
          child: MaterialApp(home: page),
        ),
      );
      await tester.pump();
      expect(find.bySemanticsLabel('Blotpay logo'), findsOneWidget);
      await tester.tap(find.byType(TextFormField).first);
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
