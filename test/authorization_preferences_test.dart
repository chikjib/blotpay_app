import 'dart:convert';
import 'package:blotpay/providers/AuthProvider/auth_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'dart:async';
import 'package:blotpay/providers/Database/db_provider.dart';
import 'package:blotpay/screens/ServicesPage/authorize_transaction.dart';
import 'package:blotpay/screens/services/push_notification_service.dart';
import 'package:blotpay/screens/services/secure_auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <String>[];
  var permission = true;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    calls.clear();
    permission = true;
    for (final channel in [
      'OneSignal#pushsubscription',
      'OneSignal#notifications',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(channel), (call) async {
            calls.add(call.method);
            if (call.method == 'OneSignal#requestPermission') return permission;
            return null;
          });
    }
  });

  Future<void> enterPin(WidgetTester tester) async {
    for (final digit in ['1', '2', '3', '4']) {
      final key = find.widgetWithText(ElevatedButton, digit);
      await tester.ensureVisible(key);
      await tester.tap(key);
      await tester.pump();
    }
  }

  testWidgets('four digits submit once; in-flight input and back are blocked', (
    tester,
  ) async {
    final pending = Completer<void>();
    final errors = ValueNotifier<String?>(null);
    final pins = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: AuthorizeTransactionModal(
          errorNotifier: errors,
          onPinComplete: (pin) {
            pins.add(pin);
            return pending.future;
          },
        ),
      ),
    );
    await tester.pump();
    await enterPin(tester);
    expect(pins, ['1234']);
    expect(
      tester
          .widgetList<ElevatedButton>(find.byType(ElevatedButton))
          .every((button) => button.onPressed == null),
      isTrue,
    );
    final pop = tester.widget<PopScope>(find.byType(PopScope));
    expect(pop.canPop, isFalse);
    pending.complete();
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    errors.dispose();
  });

  testWidgets('identical invalid-PIN errors allow multiple retries', (
    tester,
  ) async {
    final errors = ValueNotifier<String?>(null);
    var count = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: AuthorizeTransactionModal(
          errorNotifier: errors,
          onPinComplete: (_) async {
            count++;
            errors.value = 'Invalid transaction pin';
          },
        ),
      ),
    );
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await enterPin(tester);
      expect(find.text('Invalid transaction pin'), findsOneWidget);
    }
    expect(count, 3);
    await tester.pumpWidget(const SizedBox());
    errors.dispose();
  });

  testWidgets('callback exceptions recover without leaving keypad locked', (
    tester,
  ) async {
    final errors = ValueNotifier<String?>(null);
    await tester.pumpWidget(
      MaterialApp(
        home: AuthorizeTransactionModal(
          errorNotifier: errors,
          onPinComplete: (_) async => throw StateError('network failed'),
        ),
      ),
    );
    await tester.pump();
    await enterPin(tester);
    expect(
      find.text('Unable to authorize transaction. Please try again.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, '1'))
          .onPressed,
      isNotNull,
    );
    await tester.pumpWidget(const SizedBox());
    errors.dispose();
  });

  testWidgets('biometric authorization recovers after errors and cancellation', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'biometric_tx_enabled': true});
    await SecureAuthService.saveTransactionPin('4321');
    var accepted = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/local_auth'),
          (call) async {
            if (call.method == 'authenticate') return accepted;
            if (call.method == 'getAvailableBiometrics') return ['fingerprint'];
            return true;
          },
        );
    final errors = ValueNotifier<String?>(null);
    final pins = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: AuthorizeTransactionModal(
          errorNotifier: errors,
          onPinComplete: (pin) async {
            pins.add(pin);
            errors.value = 'Invalid transaction pin';
          },
        ),
      ),
    );
    await tester.pump();
    final button = find.ancestor(
      of: find.byIcon(Icons.fingerprint),
      matching: find.byType(ElevatedButton),
    );
    // The app uses a Lucide fingerprint; the final keypad button is the biometric button.
    final biometric = button.evaluate().isNotEmpty
        ? button
        : find.byType(ElevatedButton).last;
    await tester.ensureVisible(biometric);
    for (var i = 0; i < 2; i++) {
      await tester.tap(biometric);
      await tester.pump();
    }
    expect(pins, ['4321', '4321']);
    accepted = false;
    await tester.tap(biometric);
    await tester.pump();
    expect(pins.length, 2);
    expect(tester.widget<ElevatedButton>(biometric).onPressed, isNotNull);
    await tester.pumpWidget(const SizedBox());
    errors.dispose();
  });

  test(
    'enabled push restores without opting out; denial preserves consent',
    () async {
      expect(await PushNotificationService.setEnabled(true), isTrue);
      calls.clear();
      await PushNotificationService.restore();
      expect(calls, ['OneSignal#optIn']);
      permission = false;
      expect(await PushNotificationService.setEnabled(true), isFalse);
      expect(await PushNotificationService.isEnabled(), isTrue);
      expect(await PushNotificationService.setEnabled(false), isTrue);
      expect(await PushNotificationService.isEnabled(), isFalse);
    },
  );

  testWidgets(
    'logout clears both session tokens and preserves biometric and push settings',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'biometric_login_enabled': true,
        'biometric_tx_enabled': true,
        'push_notifications_enabled': true,
      });
      await SecureAuthService.saveLoginCredentials('person', 'password');
      await SecureAuthService.saveTransactionPin('1234');
      final db = DatabaseProvider();
      await db.saveToken('access', 'refresh');
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (value) {
              context = value;
              return const SizedBox();
            },
          ),
        ),
      );
      // A disposed context skips navigation while exercising the real logout cleanup.
      await tester.pumpWidget(const SizedBox());
      await db.logOut(context);
      expect(await db.getToken(), isEmpty);
      expect(await db.getRefreshToken(), isEmpty);
      expect(
        (await SecureAuthService.getStoredLoginCredentials())?['identifier'],
        'person',
      );
      expect(await SecureAuthService.getTransactionPin(), '1234');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('biometric_login_enabled'), isTrue);
      expect(prefs.getBool('biometric_tx_enabled'), isTrue);
      expect(await PushNotificationService.isEnabled(), isTrue);
    },
  );

  test(
    'switching accounts keeps push consent and removes prior account biometrics',
    () async {
      SharedPreferences.setMockInitialValues({
        'biometric_login_enabled': true,
        'biometric_tx_enabled': true,
        'push_notifications_enabled': true,
      });
      await SecureAuthService.saveLoginCredentials('previous-user', 'password');
      await SecureAuthService.saveTransactionPin('1234');
      await DatabaseProvider().switchUser();
      expect(await PushNotificationService.isEnabled(), isTrue);
      expect(await SecureAuthService.getStoredLoginCredentials(), isNull);
      expect(await SecureAuthService.getTransactionPin(), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('biometric_login_enabled') ?? false, isFalse);
      expect(prefs.getBool('biometric_tx_enabled') ?? false, isFalse);
    },
  );

  test(
    'PIN changes update saved biometric PIN only for an opted-in user',
    () async {
      await SecureAuthService.updateTransactionPinIfEnabled('4321');
      expect(await SecureAuthService.getTransactionPin(), isNull);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('biometric_tx_enabled', true);
      await SecureAuthService.updateTransactionPinIfEnabled('4321');
      expect(await SecureAuthService.getTransactionPin(), '4321');
    },
  );
  test(
    'same-account login preserves opt-ins and refreshes saved credentials',
    () async {
      SharedPreferences.setMockInitialValues({
        'biometric_login_enabled': true,
        'biometric_tx_enabled': true,
        'push_notifications_enabled': true,
      });
      await DatabaseProvider().saveUserDetails(
        jsonEncode({
          'data': {'id': 7, 'username': 'person'},
        }),
      );
      await SecureAuthService.saveTransactionPin('1234');
      final result = await http.runWithClient(
        () => AuthenticationProvider().loginUser(
          identifier: 'person',
          password: ' new password ',
        ),
        () => MockClient((request) async {
          expect(request.url.path, '/v1/auth/login/');
          expect(jsonDecode(request.body)['password'], ' new password ');
          return http.Response(
            jsonEncode({
              'data': {
                'access': 'access',
                'refresh': 'refresh',
                'user': {'id': 7, 'username': 'person'},
                'transactions': [],
              },
            }),
            200,
          );
        }),
      );
      expect(result['success'], isTrue);
      expect((await DatabaseProvider().getUserDetails()).data?.id, 7);
      expect(
        (await SecureAuthService.getStoredLoginCredentials())?['password'],
        ' new password ',
      );
      expect(await SecureAuthService.getTransactionPin(), '1234');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('biometric_login_enabled'), isTrue);
      expect(await PushNotificationService.isEnabled(), isTrue);
    },
  );

  test(
    'failed login leaves saved preferences and biometric credentials intact',
    () async {
      SharedPreferences.setMockInitialValues({
        'biometric_login_enabled': true,
        'push_notifications_enabled': true,
      });
      await SecureAuthService.saveLoginCredentials('person', 'saved-password');
      final result = await http.runWithClient(
        () => AuthenticationProvider().loginUser(
          identifier: 'other-person',
          password: 'incorrect',
        ),
        () => MockClient(
          (_) async => http.Response(
            '{"errors":[{"detail":"Incorrect credentials"}]}',
            401,
          ),
        ),
      );
      expect(result['success'], isFalse);
      expect(
        (await SecureAuthService.getStoredLoginCredentials())?['identifier'],
        'person',
      );
      expect(await PushNotificationService.isEnabled(), isTrue);
      expect(
        (await SharedPreferences.getInstance()).getBool(
          'biometric_login_enabled',
        ),
        isTrue,
      );
    },
  );
}
