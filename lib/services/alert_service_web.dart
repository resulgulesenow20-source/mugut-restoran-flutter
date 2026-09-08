import 'dart:js_interop';

@JS('playRestaurantChime')
external void _jsPlayRestaurantChime();

@JS('requestNotificationPermission')
external JSPromise<JSString>? _jsRequestNotificationPermission();

@JS('getNotificationPermission')
external JSString? _jsGetNotificationPermission();

@JS('showOrderNotification')
external void _jsShowOrderNotification(JSString title, JSString body, JSString orderId);

@JS('startOrderBlink')
external void _jsStartOrderBlink(JSString text);

@JS('stopOrderBlink')
external void _jsStopOrderBlink();

@JS('unlockAudio')
external void _jsUnlockAudio();

@JS('requestWakeLock')
external void _jsRequestWakeLock();

@JS('enableBackgroundKeepAlive')
external void _jsEnableBackgroundKeepAlive();

@JS('onTabResumed')
external set _jsOnTabResumed(JSFunction? callback);

class AlertServicePlatform {
  static void enableBackgroundKeepAlive() {
    try {
      _jsEnableBackgroundKeepAlive();
    } catch (_) {}
  }
  static void playChime() {
    try {
      _jsPlayRestaurantChime();
    } catch (_) {}
  }

  static Future<String> requestNotificationPermission() async {
    try {
      final promise = _jsRequestNotificationPermission();
      if (promise != null) {
        final result = await promise.toDart;
        return result.toDart;
      }
    } catch (_) {}
    return 'default';
  }

  static String getNotificationPermission() {
    try {
      final res = _jsGetNotificationPermission();
      return res?.toDart ?? 'default';
    } catch (_) {
      return 'default';
    }
  }

  static void showNotification({
    required String title,
    required String body,
    String? orderId,
  }) {
    try {
      _jsShowOrderNotification(title.toJS, body.toJS, (orderId ?? '').toJS);
    } catch (_) {}
  }

  static void startTitleBlink(String text) {
    try {
      _jsStartOrderBlink(text.toJS);
    } catch (_) {}
  }

  static void stopTitleBlink() {
    try {
      _jsStopOrderBlink();
    } catch (_) {}
  }

  static void unlockAudio() {
    try {
      _jsUnlockAudio();
    } catch (_) {}
  }

  static void requestWakeLock() {
    try {
      _jsRequestWakeLock();
    } catch (_) {}
  }

  static void setTabResumedCallback(void Function() callback) {
    try {
      _jsOnTabResumed = callback.toJS;
    } catch (_) {}
  }
}
