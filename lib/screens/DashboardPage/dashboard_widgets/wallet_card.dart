import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../styles/colors.dart';
import '../../../models/User/user_model.dart';
import '../../../utils/currency.dart';
import '../../../utils/routers.dart';
import '../../../widgets/shimmer_loader.dart';
import '../../ServicesPage/payvessel_service_page.dart';
import '../fund_page.dart';

class WalletCard extends StatelessWidget {
  final UserModel? user;
  final bool toggleVisibility;
  final VoidCallback onToggle;

  const WalletCard({
    super.key,
    this.user,
    required this.toggleVisibility,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final account = preferredFundingAccount(user?.data?.virtualAccount);
    final walletBalance =
        double.tryParse(user?.data?.walletBalance ?? "0.00") ?? 0.00;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryColor, const Color(0xff246fc8)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.05,
              child: Image.asset(
                'assets/images/pattern.png',
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Available Balance',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ),
                    IconButton(
                      tooltip: toggleVisibility
                          ? 'Hide balance'
                          : 'Show balance',
                      onPressed: onToggle,
                      icon: Icon(
                        toggleVisibility
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Colors.white70,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                if (user == null)
                  const ShimmerLoader(height: 36, width: 140)
                else
                  Text(
                    toggleVisibility ? formatNaira(walletBalance) : '*******',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (account != null) ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: Colors.white24),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.account_balance_outlined,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              account.bankName ?? 'Funding account',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              account.accountNumber!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: .5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy account number',
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: account.accountNumber!),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Account number copied'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(
                          Icons.copy_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 280 ||
                        MediaQuery.textScalerOf(context).scale(1) > 1.2)
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _walletAction(
                            context,
                            LucideIcons.plus,
                            'Add Funds',
                            FundWalletPage(user: user),
                            primary: true,
                          ),
                          const SizedBox(height: 12),
                          _walletAction(
                            context,
                            LucideIcons.zap,
                            'Instant Funding',
                            const PayvesselServicePage(
                              service: PayvesselService.palmpay,
                            ),
                          ),
                        ],
                      );
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _walletAction(
                            context,
                            LucideIcons.plus,
                            'Add Funds',
                            FundWalletPage(user: user),
                            primary: true,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _walletAction(
                            context,
                            LucideIcons.zap,
                            'Instant Funding',
                            const PayvesselServicePage(
                              service: PayvesselService.palmpay,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _walletAction(
    BuildContext context,
    IconData icon,
    String label,
    Widget page, {
    bool primary = false,
  }) {
    final foreground = primary ? primaryColor : Colors.white;
    return TextButton(
      onPressed: () => PageNavigator(ctx: context).nextPage(page: page),
      style: TextButton.styleFrom(
        foregroundColor: foreground,
        backgroundColor: primary
            ? Colors.white
            : Colors.white.withValues(alpha: .12),
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: primary
              ? BorderSide.none
              : const BorderSide(color: Colors.white24),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Only funding accounts are eligible; the linked withdrawal bank is excluded.
Account? preferredFundingAccount(VirtualAccount? accounts) {
  if (accounts == null) return null;
  for (final group in [accounts.palmpayAccount, accounts.ninepaymentAccount]) {
    for (final account in group) {
      final number = account.accountNumber?.trim();
      if (number != null &&
          number.isNotEmpty &&
          number.toLowerCase() != 'null') {
        return Account(
          bankCode: account.bankCode,
          bankName: (account.bankName?.trim().isNotEmpty ?? false)
              ? account.bankName
              : (identical(group, accounts.palmpayAccount)
                    ? 'PalmPay'
                    : '9Payment'),
          accountName: account.accountName,
          accountNumber: number,
        );
      }
    }
  }
  return null;
}
