import 'package:flutter/material.dart';
import '../../styles/colors.dart';
import 'buy_airtime_page.dart';
import 'buy_data_page.dart';
import 'cable_tv_page.dart';
import 'electricity_page.dart';
import 'bulksms_page.dart';
import 'exam_page.dart';
import 'atc_page.dart';
import 'payvessel_service_page.dart';

class ServicesPage extends StatelessWidget {
  const ServicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final services = <(String, String, IconData, Color, Widget?)>[
      (
        'Airtime',
        'Top up any network instantly',
        Icons.phone_android,
        primaryColor,
        const BuyAirtimePage(),
      ),
      (
        'Data',
        'Buy data bundles at best rates',
        Icons.wifi,
        primaryColor,
        const BuyDataPage(),
      ),
      (
        'Cable',
        'Pay for DSTV, GOTV & Startimes',
        Icons.connected_tv,
        primaryColor,
        const CableTvPage(),
      ),
      (
        'Electricity',
        'Pay electricity bills easily',
        Icons.bolt_outlined,
        primaryColor,
        const ElectricityPage(),
      ),
      (
        'Bulk SMS',
        'Send messages to many at once',
        Icons.mail_outline,
        primaryColor,
        const BulkSmsPage(),
      ),
      (
        'Exam Pins',
        'WAEC, NECO, JAMB & more',
        Icons.school_outlined,
        primaryColor,
        const ExamPage(),
      ),
      (
        'Airtime 2 Cash',
        'Convert airtime to cash',
        Icons.payments_outlined,
        primaryColor,
        const AtcPage(),
      ),
      (
        'Betting',
        'Fund your betting wallet',
        Icons.emoji_events_outlined,
        primaryColor,
        const PayvesselServicePage(service: PayvesselService.betting),
      ),
      (
        'Gift Cards',
        'Buy digital gift cards',
        Icons.card_giftcard,
        primaryColor,
        const PayvesselServicePage(service: PayvesselService.giftCard),
      ),
      (
        'Virtual Card',
        'Issue a USD virtual card',
        Icons.credit_card,
        primaryColor,
        const PayvesselServicePage(service: PayvesselService.card),
      ),
      (
        'Travel eSIM',
        'Buy global data packages',
        Icons.public,
        primaryColor,
        const PayvesselServicePage(service: PayvesselService.esim),
      ),
      (
        'Withdraw',
        'Send money to a bank',
        Icons.send_outlined,
        primaryColor,
        const PayvesselServicePage(service: PayvesselService.transfer),
      ),
      (
        'Instant Funding',
        'Create a one-time funding account',
        Icons.account_balance_outlined,
        primaryColor,
        const PayvesselServicePage(service: PayvesselService.palmpay),
      ),
    ];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, .5],
          colors: [primaryColor.withValues(alpha: .2), myLightGrey],
        ),
      ),
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(24, 28, 24, 28),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Services',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Everything you need, in one place',
                      style: TextStyle(color: Colors.black45),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount:
                      MediaQuery.sizeOf(context).width < 360 ||
                          MediaQuery.textScalerOf(context).scale(1) > 1.4
                      ? 1
                      : 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent:
                      220 * MediaQuery.textScalerOf(context).scale(1),
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final (title, description, icon, color, page) =
                      services[index];
                  return Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: const BorderSide(color: Color(0xffe8edf4)),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: page == null
                          ? null
                          : () => Navigator.of(
                              context,
                            ).push(MaterialPageRoute(builder: (_) => page)),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: .1),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(icon, color: color),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              description,
                              style: const TextStyle(
                                color: Color(0xff64748b),
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }, childCount: services.length),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
