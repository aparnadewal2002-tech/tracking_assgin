part of 'tracking_bloc.dart';

class TrackingState extends Equatable {
  const TrackingState({this.isTracking = false, this.records = const []});

  final bool isTracking;
  final List<LocationRecord> records;

  int get syncedCount => records.where((record) => record.isSynced).length;

  TrackingState copyWith({bool? isTracking, List<LocationRecord>? records}) {
    return TrackingState(
      isTracking: isTracking ?? this.isTracking,
      records: records ?? this.records,
    );
  }

  @override
  List<Object?> get props => [isTracking, records];
}
