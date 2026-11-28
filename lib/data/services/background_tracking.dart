import 'package:flutter/services.dart';

/// Keeps the process alive after the driver leaves the screen.
///
/// Android shows a foreground-service notification. iOS starts location
/// updates so the system does not suspend the app while the phone is locked.
/// A force-stop still ends the process; saved points and the trip cursor remain.
class BackgroundTracking {
  static const _channel = MethodChannel('com.example.tracking/background');

  Future<void> start() async {
    try {
      await _channel.invokeMethod<void>('start');
    } on MissingPluginException {
      // Desktop and widget tests have no phone service.
    } on PlatformException {
      // Permission denied. Points still save while this screen is open.
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // Desktop and widget tests have no phone service.
    } on PlatformException {
      // The service was already gone.
    }
  }
}
