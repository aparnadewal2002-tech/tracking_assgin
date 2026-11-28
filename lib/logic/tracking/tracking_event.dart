part of 'tracking_bloc.dart';

abstract class TrackingEvent extends Equatable {
  const TrackingEvent();

  @override
  List<Object?> get props => [];
}

class TrackingInitialized extends TrackingEvent {
  const TrackingInitialized();
}

class TrackingStarted extends TrackingEvent {
  const TrackingStarted();
}

class TrackingStopped extends TrackingEvent {
  const TrackingStopped();
}

class TrackingReset extends TrackingEvent {
  const TrackingReset();
}

class LocationReceived extends TrackingEvent {
  const LocationReceived({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  @override
  List<Object?> get props => [latitude, longitude];
}

class LocationsRefreshRequested extends TrackingEvent {
  const LocationsRefreshRequested();
}
