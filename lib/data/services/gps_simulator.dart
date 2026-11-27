import 'dart:async';
import 'dart:math';

/// Timer-based GPS so the demo runs without a device location fix.
class GpsSimulator {
  GpsSimulator({Random? random}) : _random = random ?? Random();

  final Random _random;
  final StreamController<({double lat, double lng})> _points =
      StreamController<({double lat, double lng})>.broadcast();
  Timer? _timer;
  double _lat = 26.8467;
  double _lng = 80.9462;
  var _hasEmitted = false;

  /// A new point every 3 seconds, beginning at Lucknow and then drifting.
  Stream<({double lat, double lng})> start() {
    if (_timer != null) {
      return _points.stream;
    }
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (_hasEmitted) {
        // A small random step reads as a driver moving, not a fixed ruler line.
        _lat += (_random.nextDouble() - 0.5) * 0.001;
        _lng += (_random.nextDouble() - 0.5) * 0.001;
      }
      _hasEmitted = true;
      if (!_points.isClosed) {
        _points.add((lat: _lat, lng: _lng));
      }
    });
    return _points.stream;
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
