import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/location_record.dart';
import '../../data/repositories/location_repository.dart';
import '../../data/services/gps_simulator.dart';

part 'tracking_event.dart';
part 'tracking_state.dart';

/// Turns simulated GPS fixes into saved location rows.
///
/// The GPS stream only adds [LocationReceived]. The handler saves the row.
class TrackingBloc extends Bloc<TrackingEvent, TrackingState> {
  TrackingBloc({required this._repository, required this._gps})
    : super(const TrackingState()) {
    on<TrackingInitialized>(_onInitialized);
    on<TrackingStarted>(_onStarted);
    on<TrackingStopped>(_onStopped);
    on<LocationReceived>(_onLocationReceived);
    on<LocationsRefreshRequested>(_onRefresh);
    add(const TrackingInitialized());
  }

  final LocationRepository _repository;
  final GpsSimulator _gps;
  StreamSubscription<GpsFix>? _fixSub;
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
  }

  void _onStarted(TrackingStarted event, Emitter<TrackingState> emit) {
    emit(state.copyWith(isTracking: true));
    _fixSub ??= _gps.fixes.listen((fix) {
      add(LocationReceived(latitude: fix.latitude, longitude: fix.longitude));
    });
    _gps.start();
  }

  Future<void> _onStopped(
    TrackingStopped event,
    Emitter<TrackingState> emit,
  ) async {
    _gps.stop();
    await _fixSub?.cancel();
    _fixSub = null;
    if (emit.isDone) {
      return;
    }
    emit(state.copyWith(isTracking: false));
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
    return super.close();
  }
}
