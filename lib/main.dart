import 'dart:async';

import 'package:blotpay/providers/PackageProvider/beneficiary_provider.dart';
import 'package:blotpay/providers/ReferralProvider/referral_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/services/push_notification_service.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:blotpay/providers/AuthProvider/auth_provider.dart';
import 'package:blotpay/providers/Database/db_provider.dart';
import 'package:blotpay/providers/PackageProvider/airtime2cash_provider.dart';
import 'package:blotpay/providers/PackageProvider/airtime_provider.dart';
import 'package:blotpay/providers/PackageProvider/bulk_sms_provider.dart';
import 'package:blotpay/providers/PackageProvider/cable_provider.dart';
import 'package:blotpay/providers/PackageProvider/data_provider.dart';
import 'package:blotpay/providers/PaymentProvider/payment_provider.dart';
import 'package:blotpay/providers/SlideProvider/slides_provider.dart';
import 'package:blotpay/providers/TransactionProvider/transaction_provider.dart';
import 'package:blotpay/providers/UserProvider/user_provider.dart';
import 'package:blotpay/splash.dart';
import 'package:blotpay/styles/colors.dart';
import 'package:provider/provider.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'providers/PackageProvider/electricity_provider.dart';
import 'providers/PackageProvider/exam_provider.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) {
  // ignore: avoid_print
  print(
    'notification(${notificationResponse.id}) action tapped: '
    '${notificationResponse.actionId} with'
    ' payload: ${notificationResponse.payload}',
  );
  if (notificationResponse.input?.isNotEmpty ?? false) {
    // ignore: avoid_print
    print(
      'notification action tapped with input: ${notificationResponse.input}',
    );
  }
}

Future<void> _initializeLocalNotifications() async {
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('bpro_notification_icon');

  const DarwinInitializationSettings initializationSettingsIOS =
      DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

  const DarwinInitializationSettings initializationSettingsMacOS =
      DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
    iOS: initializationSettingsIOS,
    macOS: initializationSettingsMacOS,
  );

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);
}

Future<void> _initializeOneSignal() async {
  // Debug logs
  OneSignal.Debug.setLogLevel(OSLogLevel.none);
  OneSignal.Debug.setAlertLevel(OSLogLevel.none);

  // Initialize with your OneSignal app ID
  OneSignal.initialize("f73d1186-4a67-4b6b-90be-e0319829d1cb");

  await PushNotificationService.restore();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const MyApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_initializeNotifications());
  });
}

Future<void> _initializeNotifications() async {
  // Notifications are optional: a plugin failure must not prevent startup.
  for (final initialize in [
    _initializeLocalNotifications,
    _initializeOneSignal,
  ]) {
    try {
      await initialize().timeout(const Duration(seconds: 10));
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Blotpay notification initialization',
        ),
      );
    }
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    // final textTheme = Theme.of(context).textTheme;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: primaryColor,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: black,
        systemNavigationBarDividerColor: black,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthenticationProvider()),
        ChangeNotifierProvider(create: (_) => DatabaseProvider()),
        ChangeNotifierProvider(create: (_) => SlideProvider()),
        ChangeNotifierProvider(create: (_) => AirtimeProvider()),
        ChangeNotifierProvider(create: (_) => DataProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => CableProvider()),
        ChangeNotifierProvider(create: (_) => ElectricityProvider()),
        ChangeNotifierProvider(create: (_) => ExamProvider()),
        ChangeNotifierProvider(create: (_) => Airtime2CashProvider()),
        ChangeNotifierProvider(create: (_) => BulkSmsProvider()),
        ChangeNotifierProvider(create: (_) => TransactionProvider()),
        ChangeNotifierProvider(create: (_) => PaymentProvider()),
        ChangeNotifierProvider(create: (_) => ReferralProvider()),
        ChangeNotifierProvider(create: (_) => BeneficiaryProvider()),
      ],
      child: MaterialApp(
        title: 'Blotpay',
        debugShowCheckedModeBanner: false,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.textScalerOf(context).scale(1) * .9,
            ),
          ),
          child: child!,
        ),
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: primaryColor,
            primary: primaryColor,
            secondary: primaryColor,
            tertiary: primaryColor,
            primaryContainer: lightPrimaryColor,
            secondaryContainer: lightPrimaryColor,
            tertiaryContainer: lightPrimaryColor,
            surface: Colors.white,
            surfaceTint: primaryColor,
            surfaceContainerLowest: Colors.white,
            surfaceContainerLow: const Color(0xfff5f9fe),
            surfaceContainer: const Color(0xfff0f6fc),
            surfaceContainerHigh: lightPrimaryColor,
            surfaceDim: const Color(0xffdce7f3),
            inverseSurface: const Color(0xff172b4d),
            inversePrimary: const Color(0xffb9d9fa),
            onInverseSurface: Colors.white,
            onSurface: const Color(0xff172b4d),
            onSurfaceVariant: const Color(0xff64748b),
            surfaceContainerHighest: lightPrimaryColor,
            outline: const Color(0xff8299b5),
            outlineVariant: const Color(0xffdce7f3),
            onPrimaryContainer: primaryColor,
            onSecondaryContainer: primaryColor,
            onTertiaryContainer: primaryColor,
          ),
          scaffoldBackgroundColor: Colors.white,
          inputDecorationTheme: InputDecorationTheme(
            isDense: true,
            constraints: const BoxConstraints(minHeight: 56),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 18,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor, width: 2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor, width: 2),
            ),
          ),
          appBarTheme: AppBarTheme(backgroundColor: primaryColor),
          fontFamily: "Rubik",
          primaryColor: primaryColor,
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
