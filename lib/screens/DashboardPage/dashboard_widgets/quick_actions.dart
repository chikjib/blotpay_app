import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../styles/colors.dart';
import '../../../utils/routers.dart';
import '../../ServicesPage/atc_page.dart';
import '../../ServicesPage/bulksms_page.dart';
import '../../ServicesPage/buy_airtime_page.dart';
import '../../ServicesPage/buy_data_page.dart';
import '../../ServicesPage/cable_tv_page.dart';
import '../../ServicesPage/electricity_page.dart';
import '../../ServicesPage/exam_page.dart';
import '../../ServicesPage/payvessel_service_page.dart';

class QuickActions extends StatelessWidget {
  const QuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Quick Actions",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 7),
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xffe8edf4)),
          ),
          child: Material(
            color: Colors.transparent,
            child: Column(
              children: [
                Row(
                  children: [
                    _actionItem(
                      context,
                      LucideIcons.smartphone,
                      'Airtime',
                      const BuyAirtimePage(),
                    ),
                    _actionItem(
                      context,
                      LucideIcons.wifi,
                      'Data',
                      const BuyDataPage(),
                    ),
                    _actionItem(
                      context,
                      LucideIcons.zap,
                      'Electricity',
                      const ElectricityPage(),
                    ),
                    _actionItem(
                      context,
                      LucideIcons.graduationCap,
                      'Exam Pins',
                      const ExamPage(),
                    ),
                  ],
                ),
                Row(
                  children: [
                    _actionItem(
                      context,
                      LucideIcons.gift,
                      'Game topup',
                      const PayvesselServicePage(
                        service: PayvesselService.giftCard,
                      ),
                    ),
                    _actionItem(
                      context,
                      LucideIcons.trophy,
                      'Betting',
                      const PayvesselServicePage(
                        service: PayvesselService.betting,
                      ),
                    ),
                    _actionItem(
                      context,
                      LucideIcons.globe,
                      'Travel eSIM',
                      const PayvesselServicePage(
                        service: PayvesselService.esim,
                      ),
                    ),
                    _actionItem(
                      context,
                      LucideIcons.tv,
                      'Cable',
                      const CableTvPage(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionItem(
    BuildContext ctx,
    IconData icon,
    String label,
    dynamic action,
  ) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          if (action is Widget) {
            // Navigate to the page
            PageNavigator(ctx: ctx).nextPage(page: action);
          } else if (action is Function) {
            // Call the callback function
            action();
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 3),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: lightPrimaryColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: primaryColor, size: 20),
              ),
              const SizedBox(height: 7),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showPayBillsSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
    ),
    backgroundColor: myLightGrey,
    builder: (context) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.86,
        minChildSize: 0.55,
        maxChildSize: 0.92,
        snap: true,
        snapSizes: const [0.55, 0.86, 0.92],
        builder: (context, scrollController) {
          // Share the sheet controller so upward drags expand, then scroll.
          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              controller: scrollController,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height * 0.25,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 50,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        "More",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "What would you like to do?",
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 20),
                      buildOptionTile(
                        LucideIcons.smartphone,
                        "Airtime To Cash",
                        "Convert airtime to cash",
                        () {
                          PageNavigator(
                            ctx: context,
                          ).nextPage(page: const AtcPage());
                        },
                      ),
                      buildOptionTile(
                        LucideIcons.graduationCap,
                        "Exam Pins",
                        "Buy exam pins",
                        () {
                          PageNavigator(
                            ctx: context,
                          ).nextPage(page: const ExamPage());
                        },
                      ),
                      buildOptionTile(
                        LucideIcons.building2,
                        "Electricity",
                        "Buy electricity units",
                        () {
                          PageNavigator(
                            ctx: context,
                          ).nextPage(page: const ElectricityPage());
                        },
                      ),
                      buildOptionTile(
                        FontAwesomeIcons.commentSms.data,
                        "Bulk Sms",
                        "Send sms to your family and loved ones",
                        () {
                          PageNavigator(
                            ctx: context,
                          ).nextPage(page: const BulkSmsPage());
                        },
                      ),
                      buildOptionTile(
                        LucideIcons.trophy,
                        "Betting",
                        "Fund your betting wallet",
                        () {
                          PageNavigator(ctx: context).nextPage(
                            page: const PayvesselServicePage(
                              service: PayvesselService.betting,
                            ),
                          );
                        },
                      ),
                      buildOptionTile(
                        LucideIcons.gift,
                        "Gift Cards",
                        "Buy digital gift cards",
                        () {
                          PageNavigator(ctx: context).nextPage(
                            page: const PayvesselServicePage(
                              service: PayvesselService.giftCard,
                            ),
                          );
                        },
                      ),
                      buildOptionTile(
                        LucideIcons.creditCard,
                        "Virtual Card",
                        "Issue a USD virtual card",
                        () {
                          PageNavigator(ctx: context).nextPage(
                            page: const PayvesselServicePage(
                              service: PayvesselService.card,
                            ),
                          );
                        },
                      ),
                      buildOptionTile(
                        LucideIcons.globe2,
                        "Travel eSIM",
                        "Buy global data packages",
                        () {
                          PageNavigator(ctx: context).nextPage(
                            page: const PayvesselServicePage(
                              service: PayvesselService.esim,
                            ),
                          );
                        },
                      ),
                      buildOptionTile(
                        LucideIcons.send,
                        "Transfer",
                        "Send money to a bank",
                        () {
                          PageNavigator(ctx: context).nextPage(
                            page: const PayvesselServicePage(
                              service: PayvesselService.transfer,
                            ),
                          );
                        },
                      ),
                      buildOptionTile(
                        LucideIcons.landmark,
                        "PalmPay Account",
                        "Create a one-time funding account",
                        () {
                          PageNavigator(ctx: context).nextPage(
                            page: const PayvesselServicePage(
                              service: PayvesselService.palmpay,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Widget buildOptionTile(
  IconData icon,
  String title,
  String subtitle,
  VoidCallback onTap,
) {
  return Card(
    color: white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Color(0xffe8edf4)),
    ),
    elevation: 0,
    shadowColor: white,
    margin: const EdgeInsets.only(bottom: 12),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      trailing: const Icon(
        LucideIcons.chevronRight,
        size: 18,
        color: Color(0xff8290a3),
      ),
      leading: CircleAvatar(
        backgroundColor: lightPrimaryColor,
        radius: 23,
        child: Icon(icon, color: primaryColor, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: black,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: Color(0xff64748b),
          fontSize: 11,
          height: 1.4,
        ),
      ),
      onTap: onTap,
    ),
  );
}
