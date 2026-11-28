import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

/// A GPS sample kept until it is uploaded.
///
/// The id is assigned when the record is created so a later retry still
/// refers to the same sample and the server can drop duplicates.
class LocationRecord extends Equatable {
  LocationRecord({
    String? id,
    required this.latitude,
    required this.longitude,
    DateTime? timestamp,
    this.isSynced = false,
    this.retryCount = 0,
  }) : id = id ?? _uuid.v4(),
       timestamp = timestamp ?? DateTime.now();

  static const _uuid = Uuid();

  final String id;
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final bool isSynced;
  final int retryCount;

  /// sqflite has no boolean type, so [isSynced] is stored as 0 or 1.
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'is_synced': isSynced ? 1 : 0,
      'retry_count': retryCount,
    };
  }

  factory LocationRecord.fromMap(Map<String, Object?> map) {
    return LocationRecord(
      id: map['id']! as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']! as int),
      isSynced: map['is_synced'] == 1,
      retryCount: map['retry_count']! as int,
    );
  }

  LocationRecord copyWith({
    String? id,
    double? latitude,
    double? longitude,
    DateTime? timestamp,
    bool? isSynced,
    int? retryCount,
  }) {
    return LocationRecord(
      id: id ?? this.id,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timestamp: timestamp ?? this.timestamp,
      isSynced: isSynced ?? this.isSynced,
      retryCount: retryCount ?? this.retryCount,
    );
  }

  @override
  List<Object?> get props => [
    id,
    latitude,
    longitude,
    timestamp,
    isSynced,
    retryCount,
  ];
}
