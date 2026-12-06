import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/location_history_entity.dart';
import '../datasources/location_remote_datasource.dart';

final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  return LocationRepositoryImpl(ref.read(locationRemoteDatasourceProvider));
});

abstract class LocationRepository {
  Future<void> sendLocationUpdate({
    required double latitude,
    required double longitude,
    required double accuracy,
    double batteryPercentage = 100.0,
    String networkStatus = 'ONLINE',
  });

  Future<List<LocationHistoryEntity>> getLocationHistory({
    String? employeeId,
    DateTime? date,
  });
}

class LocationRepositoryImpl implements LocationRepository {
  LocationRepositoryImpl(this._datasource);
  final LocationRemoteDatasource _datasource;

  @override
  Future<void> sendLocationUpdate({
    required double latitude,
    required double longitude,
    required double accuracy,
    double batteryPercentage = 100.0,
    String networkStatus = 'ONLINE',
  }) {
    return _datasource.sendLocationUpdate(
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
      batteryPercentage: batteryPercentage,
      networkStatus: networkStatus,
    );
  }

  @override
  Future<List<LocationHistoryEntity>> getLocationHistory({
    String? employeeId,
    DateTime? date,
  }) async {
    final rawList = await _datasource.getLocationHistory(
      employeeId: employeeId,
      startDate: date,
      endDate: date,
    );

    return rawList.map((json) => LocationHistoryEntity.fromJson(json)).toList();
  }
}
