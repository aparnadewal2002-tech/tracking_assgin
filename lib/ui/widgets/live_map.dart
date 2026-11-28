import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../data/models/location_record.dart';
import '../../data/trip_route.dart';

/// Street map of the drive.
///
/// This is the usual OpenStreetMap style, with no API key. The .org tile
/// host is blocked here and also makes flutter_map print a banner.
/// The car glides between saved points so the drive is visible.
class LiveMap extends StatefulWidget {
  const LiveMap({required this.records, super.key});

  final List<LocationRecord> records;

  @override
  State<LiveMap> createState() => _LiveMapState();
}

class _LiveMapState extends State<LiveMap> with SingleTickerProviderStateMixin {
  static final _start = LatLng(TripRoute.startLat, TripRoute.startLng);
  static final _pickup = LatLng(TripRoute.pickupLat, TripRoute.pickupLng);

  /// Same coordinates the car is driving toward.
  static final _destination = LatLng(
    TripRoute.destinationLat,
    TripRoute.destinationLng,
  );

  /// The road the car follows, not a straight line between the stops.
  static final _route = [
    for (final point in TripRoute.points) LatLng(point.$1, point.$2),
  ];

  final MapController _controller = MapController();
  final Distance _distance = const Distance();
  late final AnimationController _drive;

  LatLng? _from;
  LatLng? _to;

  /// Material's car icon faces east, so north is a quarter turn back.
  double _iconTurns = -math.pi / 2;

  /// Keeps the car on the pickup pin even if the next fix arrives early.
  Timer? _pickupHold;
  var _holdingAtPickup = false;
  var _heldAtPickup = false;

  @override
  void initState() {
    super.initState();
    _drive = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    final latest = _latest(widget.records);
    if (latest != null) {
      _to = LatLng(latest.latitude, latest.longitude);
      _from = widget.records.length < 2
          ? _to
          : LatLng(widget.records[1].latitude, widget.records[1].longitude);
      _iconTurns = _iconAngle(_from!, _to!);
      _drive.value = 1;
    }
  }

  @override
  void didUpdateWidget(LiveMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final latest = _latest(widget.records);
    final previous = _latest(oldWidget.records);
    if (latest == null) {
      // The trip was cleared. Drop the car so the route looks new.
      _pickupHold?.cancel();
      _holdingAtPickup = false;
      _heldAtPickup = false;
      _from = null;
      _to = null;
      _drive.value = 0;
      _frameRoute();
      return;
    }
    if (_holdingAtPickup || latest.id == previous?.id) {
      return;
    }
    final next = LatLng(latest.latitude, latest.longitude);
    if (!_heldAtPickup && _isPickup(next)) {
      _parkAtPickup();
      return;
    }
    _from = _car ?? next;
    _to = next;
    _iconTurns = _iconAngle(_from!, _to!);
    _drive.forward(from: 0);
  }

