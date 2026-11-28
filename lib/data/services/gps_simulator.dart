import 'dart:async';
import 'dart:math';

import '../models/trip_cursor.dart';
import '../trip_route.dart';

/// Timer-based GPS so the demo runs without a device location fix.
///
/// Each fix stays on the road line in [TripRoute]. At the pickup vertex
/// the car publishes nothing for 8 seconds, then continues to the destination.
class GpsSimulator {
  GpsSimulator();

  final StreamController<({double lat, double lng})> _points =
      StreamController<({double lat, double lng})>.broadcast();
  Timer? _timer;
  double _lat = TripRoute.startLat;
  double _lng = TripRoute.startLng;

  /// Next vertex on [TripRoute.points]. The car is already on point 0.
  var _index = 1;
  var _hasEmitted = false;
  var _reachedPickup = false;
  var _reachedDestination = false;
  var _paused = false;

  /// Bumped on pause and reset so a timer that was already queued cannot move the car.
  var _generation = 0;

  /// Saved after every fix so a reopened app continues this drive.
  TripCursor get cursor => TripCursor(
    active: true,
    index: _index,
    latitude: _lat,
    longitude: _lng,
    reachedPickup: _reachedPickup,
    reachedDestination: _reachedDestination,
    paused: _paused,
  );

  /// Continues a drive that was saved before the process died.
  void restore(TripCursor trip) {
    _lat = trip.latitude;
    _lng = trip.longitude;
    final last = TripRoute.points.length;
    _index = trip.index.clamp(1, last);
    _reachedPickup = trip.reachedPickup;
    _reachedDestination = trip.reachedDestination;
    _paused = trip.paused;
    _hasEmitted = true;
  }

  /// A new point every 3 seconds — calm enough to demo offline/sync mid-trip.
  Stream<({double lat, double lng})> start() {
    if (_timer != null) {
      return _points.stream;
    }
    if (_reachedDestination) {
      return _points.stream;
    }
    // A kill during the pickup wait should sit there again, not drive off.
    if (_paused) {
      _pauseAtPickup();
      return _points.stream;
    }
    if (!_hasEmitted) {
      _emit();
    }
    _armPeriodic();
    return _points.stream;
  }

  void _armPeriodic() {
    final generation = _generation;
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (generation != _generation) {
        return;
      }
      _emit();
    });
  }

  void _emit() {
    if (_paused || _reachedDestination) {
      return;
    }
    if (_hasEmitted) {
      // ~3× the old 1s step so trip length stays similar at a 3s interval.
      var remaining = 0.0036;
      while (remaining > 1e-9 && _index < TripRoute.points.length) {
        final target = TripRoute.points[_index];
        final dLat = target.$1 - _lat;
        final dLng = target.$2 - _lng;
        final dist = sqrt(dLat * dLat + dLng * dLng);
        if (dist <= remaining) {
          _lat = target.$1;
          _lng = target.$2;
          remaining -= dist;
          final atPickup = _index == TripRoute.pickupIndex && !_reachedPickup;
          final atEnd = _index == TripRoute.points.length - 1;
          _index++;
          if (atPickup) {
            _reachedPickup = true;
            _publish();
            _pauseAtPickup();
            return;
          }
          if (atEnd) {
            _reachedDestination = true;
            _publish();
            _timer?.cancel();
            _timer = null;
            return;
          }
          continue;
        }
        final heading = atan2(dLng, dLat);
        _lat += cos(heading) * remaining;
        _lng += sin(heading) * remaining;
        remaining = 0;
      }
    }
    _hasEmitted = true;
    _publish();
  }

  void _pauseAtPickup() {
    _paused = true;
    _generation++;
    _timer?.cancel();
    _timer = null;
    // Parked on the pickup pin. No new fix until this wait is over.
    final generation = _generation;
    _timer = Timer(const Duration(seconds: 8), () {
      if (generation != _generation) {
        return;
      }
      _paused = false;
      _emit();
      _armPeriodic();
    });
  }

  void _publish() {
    if (!_points.isClosed) {
      _points.add((lat: _lat, lng: _lng));
    }
  }

  void stop() {
    _generation++;
    _timer?.cancel();
    _timer = null;
  }

  /// Back to the Lucknow start, so the next trip is not a continuation.
  void reset() {
    stop();
    _lat = TripRoute.startLat;
    _lng = TripRoute.startLng;
    _index = 1;
    _hasEmitted = false;
    _reachedPickup = false;
    _reachedDestination = false;
    _paused = false;
  }
}
