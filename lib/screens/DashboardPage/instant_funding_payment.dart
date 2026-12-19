import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../styles/colors.dart';

class InstantFundingPayment extends StatelessWidget {
  final Map<String, dynamic> account;
  const InstantFundingPayment({super.key, required this.account});
  @override
  Widget build(BuildContext context) {
    final number = '${account['account_number'] ?? ''}';
    final amount = '${account['amount'] ?? ''}';
    final fee = account['fee'];
    final walletCredit = account['wallet_credit'];
    final expiry = DateTime.tryParse('${account['expires_at']}')?.toLocal();
    Widget detail(String label, String value, {bool copy = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  value,
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (copy)
            IconButton(
              tooltip: 'Copy $label',
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: value));
                if (context.mounted)
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('$label copied')));
              },
              icon: Icon(Icons.copy_outlined, color: primaryColor, size: 20),
            ),
        ],
      ),
    );
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Instant Funding'),
        backgroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'Payment details',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Transfer the exact amount to the account below. Your wallet is credited after payment is confirmed.',
              style: TextStyle(color: Colors.black54, height: 1.6),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: lightPrimaryColor,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  detail('Transfer amount', '₦$amount'),
                  if (fee != null && walletCredit != null) ...[
                    detail('Fee (1.2%)', '₦$fee'),
                    detail('Wallet credit', '₦$walletCredit'),
                  ],
                  if (number.isNotEmpty) ...[
                    detail('Account number', number, copy: true),
                    detail('Account name', '${account['account_name'] ?? ''}'),
                    detail('Bank name', '${account['bank_name'] ?? 'PalmPay'}'),
                  ] else
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        'The provider requires secure checkout to generate your payment account. Continue below.',
                      ),
                    ),
                  if (expiry != null)
                    Text(
                      'Expires ${DateFormat('d MMM, h:mm a').format(expiry)}',
                      style: TextStyle(color: primaryColor),
                    ),
                ],
              ),
            ),
            if (number.isEmpty &&
                '${account['checkout_url'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () async {
                  final uri = Uri.tryParse('${account['checkout_url']}');
                  if (uri != null && uri.scheme == 'https')
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
                style: FilledButton.styleFrom(backgroundColor: primaryColor),
                child: const Text('Continue to secure checkout'),
              ),
            ],
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to funding'),
            ),
          ],
        ),
      ),
    );
  }
}
