import 'alert_service_stub.dart'
    if (dart.library.js_interop) 'alert_service_web.dart';

class AlertService {
  static void enableBackgroundKeepAlive() {
    AlertServicePlatform.enableBackgroundKeepAlive();
  }

  static void playChime() {
    AlertServicePlatform.playChime();
  }

  static Future<String> requestNotificationPermission() {
    return AlertServicePlatform.requestNotificationPermission();
  }

  static String getNotificationPermission() {
    return AlertServicePlatform.getNotificationPermission();
  }

  static void showNotification({
    required String title,
    required String body,
    String? orderId,
  }) {
    AlertServicePlatform.showNotification(
      title: title,
      body: body,
      orderId: orderId,
    );
  }

  static void startTitleBlink(String text) {
    AlertServicePlatform.startTitleBlink(text);
  }

  static void stopTitleBlink() {
    AlertServicePlatform.stopTitleBlink();
  }

  static void unlockAudio() {
    AlertServicePlatform.unlockAudio();
  }

  static void requestWakeLock() {
    AlertServicePlatform.requestWakeLock();
  }

  static void setTabResumedCallback(void Function() callback) {
    AlertServicePlatform.setTabResumedCallback(callback);
  }
}
