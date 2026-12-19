import '../ServicesPage/services_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:blotpay/screens/AccountPage/account_page.dart';
import 'package:blotpay/screens/DashboardPage/dashboard_page.dart';
import '../ServicesPage/payvessel_service_page.dart';
import 'package:blotpay/styles/colors.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  int _currentIndex = 0;

  List<Widget> _screens() => [
    const DashboardPage(),
    const ServicesPage(),
    const PayvesselServicePage(service: PayvesselService.card),
    // const ReferralPage(),
    const AccountPage(),
  ];
  void onItemTapped(int value) {
    setState(() {
      _currentIndex = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: myLightGrey,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: black,
        systemNavigationBarDividerColor: black,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
    final List<Widget> screens = _screens();
    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xffe8edf4))),
        ),
        child: BottomNavigationBar(
          elevation: 0,
          selectedIconTheme: const IconThemeData(size: 24),
          unselectedIconTheme: const IconThemeData(size: 22),
          type: BottomNavigationBarType.fixed,
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Icon(LucideIcons.house),
              label: 'Home',
              tooltip: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(LucideIcons.shoppingCart),
              label: 'Services',
            ),
            BottomNavigationBarItem(
              icon: Icon(LucideIcons.creditCard),
              label: 'Virtual Card',
              tooltip: 'Virtual Card',
            ),
            // BottomNavigationBarItem(
            //   icon: Icon(LucideIcons.layoutDashboard),
            //   label: 'Referrals',
            //   tooltip: 'Referrals'
            // ),
            BottomNavigationBarItem(
              icon: Icon(LucideIcons.user),
              label: 'Profile',
              tooltip: 'Profile',
            ),
          ],
          currentIndex: _currentIndex,
          showUnselectedLabels: true,
          selectedItemColor: primaryColor,
          unselectedItemColor: const Color(0xff64748b),

          onTap: onItemTapped,
          selectedLabelStyle: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
          unselectedLabelStyle: TextStyle(color: black, fontSize: 12),
          // elevation: 2,
          backgroundColor: white,
        ),
      ),
    );
  }
}
