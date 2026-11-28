import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/location_record.dart';
import '../../data/repositories/location_repository.dart';
import '../../data/services/background_tracking.dart';
import '../../data/services/gps_simulator.dart';

part 'tracking_event.dart';
part 'tracking_state.dart';

/// Turns simulated GPS fixes into saved location rows.
///
/// The GPS stream only adds [LocationReceived]. The handler saves the row.
/// Leaving the app keeps the phone process awake. A force-close keeps the
/// saved cursor and this bloc continues it the next time the app opens.
class TrackingBloc extends Bloc<TrackingEvent, TrackingState> {
  TrackingBloc({
    required this._repository,
    required this._gps,
    BackgroundTracking? background,
  }) : _background = background ?? BackgroundTracking(),
       super(const TrackingState()) {
    on<TrackingInitialized>(_onInitialized);
    on<TrackingStarted>(_onStarted);
    on<TrackingStopped>(_onStopped);
    on<TrackingReset>(_onReset);
    on<LocationReceived>(_onLocationReceived);
    on<LocationsRefreshRequested>(_onRefresh);
    add(const TrackingInitialized());
  }

  final LocationRepository _repository;
  final GpsSimulator _gps;
  final BackgroundTracking _background;
  StreamSubscription<({double lat, double lng})>? _fixSub;
  StreamSubscription<void>? _changeSub;

  Future<void> _onInitialized(
    TrackingInitialized event,
    Emitter<TrackingState> emit,
  ) async {
    await _changeSub?.cancel();
    if (isClosed) {
      return;
    }
    _changeSub = _repository.onChange.listen((_) {
      add(const LocationsRefreshRequested());
    });
    await _reload(emit);
    final trip = await _repository.readTrip();
    if (!trip.active || isClosed || emit.isDone) {
      return;
    }
    _gps.restore(trip);
    await _begin(emit);
  }

  Future<void> _onStarted(
    TrackingStarted event,
    Emitter<TrackingState> emit,
  ) {
    return _begin(emit);
  }

  Future<void> _begin(Emitter<TrackingState> emit) async {
    if (emit.isDone) {
      return;
    }
    emit(state.copyWith(isTracking: true));
    await _repository.saveTrip(_gps.cursor);
    await _background.start();
    if (isClosed) {
      return;
    }
    _fixSub ??= _gps.start().listen((point) {
      add(LocationReceived(latitude: point.lat, longitude: point.lng));
    });
  }

  Future<void> _onStopped(
    TrackingStopped event,
    Emitter<TrackingState> emit,
  ) async {
    await _endDrive();
    if (emit.isDone) {
      return;
    }
    emit(state.copyWith(isTracking: false));
  }

  Future<void> _onReset(TrackingReset event, Emitter<TrackingState> emit) async {
    _gps.reset();
    await _fixSub?.cancel();
    _fixSub = null;
    await _background.stop();
    await _repository.clearTrip();
    await _repository.clearLocations();
    if (emit.isDone) {
      return;
    }
    emit(state.copyWith(isTracking: false, records: const []));
  }

  Future<void> _endDrive() async {
    _gps.stop();
    await _fixSub?.cancel();
    _fixSub = null;
    await _background.stop();
    await _repository.clearTrip();
  }

  Future<void> _onLocationReceived(
    LocationReceived event,
    Emitter<TrackingState> emit,
  ) async {
    if (!state.isTracking) {
      return;
    }
    await _repository.saveLocation(
      LocationRecord(latitude: event.latitude, longitude: event.longitude),
    );
    await _repository.saveTrip(_gps.cursor);
  }

  Future<void> _onRefresh(
    LocationsRefreshRequested event,
    Emitter<TrackingState> emit,
  ) {
    return _reload(emit);
  }

  Future<void> _reload(Emitter<TrackingState> emit) async {
    final records = await _repository.getAll();
    if (emit.isDone) {
      return;
    }
    emit(state.copyWith(records: records));
  }

  @override
  Future<void> close() async {
    _gps.stop();
    await _fixSub?.cancel();
    await _changeSub?.cancel();
    // The saved cursor stays. Closing the widget tree is not a force-stop,
    // and the next launch continues a trip that was still active.
    return super.close();
  }
}
