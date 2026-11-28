import 'dart:io';
import 'dart:math';

import '../models/location_record.dart';

/// In-memory stand-in for POST /locations.
///
/// Received ids are remembered so a retry of the same id is not stored twice.
/// That covers the case where the server accepted the upload but the app
/// never got the response.
class MockApiClient {
  MockApiClient({Random? random}) : _random = random ?? Random();

  final Random _random;
  final Set<String> _receivedIds = {};
  int _duplicateAttempts = 0;

  bool simulateOffline = false;

  /// Tests set this to 0 or 1 so the random server error is predictable.
  double failureRate = 0.2;

  Set<String> get receivedIds => Set.unmodifiable(_receivedIds);

  int get duplicateAttempts => _duplicateAttempts;

  Future<void> uploadLocations(List<LocationRecord> records) async {
    await Future<void>.delayed(const Duration(seconds: 1));
    if (simulateOffline) {
      throw const SocketException('Simulated offline');
    }
    if (_random.nextDouble() < failureRate) {
      throw Exception('Server error');
    }
    for (final record in records) {
      final added = _receivedIds.add(record.id);
      if (!added) {
        _duplicateAttempts++;
      }
    }
  }
}