  void _parkAtPickup() {
    _heldAtPickup = true;
    _holdingAtPickup = true;
    _from = _pickup;
    _to = _pickup;
    _drive.value = 1;
    _pickupHold?.cancel();
    _pickupHold = Timer(const Duration(seconds: 8), () {
      _holdingAtPickup = false;
      final latest = _latest(widget.records);
      if (!mounted || latest == null) {
        return;
      }
      final next = LatLng(latest.latitude, latest.longitude);
      if (_isPickup(next)) {
        return;
      }
      _from = _pickup;
      _to = next;
      _iconTurns = _iconAngle(_pickup, next);
      _drive.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _pickupHold?.cancel();
    _drive.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final latest = _latest(widget.records);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: _destination,
              initialZoom: 12,
              onMapReady: _frameRoute,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.de/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.tracking',
              ),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _route,
                    strokeWidth: 4,
                    color: const Color(0xFF0F766E),
                    strokeCap: StrokeCap.round,
                    strokeJoin: StrokeJoin.round,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _pickup,
                    width: 88,
                    height: 36,
                    alignment: Alignment.topCenter,
                    child: _StopMarker(label: 'Pickup', icon: Icons.warehouse),
                  ),
                  Marker(
                    point: _destination,
                    width: 40,
                    height: 40,
                    alignment: Alignment.bottomCenter,
                    child: const Icon(
                      Icons.location_on,
                      color: Color(0xFFDC2626),
                      size: 40,
                      shadows: [Shadow(color: Colors.white, blurRadius: 6)],
                    ),
                  ),
                ],
              ),
              AnimatedBuilder(
                animation: _drive,
                builder: (context, child) {
                  final line = _trail();
                  if (line.length < 2) {
                    return const SizedBox.shrink();
                  }
                  return PolylineLayer(
                    polylines: [
                      // White edge keeps the route readable on top of the roads.
                      Polyline(
                        points: line,
                        strokeWidth: 5,
                        color: const Color(0xFF1565C0),
                        borderStrokeWidth: 3,
                        borderColor: Colors.white,
                        strokeCap: StrokeCap.round,
                        strokeJoin: StrokeJoin.round,
                      ),
                    ],
                  );
                },
              ),
              AnimatedBuilder(
                animation: _drive,
                builder: (context, child) {
                  final car = _car;
                  if (car == null) {
                    return const SizedBox.shrink();
                  }
                  return MarkerLayer(
                    markers: [
                      Marker(
                        point: car,
                        width: 100,
                        height: 88,
                        alignment: Alignment.center,
                        child: _DriverMarker(
                          turns: _iconTurns,
                          waiting: _holdingAtPickup || _isPickup(_to),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          AnimatedBuilder(
            animation: _drive,
            builder: (context, child) {
              final here =
                  _car ??
                  (latest == null
                      ? _start
                      : LatLng(latest.latitude, latest.longitude));
              final km = _distance.as(LengthUnit.Kilometer, here, _destination);
              final atPickup = _isPickup(
                latest == null
                    ? null
                    : LatLng(latest.latitude, latest.longitude),
              );
              return Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: _DistanceChip(kilometers: km, waitingAtPickup: atPickup),
              );
            },
          ),
        ],
      ),
    );
  }

  bool _isPickup(LatLng? point) {
    if (point == null) {
      return false;
    }
    return (point.latitude - TripRoute.pickupLat).abs() < 0.00001 &&
        (point.longitude - TripRoute.pickupLng).abs() < 0.00001;
  }

  LocationRecord? _latest(List<LocationRecord> records) {
    if (records.isEmpty) {
      return null;
    }
    return records.first;
  }

  LatLng? get _car {
    final to = _to;
    if (to == null) {
      return null;
    }
    final from = _from ?? to;
    final t = _drive.value;
    return LatLng(
      from.latitude + (to.latitude - from.latitude) * t,
      from.longitude + (to.longitude - from.longitude) * t,
    );
  }

  List<LatLng> _trail() {
    final saved = widget.records.reversed
        .map((record) => LatLng(record.latitude, record.longitude))
        .toList();
    final car = _car;
    if (car == null || saved.isEmpty) {
      return saved;
    }
    return [...saved.sublist(0, saved.length - 1), car];
  }

  double _iconAngle(LatLng from, LatLng to) {
    final dLat = to.latitude - from.latitude;
    final dLng = to.longitude - from.longitude;
    if (dLat.abs() < 1e-9 && dLng.abs() < 1e-9) {
      return _iconTurns;
    }
    return math.atan2(dLng, dLat) - math.pi / 2;
  }

  /// Keeps the driver, pickup, and destination in one frame.
  ///
  /// A street-level follow hid everything ahead of the car.
  void _frameRoute() {
    final here = _car ?? _start;
    try {
      _controller.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints([here, ..._route]),
          padding: const EdgeInsets.fromLTRB(28, 48, 28, 56),
          maxZoom: 14,
        ),
      );
    } on Exception {
      return;
    }
  }
}

class _StopMarker extends StatelessWidget {
  const _StopMarker({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFF12211E),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 12),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DistanceChip extends StatelessWidget {
  const _DistanceChip({
    required this.kilometers,
    required this.waitingAtPickup,
  });

  final double kilometers;
  final bool waitingAtPickup;

  @override
  Widget build(BuildContext context) {
    final label = waitingAtPickup
        ? 'Waiting at pickup'
        : kilometers < 0.1
        ? '${(kilometers * 1000).round()} m to destination'
        : '${kilometers.toStringAsFixed(1)} km to destination';
    return Align(
      alignment: Alignment.center,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF12211E),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _DriverMarker extends StatelessWidget {
  const _DriverMarker({required this.turns, required this.waiting});

  final double turns;
  final bool waiting;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      height: 72,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: turns,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF00695C), width: 2),
              ),
              child: const Icon(
                Icons.directions_car,
                color: Color(0xFF00695C),
                size: 22,
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: waiting
                    ? const Color(0xFFB45309)
                    : const Color(0xFF00695C),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                waiting ? 'Waiting' : 'Aman Shah',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
