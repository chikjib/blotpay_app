import 'package:blotpay/models/User/user_model.dart';
import 'package:blotpay/utils/routers.dart';
import 'package:flutter/material.dart';
import '../../widgets/funding_amount_page.dart';
import 'budpay_payment_page.dart';

class FundWithCardPage extends StatelessWidget {
  final UserModel? user;
  const FundWithCardPage({super.key, required this.user});

  @override
  Widget build(BuildContext context) => FundingAmountPage(
    title: 'Fund with Card',
    onSubmit: (amount) async {
      PageNavigator(ctx: context).nextPage(
        page: BudpayInlinePaymentScreen(
          user: user,
          amount: double.parse(amount),
          onPaymentSuccess: (response) async {
            debugPrint('Payment completed');
          },
        ),
      );
    },
  );
}
