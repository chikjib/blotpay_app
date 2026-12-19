import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Device consent survives logout, login, and account switching.
class PushNotificationService {
  static const preferenceKey = 'push_notifications_enabled';

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(preferenceKey) ?? false;
  }

  static Future<void> restore() async {
    if (await isEnabled()) {
      await OneSignal.User.pushSubscription.optIn();
    } else {
      await OneSignal.User.pushSubscription.optOut();
    }
  }

  static Future<bool> setEnabled(bool enabled) async {
    if (enabled) {
      final granted = await OneSignal.Notifications.requestPermission(true);
      if (!granted) return false;
      await OneSignal.User.pushSubscription.optIn();
    } else {
      await OneSignal.User.pushSubscription.optOut();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(preferenceKey, enabled);
    return true;
  }
}
