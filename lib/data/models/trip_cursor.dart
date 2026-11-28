/// Where the simulated drive stopped, so a killed app can continue.
class TripCursor {
  const TripCursor({
    required this.active,
    required this.index,
    required this.latitude,
    required this.longitude,
    required this.reachedPickup,
    required this.reachedDestination,
    required this.paused,
  });

  final bool active;
  final int index;
  final double latitude;
  final double longitude;
  final bool reachedPickup;
  final bool reachedDestination;

  /// True while the car is sitting on the pickup pin.
  final bool paused;

  static const inactive = TripCursor(
    active: false,
    index: 1,
    latitude: 0,
    longitude: 0,
    reachedPickup: false,
    reachedDestination: false,
    paused: false,
  );
}
